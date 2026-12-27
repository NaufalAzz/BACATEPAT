import '../../../core/theme/theme_palette.dart';
import '../alphabet/alphabet_audio_controller.dart';
import '../alphabet/alphabet_data.dart';

import 'package:audioplayers/audioplayers.dart';

import 'dart:typed_data';

import '../../../core/audio/recording_service.dart';
import '../../../core/audio/recording_request.dart';
import '../../../core/audio/device_permissions.dart';
import '../../../core/components/api_action.dart';
import '../../../core/components/reference_design.dart';
import '../../../app/learning_route_observer.dart';

import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/api/learning_session.dart';
import '../../../core/api/bacatepat_api.dart';
import '../../../core/api/public_question_data.dart';

import '../../../app/app_session.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/motion/app_motion.dart';
import '../../teacher/teacher_demo_store.dart';
import '../student_demo_store.dart';
import '../student_widgets.dart';
import '../../../core/components/reference_profile.dart';
import '../../../core/feedback/feedback_settings.dart';

class StudentRecordingPage extends StatefulWidget {
  const StudentRecordingPage({
    this.targetText,
    this.request,
    this.demoQuestion,
    super.key,
  });
  final RecordingRequest? request;
  final String? targetText;
  final DemoQuestion? demoQuestion;

  @override
  State<StudentRecordingPage> createState() => _StudentRecordingPageState();
}

