import '../../../core/theme/theme_palette.dart';

import 'package:audioplayers/audioplayers.dart';

import '../../../core/api/learning_session.dart';
import '../../../core/api/admin_api.dart';
import '../../../core/audio/recording_service.dart';
import '../../../core/components/api_action.dart';
import '../../../app/learning_route_observer.dart';

import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/theme/app_tokens.dart';
import '../../../core/components/reference_design.dart';
import '../teacher_demo_store.dart';
import '../teacher_widgets.dart';

class AudioReviewPage extends StatefulWidget {
  const AudioReviewPage({this.recordingId, super.key});

  final int? recordingId;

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
  bool _detail = false;
  int _tab = 0;
  final _search = TextEditingController();
  int _elapsed = 0;
  Timer? _timer;
  RecordingService? _audio;
  StreamSubscription<Duration>? _position;
  StreamSubscription<void>? _ended;
  StreamSubscription<PlayerState>? _playerStates;
  final _analyses = <int, Future<Map<String, dynamic>>>{};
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
    final requested = widget.recordingId == null
        ? null
        : eligible.where((item) => item.id == widget.recordingId).firstOrNull;
    final first =
        requested ??
        (pending.isEmpty
            ? (eligible.isEmpty ? null : eligible.first)
            : pending.first);
    _selectedId = first?.id;
    _detail = requested != null;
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
    _search.dispose();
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
    if (_detail && selected != null) {
      return ListView(
        padding: ReferenceDesign.pagePadding,
        children: [
          _detailHead(context, selected, store),
          const SizedBox(height: 18),
          _recordingDetail(context, selected, store),
        ],
      );
    }
    final query = _search.text.trim().toLowerCase();
    final waiting = eligible.where((item) => item.status == 'terkirim');
    final done = eligible.where((item) => item.status != 'terkirim');
    final rows = (_tab == 0 ? waiting : done).where((item) {
      if (query.isEmpty) return true;
      final name = store.studentById(item.studentId)?.name ?? '';
      return name.toLowerCase().contains(query) ||
          item.targetText.toLowerCase().contains(query);
    }).toList();
    return ListView(
      padding: ReferenceDesign.pagePadding,
      children: [
        const TeacherPageHeading(
          section: 'Evaluasi rekaman',
          title: 'Antrean baca lisan',
          subtitle: 'Nilai resmi selalu ditentukan oleh guru.',
        ),
        _queueTabs(waiting.length, done.length),
        const SizedBox(height: 16),
        TextField(
          key: const ValueKey('recording-search'),
          controller: _search,
          onChanged: (_) => setState(() {}),
          decoration: const InputDecoration(
            hintText: 'Cari siswa, kelas, atau target bacaan',
            prefixIcon: Icon(Icons.search_rounded),
          ),
        ),
        const SizedBox(height: 18),
        Text(
          'ANTREAN PENILAIAN',
          style: TextStyle(
            fontSize: 10,
            letterSpacing: 1.2,
            fontWeight: FontWeight.w800,
            color: ThemePalette.of(context)
                .resolve(ReferenceDesign.teacherBody)
                .withValues(alpha: .7),
          ),
        ),
        const SizedBox(height: 10),
        if (eligible.isEmpty)
          const TeacherPanel(
            child: EmptyState(
              message: 'Tidak ada rekaman yang dapat diakses. Rekaman tanpa persetujuan wali tidak tersedia di antrean.',
              icon: Icons.lock_outline_rounded,
            ),
          )
        else if (rows.isEmpty)
          const EmptyState(
            message: 'Tidak ada rekaman pada filter ini.',
            icon: Icons.mic_none_rounded,
          )
        else
          for (final recording in rows) _queueRow(recording, store),
      ],
    );
  }

  Widget _queueTabs(int waiting, int done) => Container(
    decoration: BoxDecoration(
      border: Border(
        bottom: BorderSide(
          color: ThemePalette.of(context)
              .stroke(ReferenceDesign.teacherHairline),
        ),
      ),
    ),
    child: SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          _tabButton('Menunggu', waiting, 0),
          const SizedBox(width: 26),
          _tabButton('Sudah dinilai', done, 1),
        ],
      ),
    ),
  );

  Widget _tabButton(String label, int count, int index) => InkWell(
    key: ValueKey('recording-tab-$index'),
    onTap: () => setState(() {
      _tab = index;
      _selectedId = null;
    }),
    child: Container(
      padding: const EdgeInsets.only(top: 4, bottom: 12),
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(
            color: _tab == index
                ? ThemePalette.of(context).resolve(ReferenceDesign.teacher)
                : Colors.transparent,
            width: 2.5,
          ),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 14.5,
              fontWeight: FontWeight.w700,
              color: _tab == index
                  ? ThemePalette.of(context).resolve(ReferenceDesign.teacher)
                  : ThemePalette.of(context)
                        .resolve(ReferenceDesign.teacherBody),
            ),
          ),
          if (count > 0) ...[
            const SizedBox(width: 7),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
              decoration: BoxDecoration(
                color: ThemePalette.of(context).fillTone(0xFFF4C89A),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                '$count',
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w800,
                  color: ThemePalette.of(context)
                      .resolve(ReferenceDesign.teacherDeep),
                ),
              ),
            ),
          ],
        ],
      ),
    ),
  );

  Widget _queueRow(DemoRecording recording, TeacherDemoStore store) {
    final student = store.studentById(recording.studentId);
    final name = student?.name ?? 'Siswa';
    final pending = recording.status == 'terkirim';
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: ThemePalette.of(context).fill(ThemePalette.of(context).surface),
        borderRadius: ReferenceDesign.tileRadius,
        child: InkWell(
          key: ValueKey('recording-${recording.id}'),
          borderRadius: ReferenceDesign.tileRadius,
          onTap: () {
            _timer?.cancel();
            setState(() {
              _stopAudio();
              _selectedId = recording.id;
              _detail = true;
              _playing = false;
              _elapsed = 0;
              _loadEvaluation(recording);
            });
          },
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Stack(
                      clipBehavior: Clip.none,
                      children: [
                        Container(
                          width: 42,
                          height: 42,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: ThemePalette.of(context)
                                .fill(ReferenceDesign.teacherTile),
                            borderRadius: BorderRadius.circular(21),
                          ),
                          child: Text(
                            _initials(name),
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                              color: ThemePalette.of(context)
                                  .resolve(ReferenceDesign.teacherDeep),
                            ),
                          ),
                        ),
                        if (pending)
                          Positioned(
                            right: 0,
                            bottom: 2,
                            child: Container(
                              width: 8,
                              height: 8,
                              decoration: BoxDecoration(
                                color: ThemePalette.of(context)
                                    .fill(ReferenceDesign.orange),
                                shape: BoxShape.circle,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${store.className(student?.classId ?? 0)} · ${aspectLabel(recording.aspect).toUpperCase()}',
                            style: TextStyle(
                              fontSize: 9.5,
                              letterSpacing: 1,
                              fontWeight: FontWeight.w800,
                              color: ThemePalette.of(context)
                                  .resolve(ReferenceDesign.teacherBody),
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            name,
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                              color: ThemePalette.of(context).text,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Icon(
                      Icons.arrow_forward_rounded,
                      size: 18,
                      color: ThemePalette.of(context)
                          .resolve(ReferenceDesign.teacherBody),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  'Target: “${recording.targetText}”',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13,
                    color: ThemePalette.of(context)
                        .resolve(ReferenceDesign.teacherBody),
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Icon(
                      Icons.mic_none_rounded,
                      size: 16,
                      color: ThemePalette.of(context)
                          .resolve(ReferenceDesign.teacherBody),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      _mmss(recording.durationSeconds),
                      style: TextStyle(
                        fontSize: 12.5,
                        color: ThemePalette.of(context)
                            .resolve(ReferenceDesign.teacherBody),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  pending ? 'Menunggu' : 'Sudah dinilai',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: pending
                        ? ThemePalette.of(context)
                              .resolve(ReferenceDesign.teacher)
                        : ThemePalette.of(context)
                              .resolve(ReferenceDesign.teacherBody),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _detailHead(
    BuildContext context,
    DemoRecording recording,
    TeacherDemoStore store,
  ) {
    final student = store.studentById(recording.studentId);
    final pending = recording.status == 'terkirim';
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Material(
          color: ThemePalette.of(context)
              .fill(ThemePalette.of(context).surface),
          shape: CircleBorder(
            side: BorderSide(
              color: ThemePalette.of(context)
                  .stroke(ReferenceDesign.teacherHairline),
            ),
          ),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: () {
              _stopAudio();
              setState(() => _detail = false);
            },
            child: SizedBox(
              width: 38,
              height: 38,
              child: Icon(
                Icons.arrow_back_rounded,
                size: 19,
                color: ThemePalette.of(context)
                    .resolve(ReferenceDesign.teacherDeep),
              ),
            ),
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${pending ? 'Menunggu penilaian' : 'Evaluasi selesai'} · Kelas ${store.className(student?.classId ?? 0)}'
                    .toUpperCase(),
                style: TextStyle(
                  fontSize: 10.5,
                  letterSpacing: 1.1,
                  fontWeight: FontWeight.w800,
                  color: ThemePalette.of(context)
                      .resolve(ReferenceDesign.teacher),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                student?.name ?? 'Siswa',
                style: TextStyle(
                  fontSize: 28,
                  letterSpacing: -1,
                  height: 1.15,
                  color: ThemePalette.of(context).text,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Latihan ${aspectLabel(recording.aspect).toLowerCase()} · ${_mmss(recording.durationSeconds)}',
                style: TextStyle(
                  fontSize: 13,
                  color: ThemePalette.of(context)
                      .resolve(ReferenceDesign.teacherBody),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _recordingDetail(
    BuildContext context,
    DemoRecording recording,
    TeacherDemoStore store,
  ) {
    final student = store.studentById(recording.studentId)!;
    return Column(
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(22, 22, 22, 24),
          decoration: BoxDecoration(
            color: ThemePalette.of(context).fill(ReferenceDesign.teacher),
            borderRadius: ReferenceDesign.tileRadius,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'TARGET BACAAN',
                style: TextStyle(
                  fontSize: 10.5,
                  letterSpacing: 1.4,
                  fontWeight: FontWeight.w800,
                  color: ThemePalette.of(context).tone(0xFFF4C89A),
                ),
              ),
              const SizedBox(height: 22),
              Text(
                recording.targetText,
                style: TextStyle(
                  fontSize: 42,
                  height: 1.15,
                  fontWeight: FontWeight.w600,
                  color: ThemePalette.of(context).tone(0xFFFFFFFF),
                ),
              ),
              const SizedBox(height: 22),
              Text(
                aspectLabel(recording.aspect),
                style: TextStyle(
                  fontSize: 12.5,
                  color: ThemePalette.of(context)
                      .tone(0xFFFFFFFF)
                      .withValues(alpha: .78),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          decoration: BoxDecoration(
            color: ThemePalette.of(context).fill(ReferenceDesign.teacherTint),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(
            children: [
              IconButton.filled(
                key: const ValueKey('toggle-audio-preview'),
                tooltip: _playing ? 'Hentikan rekaman' : 'Putar rekaman',
                onPressed: recording.parentConsent ? _togglePlayback : null,
                icon: Icon(
                  _playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
                ),
                style: IconButton.styleFrom(
                  backgroundColor: ThemePalette.of(context)
                      .fill(ReferenceDesign.teacher),
                  fixedSize: const Size(42, 42),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  children: [
                    SizedBox(
                      height: 32,
                      child: CustomPaint(
                        painter: _RecordingWavePainter(
                          _playing ? _elapsed : 0,
                          ThemePalette.of(context),
                        ),
                        size: Size.infinite,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Text(
                          _mmss(_elapsed),
                          style: TextStyle(
                            fontSize: 10,
                            color: ThemePalette.of(context)
                                .resolve(ReferenceDesign.teacherBody),
                          ),
                        ),
                        const Spacer(),
                        Text(
                          _mmss(recording.durationSeconds),
                          style: TextStyle(
                            fontSize: 10,
                            color: ThemePalette.of(context)
                                .resolve(ReferenceDesign.teacherBody),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.only(left: 14),
          decoration: BoxDecoration(
            border: Border(
              left: BorderSide(
                color: ThemePalette.of(context).stroke(ReferenceDesign.orange),
                width: 3,
              ),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'CATATAN PRIVASI',
                style: TextStyle(
                  fontSize: 10,
                  letterSpacing: 1.2,
                  fontWeight: FontWeight.w800,
                  color: ThemePalette.of(context)
                      .resolve(ReferenceDesign.teacherBody),
                ),
              ),
              const SizedBox(height: 5),
              Text(
                LearningSession.enabled
                    ? 'Rekaman privat siswa. Putar untuk menilai.'
                    : 'Rekaman demo. Berkas tidak tersedia.',
                style: TextStyle(
                  fontSize: 13.5,
                  height: 1.5,
                  color: ThemePalette.of(context)
                      .resolve(ReferenceDesign.teacherBody),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        _evaluationForm(context, recording),
        const SizedBox(height: 8),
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

  Widget _evaluationForm(BuildContext context, DemoRecording recording) {
    final student = TeacherDemoStore.instance.studentById(recording.studentId);
    final first = (student?.name ?? 'Siswa').split(' ').first;
    final accuracy = int.tryParse(_accuracy.text);
    final fluency = int.tryParse(_fluency.text);
    final official = accuracy == null || fluency == null
        ? null
        : ((accuracy + fluency) / 2).round();
    return Form(
      key: _formKey,
      child: Container(
        padding: const EdgeInsets.fromLTRB(18, 20, 18, 18),
        decoration: BoxDecoration(
          color: ThemePalette.of(context)
              .fill(ThemePalette.of(context).surface),
          borderRadius: ReferenceDesign.panelRadius,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'PENILAIAN RESMI GURU',
              style: TextStyle(
                fontSize: 10.5,
                letterSpacing: 1.2,
                fontWeight: FontWeight.w800,
                color: ThemePalette.of(context)
                    .resolve(ReferenceDesign.teacher),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              recording.evaluationId == null
                  ? 'Nilai bacaan $first'
                  : 'Hasil evaluasi',
              style: TextStyle(
                fontSize: 24,
                letterSpacing: -.8,
                color: ThemePalette.of(context).text,
              ),
            ),
            const SizedBox(height: 16),
            _scoreSlider(_accuracy, 'Ketepatan'),
            const SizedBox(height: 12),
            _scoreSlider(_fluency, 'Kelancaran'),
            const SizedBox(height: 14),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
              decoration: BoxDecoration(
                color: ThemePalette.of(context)
                    .fill(ReferenceDesign.teacherTint),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Nilai resmi',
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'Rata-rata ketepatan dan kelancaran',
                          style: TextStyle(
                            fontSize: 11.5,
                            color: ThemePalette.of(context)
                                .resolve(ReferenceDesign.teacherBody),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    official?.toString() ?? '–',
                    style: TextStyle(
                      fontSize: 30,
                      fontWeight: FontWeight.w800,
                      color: ThemePalette.of(context)
                          .resolve(ReferenceDesign.teacher),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            const Text(
              'Catatan untuk siswa',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            TextFormField(
              key: const ValueKey('evaluation-comment'),
              controller: _comment,
              minLines: 3,
              maxLines: 5,
              decoration: const InputDecoration(
                hintText: 'Tulis apresiasi yang spesifik…',
              ),
              validator: (value) => value == null || value.trim().isEmpty
                  ? 'Komentar perlu diisi.'
                  : null,
            ),
            const SizedBox(height: 16),
            const Text(
              'Saran pembelajaran',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            TextFormField(
              key: const ValueKey('evaluation-advice'),
              controller: _advice,
              minLines: 3,
              maxLines: 5,
              decoration: const InputDecoration(
                hintText: 'Berikan satu langkah berikutnya…',
              ),
              validator: (value) => value == null || value.trim().isEmpty
                  ? 'Saran latihan perlu diisi.'
                  : null,
            ),
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                key: const ValueKey('save-evaluation'),
                onPressed: recording.parentConsent
                    ? () => _saveEvaluation(recording)
                    : null,
                icon: const Icon(Icons.check_rounded),
                label: Text(
                  recording.evaluationId == null
                      ? 'Simpan penilaian'
                      : 'Simpan revisi',
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _scoreSlider(TextEditingController controller, String label) {
    final score = (int.tryParse(controller.text) ?? 0).clamp(0, 100);
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: ThemePalette.of(context)
              .stroke(ReferenceDesign.teacherHairline),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Text(
                controller.text.isEmpty ? '–' : '$score',
                style: TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.w800,
                  color: ThemePalette.of(context)
                      .resolve(ReferenceDesign.teacherDeep),
                ),
              ),
            ],
          ),
          Slider(
            key: ValueKey(
              controller == _accuracy
                  ? 'evaluation-accuracy'
                  : 'evaluation-fluency',
            ),
            value: score.toDouble(),
            min: 0,
            max: 100,
            divisions: 100,
            activeColor: ThemePalette.of(context)
                .resolve(ReferenceDesign.teacher),
            onChanged: (value) =>
                setState(() => controller.text = '${value.round()}'),
          ),
          Row(
            children: [
              Text(
                '0 — perlu bantuan',
                style: TextStyle(
                  fontSize: 9.5,
                  color: ThemePalette.of(context)
                      .resolve(ReferenceDesign.teacherBody)
                      .withValues(alpha: .75),
                ),
              ),
              const Spacer(),
              Text(
                '100 — lancar',
                style: TextStyle(
                  fontSize: 9.5,
                  color: ThemePalette.of(context)
                      .resolve(ReferenceDesign.teacherBody)
                      .withValues(alpha: .75),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _loadEvaluation(DemoRecording recording) {
    _accuracy.text = recording.accuracyScore?.toString() ?? '';
    _fluency.text = recording.fluencyScore?.toString() ?? '';
    _comment.text = recording.comment;
    _advice.text = recording.advice;
  }

  Future<void> _saveEvaluation(DemoRecording recording) async {
    if (!_formKey.currentState!.validate()) return;
    if (int.tryParse(_accuracy.text) == null ||
        int.tryParse(_fluency.text) == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Isi nilai ketepatan dan kelancaran.')),
      );
      return;
    }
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
      if (saved && mounted) setState(() {});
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

String _mmss(int seconds) =>
    '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}';

String _initials(String name) => name
    .trim()
    .split(RegExp(r'\s+'))
    .take(2)
    .map((part) => part.isEmpty ? '' : part.characters.first)
    .join();

class _RecordingWavePainter extends CustomPainter {
  const _RecordingWavePainter(this.position, this.palette);
  final int position;
  final ThemePalette palette;
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = palette.resolve(ReferenceDesign.teacher).withValues(alpha: .8)
      ..strokeWidth = 3.5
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
      oldDelegate.palette.dark != palette.dark ||
      oldDelegate.palette.teacher != palette.teacher ||
      oldDelegate.position != position;
}
