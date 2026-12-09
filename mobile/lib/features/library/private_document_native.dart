import 'dart:io';
import 'dart:typed_data';
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';

Future<void> openPrivatePdf(Uint8List bytes) async {
  final root = await getTemporaryDirectory();
  final dir = Directory('${root.path}/bacatepat-material-preview');
  await dir.create(recursive: true);
  for (final entity in dir.listSync()) {
    if (entity is File && DateTime.now().difference(entity.lastModifiedSync()).inHours >= 1) await entity.delete();
  }
  final file = File('${dir.path}/bacaan-${DateTime.now().microsecondsSinceEpoch}.pdf');
  await file.writeAsBytes(bytes, flush: true);
  final result = await OpenFilex.open(file.path, type: 'application/pdf');
  if (result.type != ResultType.done) {await file.delete(); throw StateError('Tidak ada aplikasi yang dapat membuka PDF.');}
}
