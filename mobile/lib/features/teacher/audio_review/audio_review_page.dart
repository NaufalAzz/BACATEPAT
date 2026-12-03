import 'package:audioplayers/audioplayers.dart';

import '../../../core/api/learning_session.dart';
import '../../../core/api/admin_api.dart';
import '../../../core/audio/recording_service.dart';
import '../../../core/components/api_action.dart';
import '../../../app/learning_route_observer.dart';

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/app_tokens.dart';
import '../../../core/components/reference_design.dart';
import '../teacher_demo_store.dart';
import '../teacher_widgets.dart';

class AudioReviewPage extends StatefulWidget {
  const AudioReviewPage({super.key});

  @override
  State<AudioReviewPage> createState() => _AudioReviewPageState();
}

class _AudioReviewPageState extends State<AudioReviewPage>
    with RouteAware, WidgetsBindingObserver {
  final _formKey = GlobalKey<FormState>();
  final _accuracy = TextEditingController();
  final _fluency = TextEditingController();
  final _comment = TextEditingController();
  final _advice = TextEditingController();
  int? _selectedId;
  bool _playing = false;
  int _elapsed = 0;
  Timer? _timer;
  RecordingService? _audio;
  StreamSubscription<Duration>? _position;
  StreamSubscription<void>? _ended;
  StreamSubscription<PlayerState>? _playerStates;
  final _analyses = <int, Future<Map<String, dynamic>>>{};
  bool _editing = false;
  bool _playBusy = false;
  ModalRoute<void>? _route;
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final route = ModalRoute.of<void>(context);
    if (_route != route) {
      learningRouteObserver.unsubscribe(this);
      _route = route;
      if (route != null) learningRouteObserver.subscribe(this, route);
    }
  }

  @override
  void didPushNext() => _stopAudio();
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) _stopAudio();
  }

  void _stopAudio() {
    unawaited(_audio?.stopPlayback() ?? Future.value());
    if (mounted) setState(() => _playing = false);
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final store = TeacherDemoStore.instance;
    final pending = store.accessibleRecordings.where((item) {
      final student = store.studentById(item.studentId);
      return item.parentConsent &&
          student?.parentConsent == true &&
          item.status == 'terkirim';
    });
    final eligible = store.accessibleRecordings.where((item) {
      return item.parentConsent &&
          store.studentById(item.studentId)?.parentConsent == true;
    });
    final first = pending.isEmpty
        ? (eligible.isEmpty ? null : eligible.first)
        : pending.first;
    _selectedId = first?.id;
    if (first != null) _loadEvaluation(first);
  }

  @override
  void didUpdateWidget(covariant AudioReviewPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    _analyses.clear();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    learningRouteObserver.unsubscribe(this);
    _playerStates?.cancel();
    _position?.cancel();
    _ended?.cancel();
    unawaited(_audio?.dispose() ?? Future.value());
    _timer?.cancel();
    _accuracy.dispose();
    _fluency.dispose();
    _comment.dispose();
    _advice.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final store = TeacherDemoStore.instance;
    final eligible = store.accessibleRecordings
        .where(
          (item) =>
              item.parentConsent &&
              store.studentById(item.studentId)?.parentConsent == true,
        )
        .toList();
    final selectedItems = eligible.where((item) => item.id == _selectedId);
    final selected = selectedItems.isEmpty ? null : selectedItems.first;
    return ListView(
      padding: ReferenceDesign.pagePadding,
      children: [
        const TeacherPageHeading(
          section: 'Evaluasi Rekaman',
          title: 'Dengarkan dengan saksama',
          subtitle: '',
        ),
        if (eligible.isEmpty)
          const TeacherPanel(
            child: EmptyState(
              message: 'Tidak ada rekaman yang dapat diakses. Rekaman tanpa persetujuan wali tidak tersedia di antrean.',
              icon: Icons.lock_outline_rounded,
            ),
          )
        else
          LayoutBuilder(
            builder: (context, constraints) {
              final queue = _recordingQueue(context, eligible, store);
              final detail = selected == null
                  ? const TeacherPanel(
                      child: EmptyState(message: 'Pilih rekaman dari antrean.'),
                    )
                  : _recordingDetail(context, selected, store);
              if (constraints.maxWidth < 760) {
                return Column(
                  children: [
                    queue,
                    const SizedBox(height: AppTokens.space16),
                    detail,
                  ],
                );
              }
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(width: 320, child: queue),
                  const SizedBox(width: AppTokens.space16),
                  Expanded(child: detail),
                ],
              );
            },
          ),
      ],
    );
  }

  Widget _recordingQueue(
    BuildContext context,
    List<DemoRecording> recordings,
    TeacherDemoStore store,
  ) => SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    child: Row(
      children: [
        for (final recording in recordings)
          SizedBox(
            width: recording.aspect == 'kata' ? 142 : 152,
            child: Card(
              margin: const EdgeInsets.only(right: 8),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
                side: BorderSide(
                  color: recording.id == _selectedId
                      ? ReferenceDesign.teacher
                      : AppTokens.outline,
                  width: recording.id == _selectedId ? 2 : 1,
                ),
              ),
              color: AppTokens.surface,
              child: ListTile(
                key: ValueKey('recording-${recording.id}'),
                contentPadding: const EdgeInsets.symmetric(horizontal: 10),
                horizontalTitleGap: 6,
                minLeadingWidth: 0,
                selected: recording.id == _selectedId,
                leading: CircleAvatar(
                  radius: 15,
                  backgroundColor: const Color(0xFFDDEBF1),
                  child: Text(
                    (store.studentById(recording.studentId)?.name ?? 'Siswa')
                        .split(' ')
                        .take(2)
                        .map((part) => part.characters.first)
                        .join(),
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                title: Text(
                  (store.studentById(recording.studentId)?.name ?? 'Siswa')
                      .split(' ')
                      .first,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                subtitle: Text(
                  '${aspectLabel(recording.aspect)} • ${recording.durationSeconds} dtk',
                  style: const TextStyle(fontSize: 11),
                ),
                trailing: Icon(
                  recording.status == 'dievaluasi'
                      ? Icons.check_circle_outline
                      : Icons.pending_outlined,
                  size: 12,
                ),
                onTap: () {
                  _timer?.cancel();
                  setState(() {
                    _stopAudio();
                    _editing = false;
                    _selectedId = recording.id;
                    _playing = false;
                    _elapsed = 0;
                    _loadEvaluation(recording);
                  });
                },
              ),
            ),
          ),
      ],
    ),
  );

  Widget _recordingDetail(
    BuildContext context,
    DemoRecording recording,
    TeacherDemoStore store,
  ) {
    final student = store.studentById(recording.studentId)!;
    final finalScore =
        recording.accuracyScore == null || recording.fluencyScore == null
        ? null
        : ((recording.accuracyScore! + recording.fluencyScore!) / 2).round();
    return Column(
      children: [
        TeacherPanel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Target bacaan',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: AppTokens.space8),
              Text(
                recording.targetText,
                style: const TextStyle(
                  fontSize: 36,
                  height: 1.25,
                  color: AppTokens.text,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                '${student.name} · ${store.className(student.classId)}',
                style: const TextStyle(
                  fontSize: 11,
                  color: AppTokens.mutedText,
                ),
              ),
              const SizedBox(height: 28),
              Center(
                child: IconButton.filled(
                  key: const ValueKey('toggle-audio-preview'),
                  tooltip: _playing ? 'Hentikan rekaman' : 'Putar rekaman',
                  onPressed: recording.parentConsent ? _togglePlayback : null,
                  icon: Icon(
                    _playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
                  ),
                  style: IconButton.styleFrom(
                    backgroundColor: ReferenceDesign.teacher,
                    fixedSize: const Size(54, 54),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Center(
                child: SizedBox(
                  width: 190,
                  height: 48,
                  child: !_playing
                      ? Image.asset(
                          'assets/images/reference/recording-wave.png',
                          fit: BoxFit.contain,
                          excludeFromSemantics: true,
                        )
                      : CustomPaint(
                          painter: _RecordingWavePainter(
                            _playing ? _elapsed : 0,
                          ),
                        ),
                ),
              ),
              const SizedBox(height: 10),
              Center(
                child: Text(
                  '${_elapsed ~/ 60}:${(_elapsed % 60).toString().padLeft(2, '0')} / ${recording.durationSeconds ~/ 60}:${(recording.durationSeconds % 60).toString().padLeft(2, '0')}',
                ),
              ),
              const SizedBox(height: AppTokens.space8),
              Text(
                LearningSession.enabled
                    ? 'Rekaman privat siswa. Putar untuk menilai.'
                    : 'Rekaman demo. Berkas tidak tersedia.',
                style: const TextStyle(
                  fontSize: 10,
                  color: AppTokens.mutedText,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppTokens.space16),
        TeacherPanel(
          title: recording.status == 'dievaluasi'
              ? 'Evaluasi Guru tersimpan'
              : null,
          child: recording.status == 'dievaluasi' && !_editing
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Ketepatan ${recording.accuracyScore}% • Kelancaran ${recording.fluencyScore}% • Skor bacaan $finalScore%',
                    ),
                    const SizedBox(height: AppTokens.space8),
                    Text(recording.comment),
                    Text('Saran: ${recording.advice}'),
                    const SizedBox(height: AppTokens.space12),
                    OutlinedButton.icon(
                      onPressed: () => setState(() => _editing = true),
                      icon: const Icon(Icons.edit_outlined),
                      label: const Text('Ubah evaluasi'),
                    ),
                  ],
                )
              : _evaluationForm(context, recording),
        ),
        ExpansionTile(
          title: const Text('Persetujuan dan analisis otomatis'),
          children: [
            const SizedBox(height: AppTokens.space12),
            Wrap(
              spacing: AppTokens.space8,
              children: [
                StatusBadge(
                  label: 'Persetujuan wali tercatat',
                  variant: recording.parentConsent
                      ? StatusVariant.success
                      : StatusVariant.warning,
                ),
                StatusBadge(
                  label: student.aiConsent
                      ? 'Persetujuan AI: ya'
                      : 'Persetujuan AI: tidak',
                  variant: student.aiConsent
                      ? StatusVariant.success
                      : StatusVariant.neutral,
                ),
              ],
            ),

            _aiIndication(context, recording, student),
          ],
        ),
      ],
    );
  }

  Widget _aiIndication(
    BuildContext context,
    DemoRecording recording,
    DemoStudent student,
  ) {
    if (LearningSession.enabled) {
      return FutureBuilder<Map<String, dynamic>>(
        future: _analyses.putIfAbsent(
          recording.id,
          () => LearningSession.api.request('guru/rekaman/${recording.id}'),
        ),
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return TeacherPanel(
              child: Column(
                children: [
                  Text('${snapshot.error}'),
                  TextButton(
                    onPressed: () =>
                        setState(() => _analyses.remove(recording.id)),
                    child: const Text('Coba lagi'),
                  ),
                ],
              ),
            );
          }
          final analysis = snapshot.data?['data']?['analisis'];
          return TeacherPanel(
            title: 'Analisis otomatis',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  analysis == null
                      ? 'Analisis otomatis belum tersedia. Penilaian dilakukan oleh Guru.'
                      : 'Status: ${analysis['status']}',
                ),
                if (analysis?['status'] == 'succeeded') ...[
                  Text('Transkrip: ${analysis['transcript'] ?? "?"}'),
                  Text(
                    'Kemiripan: ${analysis['similarity_score'] ?? "?"}% (bukan nilai resmi)',
                  ),
                ],
                if (analysis?['status'] == 'failed')
                  TextButton(
                    onPressed: () async {
                      final saved = await apiAction(
                        context,
                        () => AdminApi.mutate(
                          'guru/rekaman/${recording.id}/analisis-ulang',
                          {},
                        ),
                      );
                      if (saved && mounted) {
                        setState(() => _analyses.remove(recording.id));
                      }
                    },
                    child: const Text('Analisis ulang'),
                  ),
              ],
            ),
          );
        },
      );
    }
    if (!recording.parentConsent || !student.parentConsent) {
      return const TeacherPanel(
        child: Text(
          'Rekaman tidak tersedia karena belum ada persetujuan wali.',
        ),
      );
    }
    if (!recording.aiConsent || !student.aiConsent) {
      return const TeacherPanel(
        child: Text(
          'Analisis AI tidak aktif karena persetujuan AI belum diberikan. Guru tetap dapat menilai secara manual.',
        ),
      );
    }
    if (!recording.aiAllowed) {
      return const TeacherPanel(
        child: Text(
          'Analisis AI hanya digunakan untuk konteks kata dan kalimat. Aspek ini dinilai langsung oleh Guru.',
        ),
      );
    }
    return TeacherPanel(
      title: 'Indikasi analisis otomatis',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          StatusBadge(
            label: 'Indikasi • bukan nilai resmi',
            variant: StatusVariant.info,
          ),
          const SizedBox(height: AppTokens.space12),
          Text('Kemiripan simulasi: ${recording.simulatedAiSimilarity}%'),
          const SizedBox(height: AppTokens.space8),
          Text('Contoh transkrip simulasi: “${recording.targetText}”'),
          const SizedBox(height: AppTokens.space8),
          const Text(
            'Periksa dengan mendengarkan. Keputusan akhir dan nilai tetap ditetapkan Guru.',
          ),
          const SizedBox(height: AppTokens.space12),
          TextButton.icon(
            onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Analisis ulang simulasi selesai.')),
            ),
            icon: const Icon(Icons.refresh_rounded),
            label: const Text('Analisis ulang simulasi'),
          ),
        ],
      ),
    );
  }

  Widget _evaluationForm(BuildContext context, DemoRecording recording) => Form(
    key: _formKey,
    child: Column(
      children: [
        const Align(
          alignment: Alignment.centerLeft,
          child: ReferenceEyebrow('Penilaian guru', teacher: true),
        ),
        const SizedBox(height: 8),
        const Align(
          alignment: Alignment.centerLeft,
          child: Text(
            'Kelancaran membaca',
            style: TextStyle(fontSize: 22, letterSpacing: -.7),
          ),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            for (var level = 1; level <= 4; level++) ...[
              if (level > 1) const SizedBox(width: 5),
              Expanded(
                child: OutlinedButton(
                  key: ValueKey('evaluation-fluency-level-$level'),
                  onPressed: () =>
                      setState(() => _fluency.text = '${level * 25}'),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      vertical: 10,
                      horizontal: 2,
                    ),
                    backgroundColor: _fluency.text == '${level * 25}'
                        ? ReferenceDesign.teacher
                        : Colors.white,
                    foregroundColor: _fluency.text == '${level * 25}'
                        ? Colors.white
                        : AppTokens.text,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(7),
                    ),
                  ),
                  child: Column(
                    children: [
                      Text(
                        '$level',
                        style: const TextStyle(
                          fontSize: 21,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        [
                          'Perlu bantuan',
                          'Berkembang',
                          'Baik',
                          'Lancar',
                        ][level - 1],
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 7),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(child: _scoreField(_accuracy, 'Nilai ketepatan')),
            const SizedBox(width: AppTokens.space12),
            Expanded(child: _scoreField(_fluency, 'Nilai kelancaran')),
          ],
        ),
        const SizedBox(height: AppTokens.space16),
        TextFormField(
          key: const ValueKey('evaluation-comment'),
          controller: _comment,
          minLines: 2,
          maxLines: 4,
          decoration: const InputDecoration(labelText: 'Komentar untuk siswa'),
          validator: (value) => value == null || value.trim().isEmpty
              ? 'Komentar perlu diisi.'
              : null,
        ),
        const SizedBox(height: AppTokens.space16),
        TextFormField(
          key: const ValueKey('evaluation-advice'),
          controller: _advice,
          minLines: 2,
          maxLines: 4,
          decoration: const InputDecoration(labelText: 'Saran latihan'),
          validator: (value) => value == null || value.trim().isEmpty
              ? 'Saran latihan perlu diisi.'
              : null,
        ),
        const SizedBox(height: AppTokens.space16),
        SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            key: const ValueKey('save-evaluation'),
            onPressed: recording.parentConsent
                ? () => _saveEvaluation(recording)
                : null,
            icon: const Icon(Icons.fact_check_outlined),
            label: const Text('Simpan penilaian Guru'),
          ),
        ),
      ],
    ),
  );

  Widget _scoreField(
    TextEditingController controller,
    String label,
  ) => TextFormField(
    key: ValueKey(
      controller == _accuracy ? 'evaluation-accuracy' : 'evaluation-fluency',
    ),
    controller: controller,
    keyboardType: TextInputType.number,
    inputFormatters: [
      FilteringTextInputFormatter.digitsOnly,
      LengthLimitingTextInputFormatter(3),
    ],
    decoration: InputDecoration(labelText: label, suffixText: '/ 100'),
    validator: (value) {
      final score = int.tryParse(value ?? '');
      return score == null || score < 0 || score > 100 ? 'Isi 0–100.' : null;
    },
  );

  void _loadEvaluation(DemoRecording recording) {
    _accuracy.text = recording.accuracyScore?.toString() ?? '';
    _fluency.text = recording.fluencyScore?.toString() ?? '';
    _comment.text = recording.comment;
    _advice.text = recording.advice;
  }

  Future<void> _saveEvaluation(DemoRecording recording) async {
    if (!_formKey.currentState!.validate()) return;
    if (LearningSession.enabled) {
      final saved = await apiAction(
        context,
        () => AdminApi.mutate(
          recording.evaluationId == null
              ? 'guru/rekaman/${recording.id}/evaluasi'
              : 'guru/evaluasi/${recording.evaluationId}',
          {
            'nilai_ketepatan': int.parse(_accuracy.text),
            'nilai_kelancaran': int.parse(_fluency.text),
            'komentar': _comment.text.trim(),
            'saran': _advice.text.trim(),
            if (recording.evaluationId != null) 'revision': recording.revision,
          },
          method: recording.evaluationId == null ? 'POST' : 'PUT',
        ),
      );
      if (saved && mounted) setState(() => _editing = false);
      return;
    }
    TeacherDemoStore.instance.saveEvaluation(
      recordingId: recording.id,
      accuracy: int.parse(_accuracy.text),
      fluency: int.parse(_fluency.text),
      comment: _comment.text.trim(),
      advice: _advice.text.trim(),
    );
  }

  Future<void> _togglePlayback() async {
    if (LearningSession.enabled) {
      if (_playBusy || _selectedId == null) return;
      if (_playing) {
        _stopAudio();
        return;
      }
      final selected = _selectedId;
      setState(() => _playBusy = true);
      final saved = await apiAction(context, () async {
        final bytes = await LearningSession.api.download(
          'guru/rekaman/$selected/audio',
        );
        if (!mounted || selected != _selectedId || _route?.isCurrent == false) {
          return;
        }
        if (_audio == null) {
          _audio = RecordingService();
          _playerStates = _audio!.playback.onPlayerStateChanged.listen((state) {
            if (mounted) {
              setState(() => _playing = state == PlayerState.playing);
            }
          });
          _position = _audio!.playback.onPositionChanged.listen((position) {
            if (mounted) setState(() => _elapsed = position.inSeconds);
          });
          _ended = _audio!.playback.onPlayerComplete.listen((_) {
            if (mounted) setState(() => _playing = false);
          });
        }
        await _audio!.play(
          bytes,
          mimeType: bytes.length > 12 && bytes[0] == 82 && bytes[1] == 73
              ? 'audio/wav'
              : 'audio/mp4',
        );
      });
      if (mounted) {
        setState(() {
          _playing = saved && selected == _selectedId;
          _playBusy = false;
        });
      }
      return;
    }
    final matches = TeacherDemoStore.instance.recordings.where(
      (item) => item.id == _selectedId,
    );
    final recording = matches.isEmpty ? null : matches.first;
    if (recording == null) return;
    _timer?.cancel();
    if (_playing) {
      setState(() => _playing = false);
      return;
    }
    setState(() => _playing = true);
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) return timer.cancel();
      setState(() {
        _elapsed++;
        if (_elapsed >= recording.durationSeconds) {
          _elapsed = 0;
          _playing = false;
          timer.cancel();
        }
      });
    });
  }
}

class _RecordingWavePainter extends CustomPainter {
  const _RecordingWavePainter(this.position);
  final int position;
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFF789AB8)
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < 32; i++) {
      final height = 9.0 + ((i * 17 + position * 3) % 35);
      final x = i * size.width / 32;
      canvas.drawLine(
        Offset(x, (size.height - height) / 2),
        Offset(x, (size.height + height) / 2),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_RecordingWavePainter oldDelegate) =>
      oldDelegate.position != position;
}
