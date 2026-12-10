import 'dart:typed_data';

import 'pdf_downloader_io.dart'
    if (dart.library.html) 'pdf_downloader_web.dart' as impl;

Future<String> savePdfBytes(Uint8List bytes, String filename) {
  return impl.savePdfBytes(bytes, filename);
}
