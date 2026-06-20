import 'dart:io';
import 'package:logging/logging.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;

final Map<String, String> kLogCategories = {
  'nav': 'comiccatcher.nav',
  'net': 'comiccatcher.net',
  'opds': 'comiccatcher.opds',
  'lib': 'comiccatcher.lib',
  'reader': 'comiccatcher.reader',
  'cont': 'comiccatcher.cont',
  'input': 'comiccatcher.input',
  'phys': 'comiccatcher.phys',
  'ui': 'comiccatcher.ui',
};

Future<void> setupLogging(String debugSpec) async {
  final spec = debugSpec.toLowerCase().trim();
  final isAll = spec == '1' || spec == 'all' || spec == 'true';
  final enabledCategories = spec.isNotEmpty && !isAll
      ? spec.split(',').map((e) => e.trim()).where((e) => e.isNotEmpty).toSet()
      : <String>{};

  Logger.root.level = Level.ALL;

  File? logFile;
  try {
    final supportDir = await getApplicationSupportDirectory();
    final appDir = Directory(p.join(supportDir.path, 'comiccatcher'));
    if (!appDir.existsSync()) {
      appDir.createSync(recursive: true);
    }
    logFile = File(p.join(appDir.path, 'comiccatcher.log'));
  } catch (e) {
    stderr.writeln('Warning: Failed to setup file logging: $e');
  }

  IOSink? fileSink;
  if (logFile != null) {
    fileSink = logFile.openWrite(mode: FileMode.write);
  }

  Logger.root.onRecord.listen((record) {
    final timeStr = record.time.toIso8601String().replaceFirst('T', ' ').substring(0, 23);
    final logMsg = '$timeStr - ${record.loggerName} - ${record.level.name} - ${record.message}';

    if (fileSink != null) {
      fileSink!.writeln(logMsg);
    }

    bool shouldLogToConsole = false;

    if (record.level >= Level.INFO) {
      shouldLogToConsole = true;
    } else {
      if (isAll) {
        shouldLogToConsole = true;
      } else {
        String? matchingCategory;
        for (final entry in kLogCategories.entries) {
          if (record.loggerName.startsWith(entry.value)) {
            matchingCategory = entry.key;
            break;
          }
        }
        if (matchingCategory != null && enabledCategories.contains(matchingCategory)) {
          shouldLogToConsole = true;
        }
      }
    }

    if (shouldLogToConsole) {
      if (record.level >= Level.SEVERE) {
        stderr.writeln(logMsg);
        if (record.error != null) stderr.writeln(record.error);
        if (record.stackTrace != null) stderr.writeln(record.stackTrace);
      } else {
        stdout.writeln(logMsg);
      }
    }
  });

  final msg = 'Logging initialized. Categories enabled: ${enabledCategories.isNotEmpty ? enabledCategories.toList() : (isAll ? "ALL" : "NONE")}. File: ${logFile?.path ?? "None"}';
  getLogger('main').info(msg);
}

Logger getLogger(String name) {
  if (kLogCategories.containsKey(name)) {
    return Logger(kLogCategories[name]!);
  }
  return Logger('comiccatcher.$name');
}
