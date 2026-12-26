import 'dart:async';
import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

class ProgressionSync {
  static const int kSyncDebounceMs = 1000;

  final Dio _dio;
  final String _deviceId;
  Timer? _debounceTimer;

  static const String formatLocator = 'locator';
  static const String formatFlat = 'flat';

  final Map<String, String> _formats = {};

  /// The update waiting out the debounce, and the one being sent.
  Future<void> Function()? _pending;
  Future<void>? _sending;

  ProgressionSync(this._dio, this._deviceId);

  /// Fetches progression data from the given endpoint.
  Future<Map<String, dynamic>?> getProgression(String endpoint, Map<String, String> headers) async {
    try {
      final response = await _dio.get<dynamic>(
        endpoint,
        options: Options(headers: headers),
      );
      if (response.statusCode == 200) {
        Map<String, dynamic>? data;
        if (response.data is Map<String, dynamic>) {
          data = response.data as Map<String, dynamic>;
        } else if (response.data is String && (response.data as String).trim().isNotEmpty) {
          // An empty body (Codex: no position saved yet) is no progression.
          data = json.decode(response.data as String) as Map<String, dynamic>;
        }

        if (data != null) {
          if (data.containsKey('locator')) {
            _formats[endpoint] = formatLocator;
          } else if (data.containsKey('progression')) {
            _formats[endpoint] = formatFlat;
          }
        }
        return data;
      }
      return null;
    } catch (e) {
      debugPrint('Error fetching progression from $endpoint: $e');
      return null;
    }
  }

  /// Debounces and updates progression on the remote server.
  void updateProgression({
    required String endpoint,
    required Map<String, String> headers,
    required double fraction,
    String? title,
    String? href,
    int? position,
    String? contentType,
    String? rel,
  }) {
    _debounceTimer?.cancel();
    _pending = () async {
      try {
        final nowIso = DateTime.now().toUtc().toIso8601String().replaceAll('Z', '+00:00');
        final shortId = _deviceId.length >= 8 ? _deviceId.substring(0, 8) : _deviceId;
        final deviceName = 'ComicCatcher Flutter ($shortId)';

        Map<String, dynamic> buildPayload(String fmt) {
          if (fmt == formatFlat) {
            final payload = <String, dynamic>{
              'modified': nowIso,
              'device': {
                'id': 'urn:uuid:$_deviceId',
                'name': deviceName,
              },
              'progression': fraction,
            };
            if (position != null) payload['position'] = position;
            if (title != null) payload['title'] = title;
            return payload;
          } else {
            final payload = <String, dynamic>{
              'modified': nowIso,
              'device': {
                'id': 'urn:uuid:$_deviceId',
                'name': deviceName,
              },
              // Typed maps: the position, title, href and type added below are
              // not doubles, and inferred map types would reject them.
              'locator': <String, dynamic>{
                'locations': <String, dynamic>{
                  'progression': fraction,
                  'totalProgression': fraction,
                  'total_progression': fraction,
                }
              }
            };
            
            final locations = payload['locator']['locations'] as Map<String, dynamic>;
            if (position != null) locations['position'] = position;
            
            final locator = payload['locator'] as Map<String, dynamic>;
            if (title != null) locator['title'] = title;
            if (href != null) locator['href'] = href;
            if (contentType != null) locator['type'] = contentType;
            
            return payload;
          }
        }

        if (!_formats.containsKey(endpoint) && rel != null) {
          if (rel == 'http://opds-spec.org/progression') {
            _formats[endpoint] = formatFlat;
          } else {
            _formats[endpoint] = formatLocator;
          }
        }

        var fmt = _formats[endpoint];
        if (fmt == null) {
          // Try legacy locator format first
          var data = buildPayload(formatLocator);
          var response = await _dio.put<dynamic>(
            endpoint,
            data: data,
            options: Options(headers: headers, validateStatus: (status) => true),
          );

          if (response.statusCode == 400) {
            // Fallback to flat format
            fmt = formatFlat;
            _formats[endpoint] = formatFlat;
            data = buildPayload(formatFlat);
            response = await _dio.put<dynamic>(
              endpoint,
              data: data,
              options: Options(headers: headers, validateStatus: (status) => true),
            );
          } else if (response.statusCode == 200 || response.statusCode == 201 || response.statusCode == 204 || response.statusCode == 409) {
            _formats[endpoint] = formatLocator;
          }
        } else {
          final data = buildPayload(fmt);
          final response = await _dio.put<dynamic>(
            endpoint,
            data: data,
            options: Options(headers: headers, validateStatus: (status) => true),
          );
          
          if (response.statusCode != 200 && response.statusCode != 201 && response.statusCode != 204 && response.statusCode != 409) {
            debugPrint(
              'Failed to sync progression to $endpoint. '
              'Status: ${response.statusCode}, Attempted: fraction=$fraction, pos=$position, '
              'Response: ${response.data}'
            );
          }
        }
      } catch (e) {
        debugPrint('Failed to sync progression: $e');
      }
    };
    _debounceTimer = Timer(const Duration(milliseconds: kSyncDebounceMs), _sendPending);
  }

  /// Sends the waiting update now, if any; completes when it (and one
  /// already being sent) has reached the server. Lets a page that shows
  /// progress read it back once the reader has closed.
  Future<void> flush() async {
    final inFlight = _sending;
    if (inFlight != null) await inFlight;
    await _sendPending();
  }

  Future<void> _sendPending() {
    _debounceTimer?.cancel();
    _debounceTimer = null;
    final send = _pending;
    _pending = null;
    if (send == null) return _sending ?? Future<void>.value();
    final sending = send();
    _sending = sending;
    sending.whenComplete(() {
      if (identical(_sending, sending)) _sending = null;
    });
    return sending;
  }

  /// Extracts (progression_fraction, position) from a Readium Locator or flat object.
  static MapEntry<double?, int?> extractLocations(Map<String, dynamic> data) {
    final locator = data['locator'] as Map<String, dynamic>? ?? {};
    final locations = locator['locations'] as Map<String, dynamic>? ?? {};

    // 1. Try position (most precise for comics)
    var posVal = locations['position'] ?? data['position'];
    int? position;
    if (posVal != null) {
      position = int.tryParse(posVal.toString());
    }

    // 2. Try global progression variants
    var pctVal = locations['totalProgression'] ??
        locations['total_progression'] ??
        locations['progression'] ??
        data['totalProgression'] ??
        data['total_progression'] ??
        data['progression'];
    double? fraction;
    if (pctVal != null) {
      fraction = double.tryParse(pctVal.toString());
    }

    return MapEntry(fraction, position);
  }

  void dispose() {
    _debounceTimer?.cancel();
  }
}
