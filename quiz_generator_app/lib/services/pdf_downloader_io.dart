import 'dart:io';
import 'dart:typed_data';

Future<String> savePdfBytes(Uint8List bytes, String filename) async {
  final file = File('${Directory.systemTemp.path}/$filename');
  await file.writeAsBytes(bytes);
  return 'Saved to ${file.path}';
}
