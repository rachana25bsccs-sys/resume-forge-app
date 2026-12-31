import 'dart:typed_data';

Future<String> savePdfBytes(Uint8List bytes, String fileName) async {
  return 'Generated $fileName (${bytes.length} bytes)';
}
