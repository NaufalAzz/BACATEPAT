import '../../features/student/student_demo_store.dart';

import 'dart:convert';

import '../../features/teacher/teacher_demo_store.dart';
import 'learning_session.dart';

/// Writes commit on the server before replacing the account cache.
abstract final class AdminApi {
  static int _cacheGeneration = -1;
  static final _committed = <String, Map<String, dynamic>>{};

  static Future<Map<String, dynamic>> mutate(
    String path,
    Map<String, dynamic> body, {
    String method = 'POST',
  }) async {
    if (_cacheGeneration != LearningSession.generation) {
      _committed.clear();
      _cacheGeneration = LearningSession.generation;
    }
    final key =
        '${LearningSession.generation}:$method:$path:${jsonEncode(body)}';
    final response = _committed[key] ??= await LearningSession.api.request(
      path,
      body: body,
      method: method,
    );
    // Retain a successful write while refresh is retried; do not submit twice.
    await LearningSession.refresh();
    _committed.remove(key);
    return response;
  }

  static Future<void> saveStudent({
    int? id,
    required String name,
    required String username,
    String? password,
    required int classId,
    required String guardianName,
    required bool parentConsent,
    required bool aiConsent,
  }) async {
    if (!LearningSession.enabled) {
      TeacherDemoStore.instance.saveStudent(
        id: id,
        name: name,
        username: username,
        password: password,
        classId: classId,
        guardianName: guardianName,
        parentConsent: parentConsent,
        aiConsent: aiConsent,
      );
      return;
    }
    await mutate(id == null ? 'guru/siswa' : 'guru/siswa/$id', {
      'nama': name,
      'username': username,
      'nama_wali': guardianName,
      if (id == null) 'password': password,
      'kelas_id': classId,
      'persetujuan_wali': parentConsent,
      'persetujuan_ai': parentConsent && aiConsent,
    }, method: id == null ? 'POST' : 'PUT');
  }

  static Future<void> toggleStudent(int id) async {
    final store = TeacherDemoStore.instance;
    if (!LearningSession.enabled) {
      store.toggleStudentActive(id);
      return;
    }
    await mutate('guru/siswa/$id/status', {
      'aktif': !store.studentById(id)!.active,
    }, method: 'PATCH');
  }

  static Future<void> saveClass({
    int? id,
    required String name,
    required int grade,
  }) async {
    if (!LearningSession.enabled) {
      TeacherDemoStore.instance.saveClass(id: id, name: name, grade: grade);
      return;
    }
    await mutate(id == null ? 'guru/kelas' : 'guru/kelas/$id', {
      'nama_kelas': name,
      'tingkat': grade,
      'tahun_ajaran':
          TeacherDemoStore.instance.classById(id ?? -1)?.year ??
          '${DateTime.now().year}/${DateTime.now().year + 1}',
    }, method: id == null ? 'POST' : 'PUT');
  }

  static Future<void> deleteClass(int id) async {
    if (!LearningSession.enabled) {
      TeacherDemoStore.instance.deleteClass(id);
      return;
    }
    await mutate('guru/kelas/$id', {}, method: 'DELETE');
  }

  static Future<void> saveMaterial({
    int? id,
    required String title,
    required String aspect,
    required int level,
    required String content,
    bool fromAi = false,
  }) async {
    if (!LearningSession.enabled) {
      TeacherDemoStore.instance.saveMaterial(
        id: id,
        title: title,
        aspect: aspect,
        level: level,
        content: content,
        fromAi: fromAi,
      );
      return;
    }
    await mutate(id == null ? 'guru/materi' : 'guru/materi/$id', {
      'judul': title,
      'aspek': aspect,
      'tingkat_kesulitan': level,
      'konten': content,
      if (id == null && !fromAi) 'status': 'aktif',
    }, method: id == null ? 'POST' : 'PUT');
  }

  static Future<void> materialStatus(int id, String status) async {
    if (!LearningSession.enabled) {
      TeacherDemoStore.instance.setMaterialStatus(id, status);
      return;
    }
    await mutate('guru/materi/$id/status', {'status': status}, method: 'PATCH');
  }

  static Future<int> saveQuestion({
    int? id,
    required String prompt,
    required String aspect,
    required int level,
    required String type,
    int? materialId,
    String picture = '',
    List<String> choices = const [],
    int? correctAnswerIndex,
    String hint = '',
    String correctFeedback = '',
    String? targetText,
    String usage = 'keduanya',
    String status = 'draf',
  }) async {
    if (!LearningSession.enabled) {
      return TeacherDemoStore.instance.saveQuestion(
        id: id,
        prompt: prompt,
        aspect: aspect,
        level: level,
        type: type,
        materialId: materialId,
        picture: picture,
        choices: choices,
        correctAnswerIndex: correctAnswerIndex,
        hint: hint,
        correctFeedback: correctFeedback,
        targetText: targetText,
        usage: usage,
        status: status,
      );
    }
    final result = await mutate(id == null ? 'guru/soal' : 'guru/soal/$id', {
      'pertanyaan': prompt,
      'aspek': aspect,
      'tingkat_kesulitan': level,
      'tipe': type == 'Pilihan ganda' ? 'pilihan_ganda' : 'baca_lisan',
      'materi_id': materialId,
      'penggunaan': usage,
      'stimulus': picture,
      'petunjuk': hint,
      'umpan_balik': correctFeedback,
      if (type == 'Pilihan ganda') 'opsi_jawaban': choices,
      if (type == 'Pilihan ganda' && correctAnswerIndex != null)
        'kunci_jawaban': choices[correctAnswerIndex],
      if (type != 'Pilihan ganda') 'teks_target': targetText,
    }, method: id == null ? 'POST' : 'PUT');
    return result['data']['id'];
  }

