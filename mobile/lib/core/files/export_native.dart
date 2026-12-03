import 'package:flutter/services.dart';

Future<void> exportPdf(Uint8List bytes, String name) async {
  await const MethodChannel('bacatepat/report_export')
      .invokeMethod('save', {'bytes': bytes, 'name': name});
}
