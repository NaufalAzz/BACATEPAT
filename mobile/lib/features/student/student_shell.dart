import '../../core/components/theme_toggle.dart';
import '../../core/theme/theme_palette.dart';

import 'package:flutter/material.dart';

import '../../app/navigation_plan.dart';
import '../../core/components/reference_design.dart';
import '../../core/components/audio_settings_button.dart';
import '../../core/components/reference_navigation.dart';
import 'student_demo_store.dart';
import 'student_feature_page.dart';

class StudentShell extends StatelessWidget {
  const StudentShell({required this.screen, this.arguments, super.key});
  final PlannedScreen screen;
  final Object? arguments;
  static const _ids = ['S2', 'S13', 'S4', 'S9', 'S10'];
  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: StudentDemoStore.instance,
    builder: (context, _) {
      final id = screen.id;
      final primary = screen.placement == NavigationPlacement.primary;
      final selected = id == 'S10'
          ? 4
          : ['S8', 'S9'].contains(id)
          ? 3
          : id == 'S13'
          ? 1
          : ['S4', 'S5', 'S6', 'S7', 'S11', 'S12', 'S14'].contains(id)
          ? 2
          : 0;
      final original = MediaQuery.textScalerOf(context);
      return MediaQuery(
        data: MediaQuery.of(context).copyWith(
          textScaler: StudentDemoStore.instance.largerText
              ? _PreferenceScaler(original, 1.12)
              : original,
        ),
        child: Scaffold(
          backgroundColor: Colors.transparent,
          appBar: ['S6', 'S11'].contains(id)
              ? null
              : AppBar(
                  toolbarHeight: 88,
                  titleSpacing: 22,
                  backgroundColor: ThemePalette.of(context).dark &&
                          ['S3', 'S7', 'S12'].contains(id)
                      ? Colors.transparent
                      : ThemePalette.of(context)
                          .fill(ThemePalette.of(context).background),
                  surfaceTintColor: Colors.transparent,
                  scrolledUnderElevation: 0,
                  automaticallyImplyLeading: !primary,
                  title: primary
                      ? ReferenceBrand(
                          size: 44,
                          section: MediaQuery.sizeOf(context).width < 430
                              ? null
                              : switch (id) {
                                  'S4' =>
                                    MediaQuery.sizeOf(context).width < 430
                                        ? null
                                        : 'Latihanku',
                                  'S9' => 'Kemajuanku',
                                  'S10' => 'Profil',
                                  _ => null,
                                },
                        )
                      : Text(switch (id) {
                          'S3' => 'Tes membaca',
                          'S5' => 'Materi',
                          'S6' => 'Latihan membaca',
                          'S7' => 'Baca dengan suara',
                          'S12' => 'Baca dengan Suara',
                          _ => screen.title,
                        }, style: const TextStyle(fontSize: 13)),
                  centerTitle: !primary,
                  actions: [
                    if (['S3', 'S4', 'S5', 'S7', 'S12', 'S13'].contains(id))
                      const AudioSettingsButton(),
                    const ThemeToggle(),
                    Padding(
                      padding: const EdgeInsets.only(right: 22),
                      child: CircleAvatar(
                        radius: 25,
                        backgroundColor: ThemePalette.of(context)
                            .fillTone(0xFFFFF0B9),
                        child: Text(
                          StudentDemoStore.instance.studentName.isEmpty
                              ? 'A'
                              : StudentDemoStore
                                    .instance
                                    .studentName
                                    .characters
                                    .first,
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 20,
                            color: ThemePalette.of(context).text,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
          body: StudentFeatureBody(screen: screen, arguments: arguments),
          bottomNavigationBar: ['S6', 'S11'].contains(id)
              ? null
              : ReferenceNavigation(
                  key: const ValueKey('student-navigation'),
                  labels: const ['Beranda', 'Materi', 'Latihan', 'Kemajuan', 'Profil'],
                  itemKeys: [
                    for (final id in _ids) ValueKey('student-tab-$id'),
                  ],
                  icons: const [
                    Icons.home_outlined,
                    Icons.menu_book_outlined,
                    Icons.auto_stories_outlined,
                    Icons.trending_up,
                    Icons.person_outline,
                  ],
                  selected: selected,
                  onTap: (index) => Navigator.pushReplacementNamed(
                    context,
                    NavigationPlan.student
                        .firstWhere((page) => page.id == _ids[index])
                        .path,
                  ),
                ),
        ),
      );
    },
  );
}

class _PreferenceScaler extends TextScaler {
  const _PreferenceScaler(this.original, this.factor);
  final TextScaler original;
  final double factor;
  @override
  double scale(double fontSize) => original.scale(fontSize) * factor;
  @override
  double get textScaleFactor => original.scale(16) / 16 * factor;
}