  static Future<void> questionStatus(int id, String status) async {
    if (!LearningSession.enabled) {
      if (!TeacherDemoStore.instance.setQuestionStatus(id, status)) {
        throw StateError('Soal belum valid.');
      }
      return;
    }
    await mutate('guru/soal/$id/review', {
      'status_review': status,
    }, method: 'PATCH');
  }

  static Future<void> deleteQuestion(int id) async {
    if (!LearningSession.enabled) {
      if (!TeacherDemoStore.instance.deleteQuestion(id)) {
        throw StateError('Soal sudah digunakan tes.');
      }
      return;
    }
    await mutate('guru/soal/$id', {}, method: 'DELETE');
  }

  static Future<void> addDiagnostic({
    required String title,
    required int classId,
    required List<int> questionIds,
  }) async {
    if (!LearningSession.enabled) {
      TeacherDemoStore.instance.addDiagnostic(
        title: title,
        classId: classId,
        questionIds: questionIds,
      );
      return;
    }
    await mutate('guru/diagnostik', {
      'judul': title,
      'kelas_id': classId,
      'soal': [
        for (final (index, id) in questionIds.indexed)
          {'soal_id': id, 'urutan': index + 1},
      ],
    });
  }

  static Future<void> activateDiagnostic(int id) async {
    if (!LearningSession.enabled) {
      if (!TeacherDemoStore.instance.activateDiagnostic(id)) {
        throw StateError('Tes belum valid.');
      }
      return;
    }
    await mutate('guru/diagnostik/$id/status', {
      'status': 'aktif',
    }, method: 'PATCH');
  }

  static Future<void> updateProfile({
    required String name,
    required String email,
    required int retentionDays,
  }) async {
    if (!LearningSession.enabled) {
      TeacherDemoStore.instance.updateProfile(
        name: name,
        email: email,
        retentionDays: retentionDays,
      );
      return;
    }
    await mutate('guru/profil', {
      'nama': name,
      'email': email,
      'retensi_audio_hari': retentionDays,
    }, method: 'PUT');
  }

  static Future<void> password(String old, String value) async {
    if (LearningSession.enabled) {
      await LearningSession.api.request(
        'auth/password',
        method: 'PUT',
        body: {'password_lama': old, 'password_baru': value},
      );
    }
  }

  static Future<void> resetPassword(int student, String value) async {
    if (LearningSession.enabled) {
      await mutate('guru/siswa/$student/reset-password', {
        'password_baru': value,
      });
    } else {
      TeacherDemoStore.instance.studentById(student)?.password = value;
    }
  }

  static Future<void> support(int student, bool value) async {
    if (!LearningSession.enabled) {
      StudentDemoStore.instance.setTeacherSupportFlag(student, value);
      return;
    }
    await mutate('guru/siswa/$student/pendampingan', {
      'perlu_pendampingan': value,
    }, method: 'PATCH');
  }

  static Future<void> generate(
    String kind,
    Map<String, dynamic> parameters,
  ) async {
    final response = await LearningSession.api.request(
      'guru/ai/$kind',
      body: parameters,
    );
    final id = response['data']['id'];
    for (var attempt = 0; attempt < 20; attempt++) {
      await Future<void>.delayed(const Duration(seconds: 2));
      final data = (await LearningSession.api.request(
        'guru/ai/permintaan/$id',
      ))['data'];
      if (data['status'] == 'succeeded') {
        await LearningSession.refresh();
        return;
      }
      if (data['status'] == 'failed') {
        throw StateError(
          'Pembuatan draf gagal. Periksa konfigurasi penyedia AI.',
        );
      }
    }
    throw StateError(
      'Pembuatan draf masih mengantre. Periksa antrean server, lalu muat ulang daftar draf.',
    );
  }

  static Future<void> recommend(
    int student,
    int material,
    String reason,
  ) async {
    if (!LearningSession.enabled) {
      final saved = StudentDemoStore.instance.setTeacherRecommendation(
        studentId: student,
        materialId: material,
        reason: reason,
      );
      if (!saved) throw StateError('Rekomendasi belum valid.');
      return;
    }
    await mutate('guru/siswa/$student/rekomendasi', {
      'materi_id': material,
      'alasan': reason,
    }, method: 'PUT');
  }
}
