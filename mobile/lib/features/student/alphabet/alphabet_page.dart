import '../../../core/components/theme_toggle.dart';
import '../../../core/theme/theme_palette.dart';
import '../../../core/components/audio_settings_button.dart';

import 'dart:async';

import 'package:flutter/material.dart';

import '../../../app/learning_route_observer.dart';
import '../../../core/components/baca_tepat_mark.dart';
import '../../../core/components/reference_design.dart';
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
    unawaited(_audio.preload(letters.skip(letters.indexOf(_selected)).take(3)));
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
    final letters = _filter.letters, index = letters.indexOf(_selected);
    return SafeArea(
      bottom: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(18, 18, 18, 26),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                IconButton(
                  onPressed: () {
                    final navigator = Navigator.of(context);
                    if (navigator.canPop()) {
                      navigator.pop();
                    } else {
                      navigator.pushReplacementNamed('/siswa/latihan');
                    }
                  },
                  tooltip: 'Kembali',
                  style: IconButton.styleFrom(
                    backgroundColor: ThemePalette.of(context)
                        .fillTone(0xFFFFFFFF),
                    side: BorderSide(color: ThemePalette.of(context).outline),
                  ),
                  icon: const Icon(Icons.chevron_left),
                ),
                const Expanded(child: Center(child: BacaTepatMark(size: 36))),
                const AudioSettingsButton(),
                const ThemeToggle(),
                const SizedBox(width: 12),
                Semantics(
                  liveRegion: true,
                  label: 'Huruf ${index + 1} dari ${letters.length}',
                  child: Text(
                    '${index + 1}/${letters.length}',
                    key: const ValueKey('alphabet-position'),
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            const ReferenceEyebrow('Belajar bersama'),
            const SizedBox(height: 5),
            const Text(
              'Kenali Huruf',
              style: TextStyle(fontSize: 32, height: 1.2, letterSpacing: -1.3),
            ),
            const SizedBox(height: 8),
            Text(
              'Lihat bentuknya. Dengarkan bunyinya. Ucapkan dengan percaya diri.',
              style: TextStyle(
                fontSize: 16,
                height: 1.5,
                color: ThemePalette.of(context).mutedText,
              ),
            ),
            const SizedBox(height: 28),
            LayoutBuilder(
              builder: (context, constraints) {
                final enlarged =
                    MediaQuery.textScalerOf(context).scale(13) > 18;
                final filters = [
                  for (final filter in AlphabetFilter.values)
                    ReferenceFilter(
                      key: ValueKey('filter-${filter.name}'),
                      label: '${filter.label} ${filter.letters.length}',
                      selected: filter == _filter,
                      onTap: () => _changeFilter(filter),
                    ),
                ];
                return enlarged
                    ? Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          for (final filter in filters)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 7),
                              child: filter,
                            ),
                        ],
                      )
                    : Row(
                        children: [
                          for (var i = 0; i < filters.length; i++) ...[
                            if (i > 0) const SizedBox(width: 7),
                            Expanded(child: filters[i]),
                          ],
                        ],
                      );
              },
            ),
            const SizedBox(height: 16),
            Container(
              decoration: BoxDecoration(
                color: ThemePalette.of(context).fillTone(0xFFEDF6F0),
                border: Border.all(
                  color: ThemePalette.of(context).strokeTone(0xFFCAE2D8),
                ),
                borderRadius: ReferenceDesign.panelRadius,
              ),
              padding: const EdgeInsets.fromLTRB(18, 20, 18, 12),
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: _glyph(
                          _selected.uppercase,
                          'HURUF KAPITAL',
                          true,
                        ),
                      ),
                      Container(
                        width: 1,
                        height: 72,
                        color: ThemePalette.of(context).fillTone(0xFFBDD5CD),
                      ),
                      Expanded(
                        child: _glyph(
                          _selected.lowercase,
                          'HURUF KECIL',
                          false,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  ListenableBuilder(
                    listenable: _audio,
                    builder: (context, _) => Column(
                      children: [
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton(
                            key: const ValueKey('alphabet-replay'),
                            onPressed: () => unawaited(_audio.play(_selected)),
                            style: FilledButton.styleFrom(
                              foregroundColor: ThemePalette.of(context).dark
                                  ? ThemePalette.of(context).background
                                  : null,
                              backgroundColor: ThemePalette.of(context)
                                  .actionFill(ThemePalette.of(context).primary),
                              padding: const EdgeInsets.all(14),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 40,
                                  height: 40,
                                  decoration: BoxDecoration(
                                    color: ThemePalette.of(context).dark
                                        ? ThemePalette.of(context).background
                                              .withValues(alpha: .1)
                                        : ThemePalette.of(context)
                                              .fillTone(0xFF3D8D82),
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(
                                    Icons.volume_up_outlined,
                                    size: 24,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'DIBACA',
                                        style: TextStyle(
                                          fontSize: 10,
                                          letterSpacing: 1,
                                          color: ThemePalette.of(context).dark
                                              ? ThemePalette.of(context)
                                                    .onPrimaryAction
                                              : ThemePalette.of(context)
                                                    .tone(0xFFDCEFE7),
                                        ),
                                      ),
                                      Semantics(
                                        label:
                                            'Dibaca: ${_selected.pronunciation}',
                                        child: Text(
                                          _selected.pronunciation,
                                          style: const TextStyle(
                                            fontSize: 28,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                if (_audio.state != AlphabetAudioState.playing)
                                  Icon(
                                    Icons.graphic_eq,
                                    color: ThemePalette.of(context).accent,
                                    size: 26,
                                  )
                                else
                                  AlphabetAudioWave(
                                    playing:
                                        _audio.state ==
                                        AlphabetAudioState.playing,
                                  ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 22),
                        Row(
                          children: [
                            SizedBox(
                              width: 120,
                              height: 116,
                              child: _selected.id == 'a'
                                  ? Image.asset(
                                      'assets/images/reference/apple.png',
                                      fit: BoxFit.contain,
                                      semanticLabel: 'Apel',
                                    )
                                  : AlphabetIllustration(
                                      letterId: _selected.id,
                                      word: _selected.exampleWord,
                                    ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  ReferenceEyebrow(
                                    'Contoh kata',
                                    fontSize: 8,
                                    color: ThemePalette.of(context).mutedText,
                                  ),
                                  const SizedBox(height: 5),
                                  Text(
                                    _selected.exampleWord,
                                    key: const ValueKey('alphabet-example'),
                                    semanticsLabel:
                                        'Contoh kata: ${_selected.exampleWord}',
                                    style: const TextStyle(
                                      fontSize: 28,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  TextButton(
                                    key: const ValueKey(
                                      'alphabet-example-audio',
                                    ),
                                    onPressed: () => unawaited(
                                      _audio.play(_selected, example: true),
                                    ),
                                    style: TextButton.styleFrom(
                                      padding: EdgeInsets.zero,
                                      minimumSize: const Size(44, 44),
                                    ),
                                    child: const Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          Icons.volume_up_outlined,
                                          size: 20,
                                        ),
                                        SizedBox(width: 6),
                                        Flexible(child: Text('Dengarkan kata')),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            AlphabetAudioWave(
                              playing:
                                  _audio.state == AlphabetAudioState.playing,
                            ),
                            const SizedBox(width: 7),
                            Flexible(
                              child: Text(
                                switch (_audio.state) {
                                  AlphabetAudioState.loading =>
                                    'Menyiapkan suaraâ€¦',
                                  AlphabetAudioState.playing =>
                                    'Sedang diputar',
                                  AlphabetAudioState.error =>
                                    'Audio gagal diputar',
                                  _ => 'Dengarkan, lalu coba ucapkan',
                                },
                                style: TextStyle(
                                  fontSize: 12,
                                  color: ThemePalette.of(context).mutedText,
                                ),
                              ),
                            ),
                          ],
                        ),
                        if (_audio.state == AlphabetAudioState.playing)
                          TextButton(
                            onPressed: () => unawaited(_audio.stop()),
                            child: const Text('Hentikan audio'),
                          ),
                        if (_audio.error != null)
                          Semantics(
                            liveRegion: true,
                            child: Text(
                              _audio.error!,
                              style: TextStyle(
                                color: ThemePalette.of(context).error,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: AlphabetButton(
                    key: const ValueKey('alphabet-previous'),
                    onPressed: index == 0
                        ? null
                        : () => _select(letters[index - 1]),
                    child: const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.chevron_left, size: 20),
                        SizedBox(width: 4),
                        Flexible(child: Text('Sebelumnya')),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: AlphabetButton(
                    key: const ValueKey('alphabet-next'),
                    selected: true,
                    onPressed: index == letters.length - 1
                        ? null
                        : () => _select(letters[index + 1]),
                    child: const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Flexible(child: Text('Berikutnya')),
                        SizedBox(width: 8),
                        Icon(Icons.arrow_forward, size: 20),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (final letter in letters)
                    Padding(
                      padding: const EdgeInsets.only(right: 7),
                      child: Semantics(
                        key: ValueKey('letter-${letter.id}'),
                        selected: _selected == letter,
                        child: SizedBox.square(
                          dimension: 44,
                          child: OutlinedButton(
                            onPressed: () => _select(letter),
                            style: OutlinedButton.styleFrom(
                              padding: EdgeInsets.zero,
                              shape: const CircleBorder(),
                              backgroundColor: _selected == letter
                                  ? ThemePalette.of(context)
                                        .fill(ThemePalette.of(context).accent)
                                  : ThemePalette.of(context)
                                        .fillTone(0xFFFFFFFF),
                              side: BorderSide(
                                color: _selected == letter
                                    ? ThemePalette.of(context).accent
                                    : ThemePalette.of(context).outline,
                              ),
                            ),
                            child: Text(
                              letter.uppercase,
                              semanticsLabel:
                                  'Huruf ${letter.uppercase}, dibaca ${letter.pronunciation}',
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _glyph(String value, String label, bool capital) => Column(
    children: [
      Text(
        value,
        key: ValueKey(
          capital ? 'alphabet-capital-glyph' : 'alphabet-lowercase-glyph',
        ),
        semanticsLabel: '${capital ? 'Huruf kapital' : 'Huruf kecil'} $value',
        style: TextStyle(
          fontFamily: 'Arimo',
          fontSize: MediaQuery.sizeOf(context).width >= 760 ? 150 : 100,
          height: 1.0,
          color: ThemePalette.of(context).primaryDark,
          fontWeight: FontWeight.w700,
        ),
      ),
      const SizedBox(height: 4),
      Text(
        label,
        style: const TextStyle(
          fontSize: 8,
          letterSpacing: .9,
          fontWeight: FontWeight.w800,
        ),
      ),
    ],
  );
}