class _StudentRecordingPageState extends State<StudentRecordingPage>
    with WidgetsBindingObserver, RouteAware {
  Timer? _timer;
  Timer? _demoExpiryTimer;
  int _seconds = 0;
  bool _recording = false;
  bool _readyToPlay = false;
  bool _playing = false;
  bool _sent = false;
  bool _demoGuardianConfirmed = false;
  bool _demoCompleted = false;
  bool _demoExpired = false;
  bool _paused = false;
  bool _playbackCompleted = false;
  bool _consentDialogOpen = false;
  bool _permissionRequestInFlight = false;

  RecordingService? _service;
  AlphabetAudioController? _exampleAudio;
  Uint8List? _clip;
  RecordingRequest? _request;
  bool _busy = false;
  bool _permissionDenied = false;
  String? _error;
  ModalRoute<void>? _route;
  StreamSubscription<void>? _ended;
  StreamSubscription<PlayerState>? _playerStates;

  String get _recordButtonLabel {
    if (_busy) return 'Menyiapkan';
    if (_recording) return 'Hentikan Rekaman';
    if (_readyToPlay) return 'Rekam Ulang';
    if (_permissionDenied || _error != null) return 'Coba Rekam Lagi';
    return 'Mulai Rekaman';
  }

  @override
  void initState() {
    super.initState();
    _request = widget.request;
    WidgetsBinding.instance.addObserver(this);
    final expiry = LearningSession.demoExpiresAt;
    if (LearningSession.isDemo) {
      if (expiry == null) {
        _demoExpired = true;
      } else {
        final remaining = expiry.difference(DateTime.now());
        if (remaining <= Duration.zero) {
          _demoExpired = true;
        } else {
          _demoExpiryTimer = Timer(remaining, _expireDemo);
        }
      }
    }
    if (LearningSession.enabled &&
        !LearningSession.isDemo &&
        _request == null) {
      _busy = true;
      unawaited(_prepare());
    }
  }

  Future<void> _prepare() async {
    try {
      final store = TeacherDemoStore.instance;
      final candidates = store.questions.where(
        (q) =>
            q.type == 'Baca lisan' &&
            q.status == 'disetujui' &&
            q.usage != 'diagnostik' &&
            q.materialId != null,
      );
      if (candidates.isEmpty) {
        throw const ApiError(
          'Belum ada latihan baca lisan yang tersedia. Minta Guru menambahkan soal.',
          422,
        );
      }
      final material = candidates.first.materialId!;
      final data = (await LearningSession.api.request(
        'siswa/latihan/mulai',
        body: {'materi_id': material},
      ))['data'];
      final rows = (data['soal'] as List).where(
        (r) => r['tipe'] == 'oral_reading' && r['terkirim'] != true,
      );
      if (rows.isEmpty) {
        throw const ApiError(
          'Rekaman latihan ini sudah terkirim. Lanjutkan latihan untuk menyelesaikannya.',
          409,
        );
      }
      final row = rows.first;
      if (mounted) {
        setState(
          () => _request = RecordingRequest(
            questionId: row['soal_id'],
            attemptId: data['hasil_id'],
            targetText: row['teks_target'],
          ),
        );
      }
    } catch (error) {
      if (mounted) {
        setState(
          () => _error = studentRequestMessage(
            error,
            action: 'menyiapkan bacaan lisan',
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  RecordingService get _audio {
    if (_service == null) {
      final service = _service = RecordingService();
      service.onInterrupted = () {
        _cancel();
        if (mounted) {
          setState(
            () => _error = 'Mikrofon terinterupsi. Silakan rekam ulang.',
          );
        }
      };
      _playerStates = service.playback.onPlayerStateChanged.listen((state) {
        if (mounted) {
          setState(() {
            _playing = state == PlayerState.playing;
            _paused = state == PlayerState.paused;
            if (state == PlayerState.completed) _playbackCompleted = true;
          });
        }
      });
      _ended = service.playback.onPlayerComplete.listen((_) {
        if (mounted) {
          setState(() {
            _playing = false;
            _paused = false;
            _playbackCompleted = true;
          });
        }
      });
    }
    return _service!;
  }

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

  void _cancel() {
    _timer?.cancel();
    unawaited(_exampleAudio?.stop() ?? Future.value());
    unawaited(_service?.cancel().catchError((Object _) {}) ?? Future.value());
    _clip = null;
    if (mounted) {
      setState(() {
        _recording = false;
        _playing = false;
        _readyToPlay = false;
        _seconds = 0;
        _paused = false;
        _playbackCompleted = false;
        if (LearningSession.isDemo) _demoGuardianConfirmed = false;
      });
    }
  }

  void _expireDemo() {
    if (!mounted || !LearningSession.isDemo) return;
    _cancel();
    setState(() => _demoExpired = true);
  }

  @override
  void didPushNext() {
    if (!_consentDialogOpen) _cancel();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Android briefly reports `inactive` while showing the microphone
    // permission prompt. Cancelling there races the pending recorder start.
    if (!_permissionRequestInFlight &&
        (state == AppLifecycleState.paused ||
            state == AppLifecycleState.hidden ||
            state == AppLifecycleState.detached)) {
      _cancel();
    }
  }

  @override
  void didUpdateWidget(covariant StudentRecordingPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!LearningSession.isDemo &&
        LearningSession.enabled &&
        AppSession.studentId != null &&
        !StudentDemoStore.instance.student.parentConsent) {
      _cancel();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    learningRouteObserver.unsubscribe(this);
    _timer?.cancel();
    _demoExpiryTimer?.cancel();
    _exampleAudio?.dispose();
    _ended?.cancel();
    _playerStates?.cancel();
    _clip = null;
    unawaited(_service?.dispose().catchError((Object _) {}) ?? Future.value());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final student = StudentDemoStore.instance.student;
    final target =
        _request?.targetText ??
        widget.targetText ??
        (LearningSession.enabled
            ? 'Pilih soal baca lisan dari latihan atau tes diagnostik.'
            : 'Ibu baca buku.');
    final isDemo = LearningSession.isDemo;
    if (isDemo && !_demoQuestionAuthorized) {
      return const Center(
        child: StudentEmptyState(
          message: 'Soal baca lisan demo ini tidak tersedia atau tidak disetujui. Buka dari latihan demo yang tersedia.',
        ),
      );
    }
    if (isDemo && _demoExpired) {
      return const Center(
        child: StudentEmptyState(
          message: 'Sesi demo berakhir. Rekaman sementara telah dihapus dari perangkat.',
        ),
      );
    }
    if (isDemo && _demoCompleted) {
      return ColoredBox(
        color: ThemePalette.of(context).fillTone(0xFFFBF8F0),
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            const SizedBox(height: 34),
            TweenAnimationBuilder<double>(
              tween: Tween(begin: .75, end: 1),
              duration: AppMotion.duration(context, AppMotion.entrance),
              builder: (context, scale, child) =>
                  Transform.scale(scale: scale, child: child),
              child: Icon(
                Icons.check_circle_rounded,
                size: 78,
                color: ThemePalette.of(context).primary,
              ),
            ),
            const SizedBox(height: 18),
            const StudentPageHeading(
              title: 'Bacaan selesai!',
              subtitle: 'Kamu sudah berlatih membaca dengan suaramu sendiri.',
            ),
            const SizedBox(height: 14),
            const Text(
              'Rekaman sementara telah dihapus. Tidak ada nilai atau penilaian guru yang dibuat.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            StudentAction(
              label: 'Kembali ke latihan',
              icon: Icons.arrow_back,
              onPressed: () => Navigator.of(context).maybePop(true),
            ),
          ],
        ),
      );
    }
    final palette = ThemePalette.of(context);
    final status = isDemo
        ? _demoGuardianConfirmed
              ? 'Wali menyetujui rekaman lokal untuk halaman ini'
              : 'Persetujuan wali belum diberikan'
        : _permissionDenied
        ? 'Izin mikrofon ditolak'
        : student.parentConsent
        ? _recording
              ? 'Sedang merekam'
              : _readyToPlay
              ? 'Rekaman siap diputar'
              : 'Persetujuan wali tersedia'
        : 'Persetujuan wali belum tersedia';
    final targetCard = Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      decoration: BoxDecoration(
        color: palette.fillTone(0xFFFFFFFF),
        border: Border.all(color: palette.strokeTone(0xFFC8DED4)),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'BACAANMU',
            style: TextStyle(
              fontSize: 11,
              letterSpacing: 1,
              color: palette.primary,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            target,
            textAlign: TextAlign.start,
            style: TextStyle(
              fontSize: 24,
              height: 1.35,
              color: palette.text,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: _recording || _busy ? null : _example,
            icon: const Icon(Icons.play_arrow_rounded, size: 20),
            label: const Text('Dengarkan contoh'),
          ),
        ],
      ),
    );
    final recorderPanel = Container(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 18),
      decoration: BoxDecoration(
        color: palette.fillTone(0xFFEAF5EF),
        border: Border.all(color: palette.strokeTone(0xFFC8DED4)),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              'REKAM BACAAN',
              style: TextStyle(
                fontSize: 11,
                letterSpacing: 1,
                color: palette.primary,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(height: 12),
          Semantics(
            liveRegion: true,
            child: Align(
              alignment: Alignment.centerLeft,
              child: Row(
                children: [
                  Icon(
                    _permissionDenied || (!isDemo && !student.parentConsent)
                        ? Icons.lock_open_outlined
                        : Icons.lock_outline,
                    size: 16,
                    color: _permissionDenied ? palette.accent : palette.primary,
                  ),
                  const SizedBox(width: 7),
                  Expanded(
                    child: Text(
                      status,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 12, color: palette.mutedText),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            _recording
                ? 'Hentikan rekaman setelah selesai membaca.'
                : _readyToPlay
                ? 'Dengarkan hasilnya atau rekam ulang.'
                : 'Siap merekam? Tekan tombol mikrofon untuk mulai.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 14,
              color: palette.text,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            'Maksimal 60 detik${_seconds > 0 ? ' \u00b7 $_seconds detik' : ''}',
            style: TextStyle(fontSize: 12, color: palette.mutedText),
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: 176,
            height: 176,
            child: Stack(
              alignment: Alignment.center,
              children: [
                AnimatedContainer(
                  duration: AppMotion.duration(context, AppMotion.quick),
                  width: 176,
                  height: 176,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: _recording
                        ? palette.fillTone(0xFFF9E3DD)
                        : palette.fillTone(0xFFDCEEE5),
                  ),
                ),
                Container(
                  width: 138,
                  height: 138,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: palette.strokeTone(0xFFAACFC1)),
                  ),
                ),
                Container(
                  width: 104,
                  height: 104,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: palette.strokeTone(0xFF82B8A8)),
                  ),
                ),
                SizedBox(
                  width: 88,
                  height: 88,
                  child: FilledButton(
                    key: const ValueKey('record-start'),
                    onPressed:
                        _busy ||
                            !(isDemo
                                ? _demoQuestionAuthorized && !_demoExpired
                                : student.parentConsent)
                        ? null
                        : _recording
                        ? _stop
                        : _readyToPlay
                        ? _reset
                        : _start,
                    style: FilledButton.styleFrom(
                      backgroundColor: _recording
                          ? palette.actionFillTone(0xFFDE6A51)
                          : palette.actionFillTone(0xFF176F63),
                      foregroundColor: palette.onPrimaryAction,
                      disabledBackgroundColor: palette.actionFillTone(
                        0xFF93BDB5,
                      ),
                      shape: const CircleBorder(),
                      padding: EdgeInsets.zero,
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          _recording
                              ? Icons.stop_rounded
                              : _readyToPlay ||
                                    _permissionDenied ||
                                    _error != null
                              ? Icons.refresh_rounded
                              : Icons.mic_none_rounded,
                          size: 30,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          _recordButtonLabel,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 9,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          if (_readyToPlay && !_sent) ...[
            StreamBuilder<Duration>(
              stream: _service?.playback.onPositionChanged,
              builder: (context, snapshot) {
                final total = _seconds * 1000;
                final position = snapshot.data?.inMilliseconds ?? 0;
                final value = _playbackCompleted
                    ? 1.0
                    : total > 0
                    ? (position / total).clamp(0.0, 1.0)
                    : 0.0;
                return Semantics(
                  label: 'Kemajuan putar rekaman',
                  value: '${(value * 100).round()} persen',
                  child: LinearProgressIndicator(value: value),
                );
              },
            ),
            const SizedBox(height: 7),
            TextButton.icon(
              key: const ValueKey('record-play'),
              onPressed: _togglePlayback,
              icon: Icon(
                _playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
              ),
              label: Text(
                _playing
                    ? 'Jeda'
                    : _paused
                    ? 'Lanjutkan'
                    : _playbackCompleted
                    ? 'Putar ulang'
                    : 'Putar rekaman',
              ),
            ),
          ],
          if (_recording)
            TextButton(
              onPressed: _cancel,
              child: const Text('Batalkan rekaman'),
            ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              key: ValueKey(isDemo ? 'demo-record-finish' : 'record-submit'),
              onPressed:
                  !_busy &&
                      !_sent &&
                      (isDemo
                          ? _readyToPlay && _clip != null
                          : student.parentConsent && _readyToPlay)
                  ? (isDemo ? _completeDemo : _send)
                  : null,
              style: FilledButton.styleFrom(
                foregroundColor: palette.dark ? palette.background : null,
                backgroundColor: palette.actionFillTone(0xFF93BDB5),
                minimumSize: const Size.fromHeight(52),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: Text(
                _busy
                    ? 'Mohon tunggu...'
                    : isDemo
                    ? 'Selesaikan Latihan'
                    : _sent
                    ? 'Rekaman terkirim'
                    : 'Kirim rekaman',
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
          ),
          if (_sent)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Text(
                'Rekaman tersimpan untuk dinilai Guru.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12, color: palette.primary),
              ),
            ),
          if (_error != null && _request == null && LearningSession.enabled)
            TextButton(
              onPressed: _busy
                  ? null
                  : () {
                      setState(() => _busy = true);
                      unawaited(_prepare());
                    },
              child: const Text('Coba lagi'),
            ),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Semantics(
                liveRegion: true,
                child: Text(
                  _error!,
                  textAlign: TextAlign.center,
                  style: TextStyle(color: palette.accent),
                ),
              ),
            ),
          if (!isDemo && !student.parentConsent)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Text(
                'Minta Guru mengaktifkan persetujuan wali terlebih dahulu.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12, color: palette.mutedText),
              ),
            ),
          if (!isDemo && !student.aiConsent)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                'Analisis AI tidak tersedia. Guru dapat memberi penilaian manual.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 11, color: palette.mutedText),
              ),
            ),
        ],
      ),
    );
    return LayoutBuilder(
      builder: (context, constraints) {
        final desktop = constraints.maxWidth >= 900;
        final sections = desktop
            ? Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: targetCard),
                  const SizedBox(width: 20),
                  Expanded(child: recorderPanel),
                ],
              )
            : Column(
                children: [
                  targetCard,
                  const SizedBox(height: 16),
                  recorderPanel,
                ],
              );
        return ColoredBox(
          color: palette.fillTone(0xFFFBF8F0),
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1120),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
                children: [
                  if (isDemo) ...[
                    Container(
                      key: const ValueKey('oral-reading-demo-notice'),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: palette.fillTone(0xFFFFF4D6),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: palette.strokeTone(0xFFE8C977),
                        ),
                      ),
                      child: const Text(
                        'Mode Demo \u2014 Rekaman hanya digunakan sementara di perangkat ini dan tidak dikirim ke server.',
                        style: TextStyle(fontSize: 12, height: 1.45),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Minta orang tua/wali mendampingi dan memberi izin sebelum mikrofon digunakan. Izin perangkat diberikan secara terpisah.',
                      style: TextStyle(fontSize: 12, color: palette.mutedText),
                    ),
                    const SizedBox(height: 14),
                  ],
                  sections,
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  bool get _demoQuestionAuthorized {
    final candidate = widget.demoQuestion;
    if (!LearningSession.isDemo || candidate == null) return false;
    final source = TeacherDemoStore.instance.questionById(candidate.id);
    final material = candidate.materialId == null
        ? null
        : TeacherDemoStore.instance.materialById(candidate.materialId!);
    return source != null &&
        source.status == 'disetujui' &&
        source.type == 'Baca lisan' &&
        source.canBeUsedFor(
          'latihan',
          materials: TeacherDemoStore.instance.materials,
        ) &&
        material?.status == 'aktif' &&
        source.materialId == material?.id &&
        source.targetText?.trim().isNotEmpty == true &&
        source.targetText!.trim() == candidate.targetText?.trim();
  }

  Future<void> _example() async {
    final target = (_request?.targetText ?? widget.targetText ?? '')
        .toLowerCase()
        .replaceAll(RegExp(r'[.!?,]'), '')
        .trim();
    final letter = alphabetLetters
        .where((letter) => letter.exampleWord.toLowerCase() == target)
        .firstOrNull;
    if (letter == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Contoh suara untuk materi ini belum tersedia. Minta bantuan Guru.',
          ),
        ),
      );
      return;
    }
    final player = _exampleAudio ??= AlphabetAudioController();
    await player.play(letter, example: true);
    if (player.state == AlphabetAudioState.error && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(player.error ?? 'Contoh suara gagal diputar.')),
      );
    }
  }

  Future<void> _start() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
      _permissionDenied = false;
    });
    try {
      if (LearningSession.enabled &&
          !LearningSession.isDemo &&
          _request == null) {
        throw const ApiError(
          'Buka soal baca lisan dari latihan atau tes diagnostik sebelum merekam.',
          422,
        );
      }
      if (LearningSession.isDemo) {
        if (!_demoQuestionAuthorized) {
          throw const ApiError(
            'Soal baca lisan demo tidak lagi tersedia.',
            403,
          );
        }
        if (!_demoGuardianConfirmed) {
          var checked = false;
          _consentDialogOpen = true;
          bool? accepted;
          try {
            accepted = await showDialog<bool>(
              context: context,
              builder: (dialog) => StatefulBuilder(
                builder: (context, update) => AlertDialog(
                  title: const Text('Persetujuan orang tua atau wali'),
                  content: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text(
                        'Minta orang tua/wali mendampingi dan memberi izin sebelum mikrofon digunakan. Persetujuan ini hanya berlaku selama halaman demo terbuka dan tidak menggantikan izin mikrofon perangkat.',
                      ),
                      CheckboxListTile(
                        value: checked,
                        onChanged: (value) =>
                            update(() => checked = value == true),
                        contentPadding: EdgeInsets.zero,
                        title: const Text(
                          'Saya orang tua/wali dan mengizinkan rekaman demo lokal ini.',
                        ),
                      ),
                    ],
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(dialog, false),
                      child: const Text('Belum, kembali'),
                    ),
                    FilledButton(
                      onPressed: checked
                          ? () => Navigator.pop(dialog, true)
                          : null,
                      child: const Text('Setujui dan lanjutkan'),
                    ),
                  ],
                ),
              ),
            );
          } finally {
            _consentDialogOpen = false;
          }
          if (accepted != true || !mounted) return;
          if (!_demoQuestionAuthorized || _demoExpired) {
            throw const ApiError(
              'Sesi demo berakhir. Mulai kembali untuk merekam.',
              401,
            );
          }
          setState(() => _demoGuardianConfirmed = true);
        }
      }
      if (LearningSession.isDemo &&
          (!_demoQuestionAuthorized || _demoExpired)) {
        throw const ApiError('Soal atau sesi demo sudah tidak tersedia.', 401);
      }
      final permission = await DevicePermissions.microphoneStatus();
      if (permission != 'granted' && permission != 'unsupported') {
        if (!mounted) return;
        _consentDialogOpen = true;
        String? choice;
        try {
          choice = await showDialog<String>(
            context: context,
            builder: (dialog) => AlertDialog(
              title: const Text('Izin mikrofon'),
              content: Text(
                permission == 'blocked'
                    ? 'Akses mikrofon belum diizinkan. Buka pengaturan aplikasi untuk merekam latihan membaca.'
                    : 'Izinkan akses mikrofon agar kamu dapat merekam latihan membaca.',
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialog, 'later'),
                  child: const Text('Nanti saja'),
                ),
                if (permission == 'blocked')
                  FilledButton(
                    onPressed: () => Navigator.pop(dialog, 'settings'),
                    child: const Text('Buka pengaturan'),
                  )
                else
                  FilledButton(
                    onPressed: () => Navigator.pop(dialog, 'retry'),
                    child: const Text('Coba lagi'),
                  ),
              ],
            ),
          );
        } finally {
          _consentDialogOpen = false;
        }
        if (choice == 'settings') {
          if (mounted) {
            setState(() {
              _permissionDenied = true;
              _error = 'Akses mikrofon diblokir. Izinkan mikrofon melalui pengaturan aplikasi, lalu coba lagi.';
            });
          }
          await DevicePermissions.openSettings();
          return;
        }
        if (choice != 'retry' || !mounted) {
          if (mounted && choice == 'later') {
            setState(() {
              _permissionDenied = true;
              _error = 'Izin mikrofon belum diberikan. Kamu dapat mencoba lagi atau mengubahnya di pengaturan aplikasi.';
            });
          }
          return;
        }
        await DevicePermissions.markMicrophoneRequested();
      }
      _permissionRequestInFlight = true;
      try {
        await _audio.start().timeout(const Duration(seconds: 25));
      } finally {
        _permissionRequestInFlight = false;
      }
      if (!mounted ||
          _route?.isCurrent == false ||
          _demoExpired ||
          (widget.demoQuestion != null && !LearningSession.isDemo) ||
          WidgetsBinding.instance.lifecycleState != AppLifecycleState.resumed) {
        await _audio.cancel();
        return;
      }
      setState(() {
        _recording = true;
        _readyToPlay = false;
        _seconds = 0;
        _sent = false;
        _clip = null;
      });
      _timer = Timer.periodic(const Duration(milliseconds: 200), (timer) {
        if (!mounted) return timer.cancel();
        setState(() => _seconds = _audio.durationMs ~/ 1000);
        if (_audio.durationMs >= 60000) unawaited(_stop());
      });
    } catch (error) {
      unawaited(_service?.cancel().catchError((Object _) {}) ?? Future.value());
      if (mounted) {
        _permissionDenied =
            '$error'.contains('ditolak') || '$error'.contains('NotAllowed');
        setState(
          () => _error = error is ApiError
              ? error.message
              : recordingErrorMessage(error),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _stop() async {
    if (_busy) return;
    _timer?.cancel();
    setState(() => _busy = true);
    try {
      final bytes = await _audio.stop();
      if (mounted) {
        setState(() {
          _clip = bytes;
          _readyToPlay = true;
          _error = null;
        });
      }
    } catch (error) {
      if (mounted) {
        setState(() => _error = recordingErrorMessage(error));
      }
    } finally {
      if (mounted) {
        setState(() {
          _recording = false;
          _busy = false;
        });
      }
    }
  }

  Future<void> _togglePlayback() async {
    if (_busy || _clip == null) return;
    if (_playing) {
      await _audio.pausePlayback();
      if (mounted) {
        setState(() {
          _playing = false;
          _paused = true;
        });
      }
      return;
    }
    if (_paused) {
      await _audio.resumePlayback();
      if (mounted) {
        setState(() {
          _playing = true;
          _paused = false;
        });
      }
      return;
    }
    setState(() => _busy = true);
    try {
      await _audio.play(_clip!);
      if (mounted) {
        setState(() {
          _playing = true;
          _paused = false;
          _playbackCompleted = false;
        });
      }
    } catch (error) {
      if (mounted) {
        setState(() => _error = 'Pratinjau gagal diputar. Coba lagi.');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _completeDemo() async {
    if (!_demoQuestionAuthorized ||
        !_demoGuardianConfirmed ||
        !_readyToPlay ||
        _clip == null ||
        _busy ||
        _demoExpired) {
      return;
    }
    setState(() => _busy = true);
    try {
      _clip = null;
      await _service?.cancel();
      if (!mounted || _demoExpired) return;
      setState(() {
        _readyToPlay = false;
        _playing = false;
        _paused = false;
        _demoCompleted = true;
        _busy = false;
      });
    } catch (_) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = 'Rekaman sementara tidak dapat dihapus. Tutup halaman ini dan coba kembali.';
        });
      }
    }
  }

  Future<void> _reset() async {
    if (_busy || _sent) return;
    _timer?.cancel();
    setState(() => _busy = true);
    try {
      // Finish cancelling the previous capture before opening the microphone again.
      await _audio.cancel();
      if (!mounted) return;
      setState(() {
        _clip = null;
        _seconds = 0;
        _readyToPlay = false;
        _recording = false;
        _playing = false;
        _busy = false;
        _error = null;
      });
      await _start();
    } catch (error) {
      if (mounted) setState(() => _error = recordingErrorMessage(error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _send() async {
    if (_clip == null || _busy || _sent) return;
    if (!LearningSession.enabled || _request == null) {
      setState(
        () => _error =
            'Unggahan memerlukan sesi API dan soal baca lisan yang aktif.',
      );
      return;
    }
    final saved = await apiAction(context, () async {
      try {
        await LearningSession.api.uploadRecording(_clip!, _request!.fields);
      } on ApiError catch (error) {
        // A lost upload response may still have committed; verify the snapshot before retrying.
        final kind = _request!.diagnostic ? 'diagnostik' : 'latihan';
        if (error.status != 0 && error.status != 409) rethrow;
        final snapshot = (await LearningSession.api.request(
          'siswa/$kind/hasil/${_request!.attemptId}/soal',
        ))['data'];
        final rows = snapshot['soal'] as List;
        if (!rows.any(
          (r) => r['soal_id'] == _request!.questionId && r['terkirim'] == true,
        )) {
          rethrow;
        }
      }
      await LearningSession.refresh();
    });
    if (saved && mounted) {
      _clip = null;
      await _service?.cancel();
      if (mounted) Navigator.pop(context, true);
    }
  }
}

class StudentEvaluationPage extends StatefulWidget {
  const StudentEvaluationPage({super.key});

  @override
  State<StudentEvaluationPage> createState() => _StudentEvaluationPageState();
}

class _StudentEvaluationPageState extends State<StudentEvaluationPage> {
  int? _selectedId;

  @override
  Widget build(BuildContext context) {
    final store = TeacherDemoStore.instance;
    final studentState = StudentDemoStore.instance;
    final student = studentState.student;
    final pendingCount = LearningSession.enabled
        ? store.recordings
              .where(
                (r) =>
                    r.studentId == studentState.currentStudentId &&
                    r.status == 'terkirim',
              )
              .length
        : 0;
    final pending = pendingCount > 0;
    final evaluations = store.recordings
        .where(
          (item) =>
              item.studentId == StudentDemoStore.instance.currentStudentId &&
              item.status == 'dievaluasi',
        )
        .toList();
    final selected = evaluations.where((item) => item.id == _selectedId);
    final selectedEvaluation = selected.isNotEmpty
        ? selected.first
        : (evaluations.isEmpty ? null : evaluations.first);
    if (_selectedId == null && selectedEvaluation != null) {
      _selectedId = selectedEvaluation.id;
    }
    final waiting =
        pending ||
        (!LearningSession.enabled && studentState.submittedPracticeRecording);
    return LayoutBuilder(
      builder: (context, constraints) => ListView(
        padding: const EdgeInsets.fromLTRB(0, 0, 0, AppTokens.space24),
        children: [
          _EvaluationHero(),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppTokens.space20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: AppTokens.space20),
                _EvaluationSummary(
                  completed: evaluations.length,
                  waiting: pendingCount,
                ),
                const SizedBox(height: AppTokens.space20),
                if (evaluations.isEmpty && !waiting)
                  const StudentEmptyState(
                    message: 'Belum ada penilaian. Setelah Guru menilai bacaanmu, hasilnya akan muncul di sini.',
                  ),
                if (evaluations.isNotEmpty)
                  constraints.maxWidth >= 760
                      ? Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            SizedBox(
                              width: 290,
                              child: _EvaluationList(
                                evaluations: evaluations,
                                selectedId: selectedEvaluation?.id,
                                onSelected: (id) =>
                                    setState(() => _selectedId = id),
                              ),
                            ),
                            const SizedBox(width: AppTokens.space20),
                            Expanded(
                              child: _EvaluationDetailPanel(
                                evaluation: selectedEvaluation!,
                                student: student,
                              ),
                            ),
                          ],
                        )
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _EvaluationList(
                              evaluations: evaluations,
                              selectedId: selectedEvaluation?.id,
                              onSelected: (id) =>
                                  setState(() => _selectedId = id),
                            ),
                            const SizedBox(height: AppTokens.space16),
                            if (selectedEvaluation != null)
                              _EvaluationDetailPanel(
                                evaluation: selectedEvaluation,
                                student: student,
                              ),
                          ],
                        ),
                if (waiting)
                  Padding(
                    padding: const EdgeInsets.only(top: AppTokens.space12),
                    child: Container(
                      padding: const EdgeInsets.all(AppTokens.space14),
                      decoration: BoxDecoration(
                        color: ThemePalette.of(context)
                            .fill(ThemePalette.of(context).sunshine),
                        borderRadius: const BorderRadius.only(
                          topRight: Radius.circular(22),
                          bottomRight: Radius.circular(8),
                        ),
                        border: Border.all(
                          color: ThemePalette.of(context)
                              .strokeTone(0xFFEBD78D),
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.hourglass_top_rounded,
                            size: 19,
                            color: ThemePalette.of(context).warning,
                          ),
                          const SizedBox(width: AppTokens.space10),
                          Expanded(
                            child: Text(
                              pending
                                  ? 'Rekaman tersimpan. Menunggu penilaian Guru.'
                                  : 'Simulasi bacaan terkirim. Menunggu penilaian Guru. Tidak ada audio tersimpan.',
                              style: TextStyle(
                                fontSize: 12,
                                height: 1.4,
                                color: ThemePalette.of(context).warning,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                if (studentState.lastPracticeScore case final score?)
                  Padding(
                    padding: const EdgeInsets.only(bottom: AppTokens.space12),
                    child: Container(
                      padding: const EdgeInsets.all(AppTokens.space14),
                      decoration: BoxDecoration(
                        color: ThemePalette.of(context)
                            .fill(ThemePalette.of(context).surface),
                        borderRadius: BorderRadius.circular(
                          AppTokens.radiusXLarge,
                        ),
                        border: Border.all(
                          color: ThemePalette.of(context).outline,
                        ),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 36,
                            height: 36,
                            decoration: BoxDecoration(
                              color: ThemePalette.of(context)
                                  .fill(ThemePalette.of(context).mint),
                              borderRadius: BorderRadius.circular(
                                AppTokens.radiusSmall,
                              ),
                            ),
                            child: Icon(
                              Icons.auto_stories_outlined,
                              size: 19,
                              color: ThemePalette.of(context).primary,
                            ),
                          ),
                          const SizedBox(width: AppTokens.space12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Latihan terakhirmu',
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w700,
                                    color: ThemePalette.of(context).text,
                                  ),
                                ),
                                Text(
                                  'Skor latihan ${aspectLabel(studentState.lastPracticeAspect ?? 'kata').toLowerCase()}',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    color: ThemePalette.of(context).mutedText,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Text(
                            '$score',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              color: ThemePalette.of(context).text,
                            ),
                          ),
                          Icon(
                            Icons.chevron_right_rounded,
                            size: 20,
                            color: ThemePalette.of(context).mutedText,
                          ),
                        ],
                      ),
                    ),
                  ),
                Container(
                  padding: const EdgeInsets.all(AppTokens.space12),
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
                        Icons.auto_awesome_outlined,
                        size: 18,
                        color: ThemePalette.of(context).warning,
                      ),
                      SizedBox(width: AppTokens.space10),
                      Expanded(
                        child: Text(
                          'Nilai ini berasal dari Guru dan latihan objektif, bukan keputusan AI.',
                          style: TextStyle(
                            fontSize: 12,
                            height: 1.4,
                            color: ThemePalette.of(context).warning,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Center(
                  child: TextButton(
                    key: const ValueKey('evaluation-open-progress'),
                    onPressed: () => Navigator.pushReplacementNamed(
                      context,
                      '/siswa/perkembangan',
                    ),
                    child: Text(
                      'Lihat kemajuanku',
                      style: TextStyle(
                        fontSize: 12,
                        color: ThemePalette.of(context).secondary,
                        fontWeight: FontWeight.w700,
                        decoration: TextDecoration.underline,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _EvaluationHero extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Container(
    constraints: const BoxConstraints(minHeight: 228),
    padding: const EdgeInsets.fromLTRB(22, 28, 20, 28),
    decoration: BoxDecoration(
      color: ThemePalette.of(context).dark
          ? ThemePalette.of(context).featuredSurface
          : ThemePalette.of(context).fill(ThemePalette.of(context).primary),
      borderRadius: BorderRadius.only(bottomLeft: Radius.circular(36)),
    ),
    child: Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              ReferenceEyebrow(
                'Jurnal umpan balik',
                color: ThemePalette.of(context).accent,
                fontSize: 10,
              ),
              SizedBox(height: 7),
              Text(
                'Catatan dari Guruku',
                style: TextStyle(
                  color: ThemePalette.of(context).tone(0xFFFFFFFF),
                  fontSize: 30,
                  height: 1.1,
                ),
              ),
              SizedBox(height: 8),
              Text(
                'Temukan apresiasi dan saran untuk membantu kamu membaca lebih baik.',
                style: TextStyle(
                  color: ThemePalette.of(context).tone(0xFFE3F0EB),
                  fontSize: 12.5,
                  height: 1.45,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        Container(
          width: 92,
          height: 114,
          padding: const EdgeInsets.fromLTRB(12, 20, 10, 12),
          decoration: BoxDecoration(
            color: ThemePalette.of(context)
                .fill(ThemePalette.of(context).sunshine),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: ThemePalette.of(context).accent),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Bagus!',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 12),
              for (var i = 0; i < 3; i++) ...[
                Container(
                  height: 2,
                  color: ThemePalette.of(context).fillTone(0xFFD8BD6A),
                ),
                const SizedBox(height: 7),
              ],
            ],
          ),
        ),
      ],
    ),
  );
}

class _EvaluationSummary extends StatelessWidget {
  const _EvaluationSummary({required this.completed, required this.waiting});
  final int completed;
  final int waiting;

  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      border: Border.symmetric(
        horizontal: BorderSide(color: ThemePalette.of(context).outline),
      ),
    ),
    child: Row(
      children: [
        _summaryCell(
          context,
          completed,
          'penilaian selesai',
          'Siap kamu baca',
          ThemePalette.of(context).primary,
        ),
        Container(
          width: 1,
          height: 62,
          color: ThemePalette.of(context).outline,
        ),
        _summaryCell(
          context,
          waiting,
          'rekaman menunggu',
          waiting > 0 ? 'Belum ada nilai' : 'Semua sudah ditinjau',
          ThemePalette.of(context).accent,
        ),
      ],
    ),
  );

  Widget _summaryCell(
    BuildContext context,
    int count,
    String label,
    String caption,
    Color color,
  ) => Expanded(
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(color: color, shape: BoxShape.circle),
              ),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  '$count $label',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: ThemePalette.of(context).text,
                  ),
                ),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.only(left: 15, top: 4),
            child: Text(
              caption,
              style: TextStyle(
                fontSize: 10,
                color: ThemePalette.of(context).mutedText,
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

class _EvaluationList extends StatelessWidget {
  const _EvaluationList({
    required this.evaluations,
    required this.selectedId,
    required this.onSelected,
  });
  final List<DemoRecording> evaluations;
  final int? selectedId;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const ReferenceEyebrow('Catatan terbaru', fontSize: 9),
      const SizedBox(height: AppTokens.space8),
      for (final evaluation in evaluations)
        Material(
          color: selectedId == evaluation.id
              ? ThemePalette.of(context).fillTone(0xFFEDF7F1)
              : Colors.transparent,
          borderRadius: const BorderRadius.only(
            topRight: Radius.circular(22),
            bottomRight: Radius.circular(8),
          ),
          child: InkWell(
            onTap: () => onSelected(evaluation.id),
            borderRadius: const BorderRadius.only(
              topRight: Radius.circular(22),
              bottomRight: Radius.circular(8),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
              child: Row(
                children: [
                  Container(
                    width: 42,
                    height: 46,
                    decoration: BoxDecoration(
                      color: ThemePalette.of(context)
                          .fill(ThemePalette.of(context).mint),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(
                      Icons.person_outline,
                      color: ThemePalette.of(context).primary,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Dinilai ${TeacherDemoStore.instance.teacherName}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 10,
                            color: ThemePalette.of(context).mutedText,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          evaluation.targetText,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: ThemePalette.of(context).text,
                          ),
                        ),
                        Text(
                          '${aspectLabel(evaluation.aspect)} · Baik',
                          style: TextStyle(
                            fontSize: 10,
                            color: ThemePalette.of(context).primary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    Icons.chevron_right,
                    color: ThemePalette.of(context).text,
                  ),
                ],
              ),
            ),
          ),
        ),
    ],
  );
}

class _EvaluationDetailPanel extends StatelessWidget {
  const _EvaluationDetailPanel({
    required this.evaluation,
    required this.student,
  });
  final DemoRecording evaluation;
  final DemoStudent student;

  @override
  Widget build(BuildContext context) {
    final accuracy = evaluation.accuracyScore;
    final fluency = evaluation.fluencyScore;
    final score = accuracy == null || fluency == null
        ? null
        : ((accuracy + fluency) / 2).round();
    return ReferencePanel(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(AppTokens.space16),
            decoration: BoxDecoration(
              color: ThemePalette.of(context)
                  .fill(ThemePalette.of(context).mint),
              borderRadius: BorderRadius.only(topRight: Radius.circular(27)),
            ),
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 52,
                  decoration: BoxDecoration(
                    color: ThemePalette.of(context)
                        .fill(ThemePalette.of(context).primary),
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Center(
                    child: Text(
                      'G',
                      style: TextStyle(
                        color: ThemePalette.of(context).tone(0xFFFFFFFF),
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const ReferenceEyebrow('Catatan dari', fontSize: 8),
                      Text(
                        TeacherDemoStore.instance.teacherName,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          color: ThemePalette.of(context).text,
                        ),
                      ),
                      Text(
                        'Penilaian selesai',
                        style: TextStyle(
                          fontSize: 10,
                          color: ThemePalette.of(context).mutedText,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(
                  Icons.check_circle_outline,
                  color: ThemePalette.of(context).primary,
                  size: 19,
                ),
                const SizedBox(width: 4),
                Text(
                  'Selesai',
                  style: TextStyle(
                    fontSize: 10,
                    color: ThemePalette.of(context).primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 22, 18, 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const ReferenceEyebrow('Teks bacaan', fontSize: 8),
                const SizedBox(height: 12),
                Text(
                  evaluation.targetText,
                  style: TextStyle(
                    fontSize: 34,
                    height: 1.17,
                    fontWeight: FontWeight.w800,
                    color: ThemePalette.of(context).text,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  'Bacaan ${aspectLabel(evaluation.aspect).toLowerCase()}',
                  style: TextStyle(
                    fontSize: 12,
                    color: ThemePalette.of(context).mutedText,
                  ),
                ),
              ],
            ),
          ),
          Divider(height: 1, color: ThemePalette.of(context).outline),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Nilai resmi',
                          style: TextStyle(
                            fontSize: 10,
                            color: ThemePalette.of(context).mutedText,
                          ),
                        ),
                        const SizedBox(height: 7),
                        Text(
                          score == null ? '—' : '$score',
                          style: TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.w800,
                            color: ThemePalette.of(context).primary,
                          ),
                        ),
                        Text(
                          'dari 100',
                          style: TextStyle(
                            fontSize: 11,
                            color: ThemePalette.of(context).text,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                Container(width: 1, color: ThemePalette.of(context).outline),
                Expanded(
                  flex: 2,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Ketepatan membaca',
                          style: TextStyle(
                            fontSize: 10,
                            color: ThemePalette.of(context).mutedText,
                          ),
                        ),
                        Text(
                          accuracy == null
                              ? 'Belum dinilai'
                              : '$accuracy / 100',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            color: ThemePalette.of(context).text,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Kelancaran membaca',
                          style: TextStyle(
                            fontSize: 10,
                            color: ThemePalette.of(context).mutedText,
                          ),
                        ),
                        Text(
                          fluency == null ? 'Belum dinilai' : '$fluency / 100',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            color: ThemePalette.of(context).text,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          Divider(height: 1, color: ThemePalette.of(context).outline),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  padding: const EdgeInsets.all(15),
                  decoration: BoxDecoration(
                    color: ThemePalette.of(context)
                        .fill(ThemePalette.of(context).sunshine),
                    borderRadius: BorderRadius.only(
                      topLeft: Radius.circular(18),
                      topRight: Radius.circular(24),
                      bottomRight: Radius.circular(8),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        evaluation.comment,
                        style: TextStyle(
                          fontSize: 13,
                          height: 1.5,
                          color: ThemePalette.of(context).text,
                        ),
                      ),
                      const SizedBox(height: 7),
                      Text(
                        '— ${TeacherDemoStore.instance.teacherName}',
                        style: TextStyle(
                          fontSize: 10,
                          color: ThemePalette.of(context).mutedText,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 13),
                const ReferenceEyebrow('Saran berikutnya', fontSize: 8),
                const SizedBox(height: 4),
                Text(
                  evaluation.advice,
                  style: TextStyle(
                    fontSize: 13,
                    height: 1.45,
                    fontWeight: FontWeight.w700,
                    color: ThemePalette.of(context).text,
                  ),
                ),
                if (!LearningSession.enabled &&
                    evaluation.aiAllowed &&
                    evaluation.aiConsent &&
                    student.aiConsent &&
                    student.parentConsent) ...[
                  const SizedBox(height: 12),
                  Text(
                    'Indikasi otomatis (bukan nilai resmi): kemiripan simulasi ${evaluation.simulatedAiSimilarity}%. Nilai dan keputusan akhir tetap dari Guru.',
                    style: TextStyle(
                      fontSize: 11,
                      height: 1.4,
                      color: ThemePalette.of(context).mutedText,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class StudentProfilePage extends StatelessWidget {
  const StudentProfilePage({super.key});

  @override
  Widget build(BuildContext context) {
    final store = StudentDemoStore.instance;
    return ReferenceProfile(
      name: store.studentName,
      caption: 'Siswa · Kelas ${store.className}',
      username: '@${store.student.username}',
      largerText: store.largerText,
      onLargerText: (_) => store.toggleLargerText(),
      onPassword: () => showDialog<void>(
        context: context,
        builder: (dialog) => AlertDialog(
          title: const Text('Ganti kata sandi'),
          content: const Text(
            'Hubungi Gurumu untuk mengganti kata sandi akun siswa.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialog),
              child: const Text('Mengerti'),
            ),
          ],
        ),
      ),
      onLogout: () async {
        if (LearningSession.enabled) {
          try {
            await LearningSession.logout();
          } on ApiError catch (e) {
            if (context.mounted) {
              ScaffoldMessenger.of(context)
                  .showSnackBar(SnackBar(content: Text(e.message)));
            }
            return;
          }
        } else {
          AppSession.end();
        }
        if (context.mounted) {
          Navigator.pushNamedAndRemoveUntil(context, '/welcome', (_) => false);
        }
      },
      details: _details(context),
    );
  }

  Widget _details(BuildContext context) {
    final store = StudentDemoStore.instance;
    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppTokens.space16,
        AppTokens.space24,
        AppTokens.space16,
        AppTokens.space24,
      ),
      children: [
        Center(
          child: CircleAvatar(
            radius: 44,
            backgroundColor: ThemePalette.of(context).fillTone(0xFFFBE7B5),
            child: Text(
              store.student.name.characters.first.toUpperCase(),
              style: TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.w800,
                color: ThemePalette.of(context).text,
              ),
            ),
          ),
        ),
        const SizedBox(height: AppTokens.space12),
        Text(
          store.student.name,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            color: ThemePalette.of(context).text,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          'Kelas ${store.className} · SD Pelita Bangsa',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 12,
            color: ThemePalette.of(context).mutedText,
          ),
        ),
        const SizedBox(height: AppTokens.space20),
        StudentPanel(
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              _ProfileLine(
                icon: Icons.person_outline_rounded,
                tint: ThemePalette.of(context).mint,
                label: 'Nama pengguna',
                value: store.student.username,
              ),
              Divider(height: 1, color: ThemePalette.of(context).outline),
              _ProfileLine(
                icon: Icons.school_outlined,
                tint: ThemePalette.of(context).sky,
                label: 'Guru kelas',
                value: TeacherDemoStore.instance.teacherName,
              ),
              Divider(height: 1, color: ThemePalette.of(context).outline),
              _ProfileLine(
                icon: Icons.lock_outline_rounded,
                tint: ThemePalette.of(context).sunshine,
                label: 'Rekaman suara',
                value: store.student.parentConsent
                    ? 'Diizinkan wali'
                    : 'Belum diizinkan',
              ),
            ],
          ),
        ),
        const SizedBox(height: AppTokens.space12),
        StudentPanel(child: const FeedbackSettings()),
        const SizedBox(height: AppTokens.space12),
        StudentPanel(
          padding: EdgeInsets.zero,
          child: SwitchListTile(
            key: const ValueKey('student-larger-text'),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: AppTokens.space14,
              vertical: 2,
            ),
            value: store.largerText,
            onChanged: (_) => store.toggleLargerText(),
            title: const Text(
              'Huruf lebih besar',
              style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
            ),
            subtitle: Text(
              'Buat tulisan lebih mudah dibaca.',
              style: TextStyle(
                fontSize: 11.5,
                color: ThemePalette.of(context).mutedText,
              ),
            ),
            secondary: Icon(
              Icons.text_fields_rounded,
              size: 20,
              color: ThemePalette.of(context).primary,
            ),
          ),
        ),
        const SizedBox(height: AppTokens.space16),
        OutlinedButton.icon(
          key: const ValueKey('student-logout'),
          onPressed: () async {
            if (LearningSession.enabled) {
              try {
                await LearningSession.logout();
              } on ApiError catch (e) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context)
                      .showSnackBar(SnackBar(content: Text(e.message)));
                }
                return;
              }
              if (!context.mounted) return;
            } else {
              AppSession.end();
            }

            Navigator.pushNamedAndRemoveUntil(
              context,
              '/welcome',
              (_) => false,
            );
          },
          icon: const Icon(Icons.logout_rounded, size: 18),
          label: const Text('Keluar'),
          style: OutlinedButton.styleFrom(
            minimumSize: const Size.fromHeight(AppTokens.studentButtonHeight),
            foregroundColor: ThemePalette.of(context).primary,
            side: BorderSide(color: ThemePalette.of(context).outline),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppTokens.radiusLarge),
            ),
          ),
        ),
      ],
    );
  }
}

class _ProfileLine extends StatelessWidget {
  const _ProfileLine({
    required this.icon,
    required this.tint,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final Color tint;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(AppTokens.space14),
    child: Row(
      children: [
        Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: tint,
            borderRadius: BorderRadius.circular(AppTokens.radiusSmall),
          ),
          child: Icon(icon, size: 18, color: ThemePalette.of(context).text),
        ),
        const SizedBox(width: AppTokens.space12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: 11.5,
                  color: ThemePalette.of(context).mutedText,
                ),
              ),
              const SizedBox(height: 1),
              Text(
                value,
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: ThemePalette.of(context).text,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}
