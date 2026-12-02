import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../app/learning_route_observer.dart';
import '../../../core/theme/app_tokens.dart';
import '../student_widgets.dart';
import 'alphabet_audio_controller.dart';
import 'alphabet_data.dart';
import 'alphabet_illustration.dart';
import 'alphabet_widgets.dart';

class AlphabetPage extends StatefulWidget {
  const AlphabetPage({super.key, this.audioController});
  final AlphabetAudioController? audioController;
  @override
  State<AlphabetPage> createState() => _AlphabetPageState();
}

class _AlphabetPageState extends State<AlphabetPage>
    with WidgetsBindingObserver, RouteAware {
  late final AlphabetAudioController _audio =
      widget.audioController ?? AlphabetAudioController();
  AlphabetFilter _filter = AlphabetFilter.all;
  AlphabetLetter _selected = alphabetLetters.first;
  ModalRoute<void>? _route;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _preloadNearby();
  }

  void _preloadNearby() {
    final letters = _filter.letters;
    final start = letters.indexOf(_selected);
    unawaited(_audio.preload(letters.skip(start).take(3)));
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

  @override
  void didPushNext() => unawaited(_audio.stop());
  @override
  void didPop() => unawaited(_audio.stop());
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) unawaited(_audio.stop());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    learningRouteObserver.unsubscribe(this);
    if (widget.audioController == null) {
      _audio.dispose();
    } else {
      unawaited(_audio.stop());
    }
    super.dispose();
  }

  void _select(AlphabetLetter letter) {
    setState(() => _selected = letter);
    unawaited(_audio.play(letter));
    _preloadNearby();
  }

  void _changeFilter(AlphabetFilter filter) {
    unawaited(_audio.stop());
    setState(() {
      _filter = filter;
      if (!filter.letters.contains(_selected)) _selected = filter.letters.first;
    });
    _preloadNearby();
  }

  @override
  Widget build(BuildContext context) {
    final letters = _filter.letters;
    final index = letters.indexOf(_selected);
    final reduced = MediaQuery.disableAnimationsOf(context);
    return DefaultTextStyle.merge(
      style: const TextStyle(
        fontFamily: 'NunitoSans',
        color: AppTokens.text,
        height: 1.4,
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1120),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const AlphabetEntrance(
                  child: StudentPageHeading(
                    title: 'Kenali Huruf',
                    subtitleColor: AppTokens.text,
                    subtitle: 'Huruf kecil, cerita besar. Pilih, dengarkan, lalu ucapkan!',
                  ),
                ),
                AlphabetEntrance(
                  order: 1,
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final filter in AlphabetFilter.values)
                        AlphabetButton(
                          key: ValueKey('filter-${filter.name}'),
                          compact: true,
                          selected: _filter == filter,
                          onPressed: () => _changeFilter(filter),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (_filter == filter) ...[
                                const Icon(Icons.check_rounded, size: 18),
                                const SizedBox(width: 6),
                              ],
                              Flexible(
                                child: Text(
                                  '${filter.label} (${filter.letters.length})',
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                AlphabetEntrance(
                  order: 2,
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final wide = constraints.maxWidth >= 760;
                      final scale =
                          MediaQuery.textScalerOf(context).scale(16) / 16;
                      return AnimatedContainer(
                        duration: reduced
                            ? Duration.zero
                            : const Duration(milliseconds: 250),
                        padding: EdgeInsets.all(wide ? 28 : 16),
                        decoration: BoxDecoration(
                          color: AlphabetColors.forLetter(_selected.id),
                          borderRadius: BorderRadius.circular(28),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            AnimatedSwitcher(
                              duration: reduced
                                  ? Duration.zero
                                  : const Duration(milliseconds: 230),
                              switchInCurve: Curves.easeOutBack,
                              transitionBuilder: (child, animation) =>
                                  FadeTransition(
                                    opacity: animation,
                                    child: ScaleTransition(
                                      scale: Tween<double>(
                                        begin: .94,
                                        end: 1,
                                      ).animate(animation),
                                      child: child,
                                    ),
                                  ),
                              child: _letterScene(
                                wide && scale <= 1.5,
                                constraints.maxWidth,
                                scale,
                              ),
                            ),
                            const SizedBox(height: 20),
                            _audioControls(),
                          ],
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 16),
                Semantics(
                  liveRegion: true,
                  child: Text(
                    'Huruf ${index + 1} dari ${letters.length} · ${_filter.label}',
                    key: const ValueKey('alphabet-position'),
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 12,
                  runSpacing: 8,
                  children: [
                    AlphabetButton(
                      key: const ValueKey('alphabet-previous'),
                      onPressed: index == 0
                          ? null
                          : () => _select(letters[index - 1]),
                      child: const Text('Sebelumnya'),
                    ),
                    AlphabetButton(
                      key: const ValueKey('alphabet-next'),
                      onPressed: index == letters.length - 1
                          ? null
                          : () => _select(letters[index + 1]),
                      child: const Text('Selanjutnya'),
                    ),
                  ],
                ),
                const SizedBox(height: 28),
                const Text(
                  'Temukan hurufmu',
                  style: TextStyle(fontSize: 23, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Setiap huruf punya nama. Ketuk untuk mendengarnya.',
                  style: TextStyle(fontSize: 16),
                ),
                const SizedBox(height: 16),
                _alphabetShelves(letters),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _letterScene(bool wide, double width, double scale) {
    final glyphSize = wide
        ? (width * .15).clamp(120.0, 180.0)
        : (width * .28).clamp(80.0, 120.0);
    final pair = LayoutBuilder(
      builder: (context, constraints) {
        final glyphs = [
          _glyph(_selected.uppercase, 'Huruf kapital', glyphSize),
          _glyph(_selected.lowercase, 'Huruf kecil', glyphSize),
        ];
        if (constraints.maxWidth < 240 || scale > 1.8) {
          return Wrap(
            alignment: WrapAlignment.center,
            spacing: 20,
            runSpacing: 16,
            children: glyphs,
          );
        }
        return Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [for (final glyph in glyphs) Expanded(child: glyph)],
        );
      },
    );
    final illustration = SizedBox(
      width: wide ? 170 : 100,
      height: wide ? 170 : 100,
      child: AlphabetIllustration(
        letterId: _selected.id,
        word: _selected.exampleWord,
      ),
    );
    final exampleLabel = Text(
      'Contoh kata: ${_selected.exampleWord}',
      key: const ValueKey('alphabet-example'),
      textAlign: TextAlign.center,
      style: TextStyle(fontSize: wide ? 23 : 20, fontWeight: FontWeight.w800),
    );
    final example = wide
        ? Column(
            mainAxisSize: MainAxisSize.min,
            children: [illustration, exampleLabel],
          )
        : Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              illustration,
              const SizedBox(width: 8),
              Expanded(child: exampleLabel),
            ],
          );
    final pronunciation = Text(
      'Dibaca: ${_selected.pronunciation}',
      textAlign: TextAlign.center,
      style: const TextStyle(
        fontSize: 24,
        fontWeight: FontWeight.w800,
        color: AppTokens.primaryDark,
      ),
    );
    return SizedBox(
      key: ValueKey(_selected.id),
      width: double.infinity,
      child: wide
          ? Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  flex: 6,
                  child: Column(
                    children: [pair, const SizedBox(height: 16), pronunciation],
                  ),
                ),
                const SizedBox(width: 24),
                Expanded(flex: 4, child: example),
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                pair,
                const SizedBox(height: 14),
                pronunciation,
                const SizedBox(height: 8),
                example,
              ],
            ),
    );
  }

  Widget _glyph(String glyph, String label, double size) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      Semantics(
        label: '$label $glyph',
        excludeSemantics: true,
        child: Text(
          glyph,
          key: ValueKey(
            label == 'Huruf kapital'
                ? 'alphabet-capital-glyph'
                : 'alphabet-lowercase-glyph',
          ),
          style: TextStyle(
            fontFamily: 'Andika',
            fontSize: size,
            height: 1.08,
            fontWeight: FontWeight.w700,
            color: AppTokens.primaryDark,
          ),
        ),
      ),
      const SizedBox(height: 4),
      Text(
        label,
        textAlign: TextAlign.center,
        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
      ),
    ],
  );

  Widget _audioControls() => ListenableBuilder(
    listenable: _audio,
    builder: (context, _) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 500),
            child: SizedBox(
              width: double.infinity,
              child: AlphabetButton(
                key: const ValueKey('alphabet-replay'),
                selected: true,
                onPressed: () => unawaited(_audio.play(_selected)),
                child: const Padding(
                  padding: EdgeInsets.symmetric(vertical: 5),
                  child: Wrap(
                    alignment: WrapAlignment.center,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 12,
                    children: [
                      Icon(Icons.volume_up_rounded, size: 32),
                      Text('Ulangi audio', style: TextStyle(fontSize: 21)),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        TextButton.icon(
          key: const ValueKey('alphabet-example-audio'),
          onPressed: () => unawaited(_audio.play(_selected, example: true)),
          style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
          icon: const Icon(Icons.volume_up_outlined),
          label: Text('Dengarkan kata ${_selected.exampleWord}'),
        ),
        Semantics(
          liveRegion: true,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              AlphabetAudioWave(
                playing: _audio.state == AlphabetAudioState.playing,
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(switch (_audio.state) {
                  AlphabetAudioState.idle => 'Dengarkan, lalu coba ucapkan',
                  AlphabetAudioState.loading => 'Menyiapkan suara…',
                  AlphabetAudioState.playing => 'Sedang diputar',
                  AlphabetAudioState.error => 'Audio gagal diputar',
                }),
              ),
            ],
          ),
        ),
        if (_audio.state == AlphabetAudioState.playing)
          TextButton(
            onPressed: () => unawaited(_audio.stop()),
            style: TextButton.styleFrom(
              minimumSize: const Size(48, 48),
              foregroundColor: AppTokens.primaryDark,
            ),
            child: const Text('Hentikan audio'),
          ),
        if (_audio.error != null) ...[
          const SizedBox(height: 8),
          Semantics(
            liveRegion: true,
            child: Text(
              _audio.error!,
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppTokens.error),
            ),
          ),
        ],
        const SizedBox(height: 8),
        Text(
          switch (_audio.source) {
            AlphabetAudioSource.local => 'Rekaman pengajar · bahasa Indonesia',
            AlphabetAudioSource.bundled =>
              'Suara sintetis bawaan · bahasa Indonesia',
            AlphabetAudioSource.temporaryTts =>
              'Suara perangkat · bahasa Indonesia',
            AlphabetAudioSource.none =>
              'Audio huruf dan contoh kata tersedia di aplikasi',
          },
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 13, color: AppTokens.text),
        ),
      ],
    ),
  );

  Widget _alphabetShelves(List<AlphabetLetter> letters) {
    final groups = <List<AlphabetLetter>>[];
    for (var start = 0; start < letters.length;) {
      final end = letters.length - start <= 8 ? letters.length : start + 6;
      groups.add(letters.sublist(start, end));
      start = end;
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (groupIndex, group) in groups.indexed)
          Padding(
            padding: const EdgeInsets.only(bottom: 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Text(
                      '${group.first.uppercase} – ${group.last.uppercase}',
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: AppTokens.primaryDark,
                      ),
                    ),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Divider(color: AlphabetColors.border),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                LayoutBuilder(
                  builder: (context, constraints) {
                    final scale =
                        MediaQuery.textScalerOf(context).scale(16) / 16;
                    final columns = math.min(
                      group.length,
                      math.max(
                        1,
                        (constraints.maxWidth / (108 * scale)).floor(),
                      ),
                    );
                    final width = math.min(
                      144 * scale,
                      (constraints.maxWidth - (columns - 1) * 10) / columns,
                    );
                    return Wrap(
                      alignment: WrapAlignment.center,
                      spacing: 10,
                      runSpacing: 12,
                      children: [
                        for (final (tileIndex, letter) in group.indexed)
                          SizedBox(
                            width: width,
                            child: AlphabetEntrance(
                              key: ValueKey('entrance-${letter.id}'),
                              order: tileIndex,
                              child: _tile(letter, groupIndex),
                            ),
                          ),
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _tile(AlphabetLetter letter, int groupIndex) => AlphabetButton(
    key: ValueKey('letter-${letter.id}'),
    tile: true,
    selected: _selected == letter,
    color: AlphabetColors.forLetter(letter.id),
    label:
        'Huruf ${letter.uppercase}, dibaca ${letter.pronunciation}. Dengarkan',
    onPressed: () => _select(letter),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 3,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              letter.uppercase,
              style: const TextStyle(
                fontSize: 42,
                fontFamily: 'Andika',
                height: 1.15,
                fontWeight: FontWeight.w700,
              ),
            ),
            Text(
              letter.lowercase,
              style: const TextStyle(
                fontSize: 34,
                fontFamily: 'Andika',
                height: 1.15,
                fontWeight: FontWeight.w400,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.volume_up_outlined, size: 19),
            const SizedBox(width: 6),
            SizedBox(
              width: 16,
              height: 16,
              child: _selected == letter
                  ? const Icon(Icons.check_rounded, size: 16)
                  : null,
            ),
          ],
        ),
      ],
    ),
  );
}
