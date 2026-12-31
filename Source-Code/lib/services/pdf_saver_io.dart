import 'dart:io';
import 'dart:typed_data';

Future<String> savePdfBytes(Uint8List bytes, String fileName) async {
  final downloadDir = Directory('/storage/emulated/0/Download');
  final targetDir = await downloadDir.exists() ? downloadDir : Directory.systemTemp;
  final file = File('${targetDir.path}${Platform.pathSeparator}$fileName');
  await file.writeAsBytes(bytes, flush: true);
  return 'Saved PDF to ${file.path}';
}
