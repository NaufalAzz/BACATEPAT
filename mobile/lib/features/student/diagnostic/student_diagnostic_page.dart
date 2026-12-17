import '../../library/structured_answer.dart';
import '../../library/question_editor_page.dart' show structuredQuestionTypes;
import '../../../core/theme/theme_palette.dart';
import '../../../core/api/learning_session.dart';
import '../../../core/api/bacatepat_api.dart';
import '../../../core/api/public_question_data.dart';
import '../../../core/components/api_action.dart';
import '../../../core/audio/recording_request.dart';
import '../../../core/feedback/feedback_manager.dart';

import 'package:flutter/material.dart';

import '../../../core/theme/app_tokens.dart';
import '../../teacher/teacher_demo_store.dart';
import '../student_demo_store.dart';
import '../learning_narration_button.dart';
import '../student_widgets.dart';
import '../student_question_text.dart';

class StudentDiagnosticPage extends StatefulWidget {
  const StudentDiagnosticPage({super.key});

  @override
  State<StudentDiagnosticPage> createState() => _StudentDiagnosticPageState();
}

class _StudentDiagnosticPageState extends State<StudentDiagnosticPage> {
  late DemoDiagnostic? _diagnostic;
  late List<DemoQuestion> _items;
  late List<int?> _answers;
  late final DateTime _startedAt;
  late bool _completedAlready;
  final _scrollController = ScrollController();
  int _index = 0;
  bool _complete = false;
  DiagnosticAttempt? _attempt;

  Future<void>? _loading;
  int? _remoteId;
  List<dynamic> _snapshot = [];
  Map<String, dynamic>? _remoteResult;
  Future<void> _loadRemote() async {
    final active =
        (await LearningSession.api.request('siswa/diagnostik/aktif'))['data']
            as List;
    final results =
        (await LearningSession.api.request('siswa/diagnostik/hasil'))['data']
            as List;
    if (!mounted) return;
    _diagnostic = null;
    _items = [];
    _answers = [];
    _completedAlready = false;
    if (active.isEmpty) return;
    for (final test in active) {
      try {
        final response = await LearningSession.api.request(
          'siswa/diagnostik/mulai',
          body: {'tes_id': test['id']},
        );
        if (!mounted) return;
        final data = response['data'];
        _remoteId = data['hasil_id'];
        _snapshot = data['soal'];
        _diagnostic = DemoDiagnostic(
          id: test['id'],
          title: test['judul'],
          classId: StudentDemoStore.instance.student.classId,
          questionIds: [],
        );
        _items = [
          for (final row in _snapshot)
            DemoQuestion(
              id: row['soal_id'],
              prompt: row['pertanyaan'],
              aspect: row['aspek'] ?? '',
              level: row['tingkat'] ?? 1,
              picture: studentStimulus(row['stimulus'], row['tipe']),
              type:
                  structuredQuestionTypes[row['tipe']]?.$2 ??
                  'Jenis belum dikenal',
              assessment: publicQuestionRules(row['penilaian']),
              response: row['jawaban'] as String?,
              targetText: row['teks_target'],
              choices: List<String>.from(row['opsi']),
            ),
        ];
        _answers = [
          for (final row in _snapshot)
            row['terkirim'] == true
                ? (row['tipe'] == 'oral_reading'
                      ? 0
                      : (row['opsi'] as List).indexOf(row['jawaban']))
                : null,
        ];
        _index = _answers.indexWhere((a) => a == null);
        if (_index < 0) _index = 0;
        return;
      } on ApiError catch (error) {
        if (error.status != 409) rethrow;
        // Completed/waiting attempts are returned by the history endpoint, never re-scored on device.
        _completedAlready = results.isNotEmpty;
      }
    }
    _completedAlready = true;
  }

  Future<void> _chooseRemote(int choice) async {
    final item = _items[_index];
    final saved = await apiAction(context, () async {
      await LearningSession.api.request(
        'siswa/diagnostik/hasil/$_remoteId/jawaban',
        body: {'soal_id': item.id, 'jawaban': item.choices[choice]},
      );
    });
    if (saved && mounted) {
      setState(() => _answers[_index] = choice);
      await MobileFeedback.instance.emit(FeedbackCue.select);
    }
  }

