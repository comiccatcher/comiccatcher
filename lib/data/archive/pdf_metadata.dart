// A PDF's own metadata: its document info and its embedded files (a
// ComicInfo.xml can be attached to a PDF).
//
// port: comicbox formats/pdf (MuPDF metadata) and its PDF archive reading
// (embedded files), as Python reads them through PyMuPDF.
//
// pdfrx doesn't expose these, so PDFium is called directly, on pdfrx's own
// worker isolate ([PdfrxEntryFunctions.compute]): PDFium isn't thread-safe,
// and a document opened from a custom source can only read more of its file
// there (its read callback belongs to that isolate; calling PDFium from the
// main isolate crashes once PDFium needs bytes it hasn't read yet).

import 'dart:ffi';
import 'dart:typed_data';

import 'package:ffi/ffi.dart';
import 'package:pdfium_dart/pdfium_dart.dart' as pdfium;
import 'package:pdfrx/pdfrx.dart';

/// The document info entries comicbox maps to comic fields.
const String kPdfInfoTitle = 'Title';
const String kPdfInfoAuthor = 'Author';
const String kPdfInfoSubject = 'Subject';
const String kPdfInfoKeywords = 'Keywords';
const List<String> kPdfInfoKeys = [kPdfInfoTitle, kPdfInfoAuthor, kPdfInfoSubject, kPdfInfoKeywords];

/// PDFium's UTF-16 strings end in a two-byte terminator.
const int _utf16Terminator = 2;

/// PDFium in the worker isolate (statics are per isolate, so the module
/// path is passed in); the library itself is the one pdfrx loaded.
pdfium.PDFium? _loaded;
pdfium.PDFium _pdfiumAt(String? modulePath) => _loaded ??= pdfium.getPdfium(modulePath: modulePath);

/// [doc]'s PDFium handle: the document stays open while we hold it.
Future<int> _handleOf(PdfDocument doc) => doc.useNativeDocumentHandle((handle) => handle);

/// What a PDF says about itself: its non-empty [kPdfInfoKeys] entries and
/// the names of its embedded files, by position ('' if unnamed).
class PdfMetadata {
  final Map<String, String> info;
  final List<String> attachments;
  const PdfMetadata(this.info, this.attachments);

  static const PdfMetadata none = PdfMetadata({}, []);
}

/// Reads [doc]'s document info and embedded file names.
Future<PdfMetadata> readPdfMetadata(PdfDocument doc) async {
  final (info, names) =
      await PdfrxEntryFunctions.instance.compute(_readMetadata, (await _handleOf(doc), Pdfrx.pdfiumModulePath));
  return PdfMetadata(info, names);
}

/// In pdfrx's worker: [PdfMetadata]'s parts for the document at a handle.
(Map<String, String>, List<String>) _readMetadata((int, String?) message) {
  final (handle, modulePath) = message;
  final pdfiumLib = _pdfiumAt(modulePath);
  final document = pdfium.FPDF_DOCUMENT.fromAddress(handle);
  return using((arena) {
        final info = <String, String>{};
        for (final key in kPdfInfoKeys) {
          final tag = key.toNativeUtf8(allocator: arena).cast<Char>();
          final size = pdfiumLib.FPDF_GetMetaText(document, tag, nullptr, 0);
          if (size <= _utf16Terminator) continue;
          final buffer = arena<Uint16>(size ~/ 2);
          pdfiumLib.FPDF_GetMetaText(document, tag, buffer.cast(), size);
          final value = _utf16(buffer, size).trim();
          if (value.isNotEmpty) info[key] = value;
        }
        // By position (readPdfAttachment's index); an unnamed one is ''.
        final names = <String>[];
        final count = pdfiumLib.FPDFDoc_GetAttachmentCount(document);
        for (var i = 0; i < count; i++) {
          final attachment = pdfiumLib.FPDFDoc_GetAttachment(document, i);
          final size = attachment == nullptr ? 0 : pdfiumLib.FPDFAttachment_GetName(attachment, nullptr, 0);
          if (size <= _utf16Terminator) {
            names.add('');
            continue;
          }
          final buffer = arena<Uint16>(size ~/ 2);
          pdfiumLib.FPDFAttachment_GetName(attachment, buffer.cast(), size);
          names.add(_utf16(buffer, size));
        }
        return (info, names);
      });
}

/// The contents of [doc]'s embedded file [index], or null if unreadable.
Future<Uint8List?> readPdfAttachment(PdfDocument doc, int index) async =>
    PdfrxEntryFunctions.instance.compute(_readAttachment, (await _handleOf(doc), index, Pdfrx.pdfiumModulePath));

/// In pdfrx's worker: embedded file [index]'s contents.
Uint8List? _readAttachment((int, int, String?) message) {
  final (handle, index, modulePath) = message;
  final pdfiumLib = _pdfiumAt(modulePath);
  final document = pdfium.FPDF_DOCUMENT.fromAddress(handle);
  return using((arena) {
        final attachment = pdfiumLib.FPDFDoc_GetAttachment(document, index);
        if (attachment == nullptr) return null;
        final length = arena<UnsignedLong>();
        if (pdfiumLib.FPDFAttachment_GetFile(attachment, nullptr, 0, length) == 0) return null;
        final size = length.value;
        if (size == 0) return Uint8List(0);
        final buffer = arena<Uint8>(size);
        if (pdfiumLib.FPDFAttachment_GetFile(attachment, buffer.cast(), size, length) == 0) return null;
        return Uint8List.fromList(buffer.asTypedList(length.value));
      });
}

/// The UTF-16 string PDFium wrote to [buffer] ([bytes] long, terminated).
String _utf16(Pointer<Uint16> buffer, int bytes) =>
    String.fromCharCodes(buffer.asTypedList((bytes - _utf16Terminator) ~/ 2));
