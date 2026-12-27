import 'dart:convert';

import 'package:flutter/foundation.dart';

import 'bacatepat_api.dart';

/// Laravel serializes empty PHP arrays as [] even when populated rules are objects.
Map<String, dynamic> publicQuestionRules(Object? raw) {
  final value = raw is String ? jsonDecode(raw) : raw;
  if (value == null || value is List && value.isEmpty) return <String, dynamic>{};
  if (value is Map) return Map<String, dynamic>.from(value);
  throw const FormatException('Invalid public question assessment');
}

String studentRequestMessage(Object error, {String action = 'memuat data'}) {
  if (error is ApiError) {
    if (error.status == 401) return 'Sesi belajar berakhir. Masuk kembali, ya.';
    if (error.status == 403) {
      if (error.message.toLowerCase().contains('persetujuan wali')) {
        return 'Persetujuan wali belum tersedia. Minta bantuan guru.';
      }
      return 'Akun ini belum mendapat izin untuk membuka latihan. Periksa kelas dan status akunmu, lalu minta bantuan guru.';
    }
    if (error.status == 404) return 'Materi atau soal ini belum tersedia.';
    if (error.status == 429) return 'Tunggu sebentar, lalu coba lagi.';
    if (error.status == 0 || error.status >= 500) return 'Koneksi terganggu. Periksa internet lalu coba lagi.';
    return error.message;
  }
  debugPrint('BACATEPAT $action gagal: ${error.runtimeType}');
  return 'Belum bisa $action. Coba lagi atau minta bantuan guru.';
}