  Future<void> _record() async {
    final q = _items[_index];
    final sent = await Navigator.pushNamed(
      context,
      '/siswa/rekaman',
      arguments: RecordingRequest(
        questionId: q.id,
        attemptId: _remoteId!,
        targetText: q.targetText ?? '',
        diagnostic: true,
      ),
    );
    if (sent == true && mounted) setState(() => _answers[_index] = 0);
  }

  @override
  void initState() {
    super.initState();
    final student = StudentDemoStore.instance.student;
    final teacherStore = TeacherDemoStore.instance;
    _diagnostic = teacherStore.activeDiagnosticForClass(student.classId);
    _completedAlready =
        _diagnostic != null &&
        StudentDemoStore.instance.attemptForDiagnostic(
              student.id,
              _diagnostic!.id,
            ) !=
            null;
    _items = _diagnostic == null || _completedAlready
        ? const []
        : teacherStore.diagnosticQuestionsFor(_diagnostic!);
    _answers = List<int?>.filled(_items.length, null);
    _startedAt = DateTime.now();
    if (LearningSession.enabled) _loading = _loadRemote();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (LearningSession.enabled && _loading != null) {
      return FutureBuilder<void>(
        future: _loading,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return ListView(
              padding: const EdgeInsets.all(16),
              children: [
                StudentEmptyState(
                  message: studentRequestMessage(
                    snapshot.error!,
                    action: 'memuat tes diagnostik',
                  ),
                ),
                TextButton(
                  onPressed: () => setState(() => _loading = _loadRemote()),
                  child: const Text('Coba lagi'),
                ),
              ],
            );
          }
          if (_complete) return _result(context);
          if (_diagnostic == null || _items.isEmpty) return _empty(context);
          return _question(context);
        },
      );
    }
    if (_complete) return _result(context);
    if (_diagnostic == null || _items.isEmpty) return _empty(context);
    return _question(context);
  }

  Widget _empty(BuildContext context) => ListView(
    padding: const EdgeInsets.all(AppTokens.space16),
    children: [
      StudentPageHeading(
        title: _completedAlready ? 'Tes selesai' : 'Tes Diagnostik',
        subtitle: 'Belajar membaca langkah demi langkah.',
      ),
      StudentEmptyState(
        message: _completedAlready
            ? 'Kamu sudah menyelesaikan tes ini. Hasilnya tersimpan di halaman evaluasi.'
            : 'Belum ada tes diagnostik yang tersedia untuk kelasmu. Tunggu Bapak/Ibu Guru ya!',
      ),
      const SizedBox(height: AppTokens.space16),
      StudentAction(
        label: 'Kembali ke beranda',
        icon: Icons.home_outlined,
        onPressed: () => Navigator.pushReplacementNamed(context, '/siswa'),
      ),
    ],
  );

  Widget _question(BuildContext context) {
    final item = _items[_index];
    final answered = _answers[_index] != null;
    return SingleChildScrollView(
      controller: _scrollController,
      padding: const EdgeInsets.fromLTRB(
        AppTokens.space16,
        AppTokens.space12,
        AppTokens.space16,
        AppTokens.space24,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            _diagnostic!.title,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: ThemePalette.of(context).mutedText,
            ),
          ),
          const SizedBox(height: AppTokens.space8),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Soal ${_index + 1} dari ${_items.length}',
                  style: TextStyle(
                    fontSize: 13,
                    color: ThemePalette.of(context).text,
                  ),
                ),
              ),
              Text(
                aspectLabel(item.aspect),
                style: TextStyle(
                  fontSize: 13,
                  color: ThemePalette.of(context).secondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppTokens.space10),
          ClipRRect(
            borderRadius: BorderRadius.circular(AppTokens.radiusRound),
            child: LinearProgressIndicator(
              value: (_index + 1) / _items.length,
              minHeight: 4,
              color: ThemePalette.of(context).secondary,
              backgroundColor: ThemePalette.of(context).fillTone(0xFFE4EAEA),
            ),
          ),
          const SizedBox(height: AppTokens.space16),
          LearningNarrationButton(
            key: ValueKey('diagnostic-audio-$_index'),
            autoPlay:
                item.type != 'Baca lisan' &&
                item.assessment['allow_audio_instruction'] != false,
            path: _remoteId == null
                ? null
                : 'learning-audio/diagnostic/${item.id}/instruction?attempt=$_remoteId',
            label: 'Dengarkan instruksi',
          ),
          if (item.picture.isNotEmpty)
            LearningNarrationButton(
              key: ValueKey('diagnostic-question-audio-$_index'),
              path: _remoteId == null
                  ? null
                  : 'learning-audio/diagnostic/${item.id}/question?attempt=$_remoteId',
              label: 'Dengarkan soal',
            ),
          const SizedBox(height: AppTokens.space16),
          StudentPanel(
            padding: const EdgeInsets.all(AppTokens.space20),
            child: Column(
              children: [
                Text(
                  item.prompt,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13,
                    color: ThemePalette.of(context).mutedText,
                  ),
                ),
                if (item.picture.isNotEmpty) ...[
                  const SizedBox(height: AppTokens.space8),
                  Semantics(
                    label: isNeutralAudioInstruction(item.picture)
                        ? item.picture
                        : 'Gambar petunjuk',
                    child: Text(
                      item.picture,
                      style: TextStyle(
                        fontSize: isNeutralAudioInstruction(item.picture)
                            ? 16
                            : 44,
                        height: 1.2,
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: AppTokens.space16),
                QuestionAttachments(question: item),
                if (LearningSession.enabled &&
                    structuredAnswerTypes.contains(item.type))
                  StructuredAnswer(
                    key: ValueKey(item.id),
                    question: item,
                    submitted: _answers[_index] != null,
                    onSubmit: (response) async {
                      await LearningSession.api.request(
                        'siswa/diagnostik/hasil/$_remoteId/jawaban',
                        body: {'soal_id': item.id, 'jawaban': response},
                      );
                      if (mounted) setState(() => _answers[_index] = 0);
                    },
                  ),
                if (LearningSession.enabled && item.type == 'Baca lisan') ...[
                  Text(
                    item.targetText ?? '',
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 28),
                  ),
                  FilledButton.icon(
                    onPressed: answered ? null : _record,
                    icon: const Icon(Icons.mic_none_rounded),
                    label: Text(answered ? 'Rekaman terkirim' : 'Rekam bacaan'),
                  ),
                ],
                Row(
                  children: [
                    for (var i = 0; i < item.choices.length; i++) ...[
                      if (i > 0) const SizedBox(width: AppTokens.space10),
                      Expanded(
                        child: StudentChoiceTile(
                          key: ValueKey('diagnostic-answer-$i'),
                          text: item.choices[i],
                          selected: _answers[_index] == i,
                          correct: item.correctAnswerIndex == i,
                          enabled: !answered,
                          onTap: () => LearningSession.enabled
                              ? _chooseRemote(i)
                              : setState(() => _answers[_index] = i),
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
          if (answered && !LearningSession.enabled) ...[
            const SizedBox(height: AppTokens.space12),
            Text(
              _answers[_index] == item.correctAnswerIndex
                  ? item.correctFeedback
                  : item.hint,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                color: ThemePalette.of(context).mutedText,
                height: 1.45,
              ),
            ),
          ],
          const SizedBox(height: AppTokens.space16),
          FilledButton(
            key: const ValueKey('diagnostic-next'),
            onPressed: answered ? _next : () => _showSelectHint(context),
            style: FilledButton.styleFrom(
              foregroundColor: ThemePalette.of(context).dark
                  ? ThemePalette.of(context).background
                  : null,
              backgroundColor: answered
                  ? ThemePalette.of(context)
                        .actionFill(ThemePalette.of(context).primary)
                  : ThemePalette.of(context).actionFillTone(0xFF9AC7BC),
              minimumSize: const Size.fromHeight(AppTokens.studentButtonHeight),
            ),
            child: Text(
              _index == _items.length - 1 ? 'Selesai' : 'Soal berikutnya',
            ),
          ),
          if (_index > 0)
            Center(
              child: TextButton(
                key: const ValueKey('diagnostic-back'),
                onPressed: _previous,
                child: Text(
                  'Sebelumnya',
                  style: TextStyle(
                    fontSize: 12,
                    color: ThemePalette.of(context).secondary,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _next() async {
    if (LearningSession.enabled && _index == _items.length - 1) {
      final saved = await apiAction(context, () async {
        final result = await LearningSession.api.request(
          'siswa/diagnostik/hasil/$_remoteId/selesai',
          body: {},
        );
        _remoteResult = result['data'];
        await LearningSession.refresh();
      });
      if (saved && mounted) setState(() => _complete = true);
      return;
    }
    if (_index < _items.length - 1) {
      setState(() => _index++);
      _scrollToQuestionStart();
      return;
    }

    final submitted = <DiagnosticAnswerRecord>[];
    for (var index = 0; index < _items.length; index++) {
      final question = _items[index];
      final selectedIndex = _answers[index];
      if (selectedIndex == null) {
        _showSelectHint(context);
        return;
      }
      submitted.add(
        DiagnosticAnswerRecord(
          questionId: question.id,
          prompt: question.prompt,
          picture: question.picture,
          aspect: question.aspect,
          level: question.level,
          choices: question.choices,
          correctAnswerIndex: question.correctAnswerIndex!,
          answer: question.choices[selectedIndex],
          correctAnswer: question.correctAnswer!,
          isCorrect: selectedIndex == question.correctAnswerIndex,
          hint: question.hint,
          correctFeedback: question.correctFeedback,
        ),
      );
    }

    final diagnostic = _diagnostic;
    if (diagnostic == null) return;
    final student = StudentDemoStore.instance.student;
    _attempt = StudentDemoStore.instance.completeDiagnostic(
      diagnosticId: diagnostic.id,
      classId: student.classId,
      title: diagnostic.title,
      questionSnapshots: _items,
      answers: submitted,
      startedAt: _startedAt,
      finishedAt: DateTime.now(),
    );
    if (_attempt == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Hasil tes belum dapat disimpan. Periksa kembali jawabanmu.',
          ),
        ),
      );
      return;
    }
    setState(() => _complete = true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) _scrollController.jumpTo(0);
    });
  }

  void _previous() {
    setState(() => _index--);
    _scrollToQuestionStart();
  }

  void _scrollToQuestionStart() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) _scrollController.jumpTo(0);
    });
  }

  Widget _result(BuildContext context) {
    final scores = LearningSession.enabled
        ? <String, int>{
            for (final e in (_remoteResult?['skor'] as Map? ?? {}).entries)
              if (e.value != null) e.key.toString(): (e.value as num).round(),
          }
        : _attempt!.aspectScores;
    return ListView(
      controller: _scrollController,
      padding: const EdgeInsets.fromLTRB(
        AppTokens.space16,
        AppTokens.space24,
        AppTokens.space16,
        AppTokens.space24,
      ),
      children: [
        Center(
          child: Container(
            width: 88,
            height: 88,
            decoration: BoxDecoration(
              color: ThemePalette.of(context)
                  .fill(ThemePalette.of(context).mint),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.check_rounded,
              size: 40,
              color: ThemePalette.of(context).primary,
            ),
          ),
        ),
        const SizedBox(height: AppTokens.space16),
        Center(
          child: _SummaryBadge(
            label:
                LearningSession.enabled &&
                    _remoteResult?['status'] == 'completed'
                ? 'Hasil tersimpan'
                : 'Menunggu penilaian',
          ),
        ),
        const SizedBox(height: AppTokens.space12),
        Text(
          'Jawabanmu sudah terkirim!',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 24,
            height: 1.25,
            fontWeight: FontWeight.w600,
            color: ThemePalette.of(context).text,
          ),
        ),
        const SizedBox(height: AppTokens.space8),
        Text(
          'Guru dapat melihat rincian hasilmu.\nKerjakan latihan berikutnya, ya.',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 13,
            height: 1.5,
            color: ThemePalette.of(context).mutedText,
          ),
        ),
        const SizedBox(height: AppTokens.space24),
        StudentPanel(
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              _SummaryRow(
                icon: Icons.check_box_outlined,
                tint: ThemePalette.of(context).primary,
                title:
                    '${LearningSession.enabled ? _items.where((q) => q.type == "Pilihan ganda").length : _attempt!.answers.length} soal objektif',
                subtitle: 'Sudah dinilai otomatis',
                badge: 'Selesai',
                badgeColor: ThemePalette.of(context).mint,
                badgeTextColor: ThemePalette.of(context).primary,
              ),
              Divider(height: 1, color: ThemePalette.of(context).outline),
              _SummaryRow(
                icon: Icons.mic_none_rounded,
                tint: ThemePalette.of(context).warning,
                title: 'Nilai per aspek',
                subtitle: 'Tersimpan di kemajuanku',
                badge: 'Lihat',
                badgeColor: ThemePalette.of(context).sunshine,
                badgeTextColor: ThemePalette.of(context).warning,
              ),
            ],
          ),
        ),
        const SizedBox(height: AppTokens.space16),
        Container(
          padding: const EdgeInsets.all(AppTokens.space14),
          decoration: BoxDecoration(
            color: ThemePalette.of(context)
                .fill(ThemePalette.of(context).sunshine),
            borderRadius: BorderRadius.circular(AppTokens.radiusLarge),
            border: Border.all(
              color: ThemePalette.of(context).strokeTone(0xFFEBD78D),
            ),
          ),
          child: Row(
            children: [
              Icon(
                Icons.lock_outline_rounded,
                size: 18,
                color: ThemePalette.of(context).warning,
              ),
              SizedBox(width: AppTokens.space10),
              Expanded(
                child: Text(
                  'Tes ini sudah selesai dan tidak dapat dikerjakan kembali.',
                  style: TextStyle(
                    fontSize: 12.5,
                    height: 1.4,
                    color: ThemePalette.of(context).warning,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppTokens.space20),
        StudentPanel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const StudentSectionLabel('Hasil per aspek'),
              const SizedBox(height: AppTokens.space8),
              for (final aspect in const [
                'huruf',
                'suku_kata',
                'kata',
                'kalimat',
              ])
                if (!LearningSession.enabled || scores.containsKey(aspect))
                  StudentProgressBar(
                    label: aspectLabel(aspect),
                    value: scores[aspect] ?? 0,
                  ),
            ],
          ),
        ),
        const SizedBox(height: AppTokens.space20),
        StudentAction(
          key: const ValueKey('diagnostic-finish'),
          label: 'Kembali ke beranda',
          icon: Icons.home_outlined,
          onPressed: () => Navigator.pushReplacementNamed(context, '/siswa'),
        ),
        Center(
          child: TextButton(
            onPressed: () =>
                Navigator.pushReplacementNamed(context, '/siswa/latihan'),
            child: Text(
              'Lihat latihan untukku',
              style: TextStyle(
                fontSize: 12,
                color: ThemePalette.of(context).secondary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
      ],
    );
  }

  void _showSelectHint(BuildContext context) => ScaffoldMessenger.of(
    context,
  ).showSnackBar(const SnackBar(content: Text('Pilih satu jawaban dulu ya.')));
}

class _SummaryBadge extends StatelessWidget {
  const _SummaryBadge({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
    decoration: BoxDecoration(
      color: ThemePalette.of(context).fill(ThemePalette.of(context).sunshine),
      borderRadius: BorderRadius.circular(AppTokens.radiusRound),
      border: Border.all(
        color: ThemePalette.of(context).strokeTone(0xFFEBD78D),
      ),
    ),
    child: Text(
      label.toUpperCase(),
      style: TextStyle(
        fontSize: 9,
        letterSpacing: 0.8,
        fontWeight: FontWeight.w900,
        color: ThemePalette.of(context).warning,
      ),
    ),
  );
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({
    required this.icon,
    required this.tint,
    required this.title,
    required this.subtitle,
    required this.badge,
    required this.badgeColor,
    required this.badgeTextColor,
  });

  final IconData icon;
  final Color tint;
  final String title;
  final String subtitle;
  final String badge;
  final Color badgeColor;
  final Color badgeTextColor;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(AppTokens.space14),
    child: Row(
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: badgeColor,
            borderRadius: BorderRadius.circular(AppTokens.radiusSmall),
          ),
          child: Icon(icon, size: 19, color: tint),
        ),
        const SizedBox(width: AppTokens.space12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: ThemePalette.of(context).text,
                ),
              ),
              Text(
                subtitle,
                style: TextStyle(
                  fontSize: 11.5,
                  color: ThemePalette.of(context).mutedText,
                ),
              ),
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: badgeColor,
            borderRadius: BorderRadius.circular(AppTokens.radiusRound),
          ),
          child: Text(
            badge.toUpperCase(),
            style: TextStyle(
              fontSize: 9,
              letterSpacing: 0.6,
              fontWeight: FontWeight.w900,
              color: badgeTextColor,
            ),
          ),
        ),
      ],
    ),
  );
}
