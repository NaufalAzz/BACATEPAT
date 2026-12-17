import '../../core/components/theme_toggle.dart';
import '../../core/theme/theme_palette.dart';

import 'package:flutter/material.dart';

import '../../app/navigation_plan.dart';
import '../../core/components/reference_design.dart';
import '../../core/components/reference_navigation.dart';
import 'teacher_demo_store.dart';
import 'teacher_feature_page.dart';

class TeacherShell extends StatelessWidget {
  const TeacherShell({required this.screen, this.arguments, super.key});
  final PlannedScreen screen;
  final Object? arguments;
  static const _ids = ['G2', 'G3', 'G5', 'G6'];
  static const _labels = ['Ringkasan', 'Siswa', 'Kelas', 'Materi', 'Lainnya'];
  static const _icons = [
    Icons.home_outlined,
    Icons.people_outline,
    Icons.bookmark_border,
    Icons.menu_book_outlined,
    Icons.grid_view_outlined,
  ];
  String? get _section => switch (screen.id) {
    'G2' => null,
    'G3' => 'Siswa',
    'G5' => 'Kelas',
    'G6' => 'Materi',
    'G17' => 'Profil',
    _ => null,
  };
  void _back(BuildContext context) {
    final navigator = Navigator.of(context);
    if (navigator.canPop()) {
      navigator.pop();
    } else {
      final parent = NavigationPlan.teacher
          .where((page) => page.id == screen.parentId)
          .firstOrNull;
      navigator.pushReplacementNamed(parent?.path ?? '/guru');
    }
  }

  PreferredSizeWidget _header(BuildContext context, [String? section]) =>
      AppBar(
        toolbarHeight: 88,
        backgroundColor: ThemePalette.of(context)
            .fill(ReferenceDesign.teacherBar),
        surfaceTintColor: Colors.transparent,
        scrolledUnderElevation: 0,
        automaticallyImplyLeading: false,
        titleSpacing: 22,
        title: ReferenceBrand(
          teacher: true,
          size: 44,
          section: MediaQuery.sizeOf(context).width < 430 ? null : section,
        ),
        actions: [
          if (screen.id == 'G14')
            IconButton(
              tooltip: 'Ubah data siswa',
              onPressed: () => Navigator.pushNamed(
                context,
                '/guru/siswa/form',
                arguments: arguments is int ? arguments : 1,
              ),
              icon: const Icon(Icons.edit_outlined, size: 20),
            ),
          const ThemeToggle(),
          Padding(
            padding: const EdgeInsets.only(right: 22),
            child: Tooltip(
              message: 'Buka profil Guru',
              child: InkWell(
                onTap: () => Navigator.pushNamed(context, '/guru/profil'),
                customBorder: const CircleBorder(),
                child: CircleAvatar(
                  radius: 25,
                  backgroundColor: ThemePalette.of(context)
                      .fillTone(0xFFF8DFC5),
                  child: Text(
                    TeacherDemoStore.instance.teacherName.characters.first,
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      color: ThemePalette.of(context)
                          .resolve(ReferenceDesign.teacherDeep),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      );
  Widget _navigation(BuildContext context, int index, {bool sheet = false}) =>
      ReferenceNavigation(
        teacher: true,
        labels: _labels,
        icons: _icons,
        selected: index,
        onTap: (value) {
          if (sheet) Navigator.pop(context);
          if (value == 4) {
            if (!sheet) _more(context);
            return;
          }
          Navigator.pushReplacementNamed(
            context,
            NavigationPlan.teacher.firstWhere((p) => p.id == _ids[value]).path,
          );
        },
      );
  @override
  Widget build(BuildContext context) {
    final selected = _ids.indexOf(screen.parentId ?? screen.id);
    return Theme(
      data: Theme.of(context).copyWith(
        colorScheme: Theme.of(context).colorScheme.copyWith(
          primary: ThemePalette.of(context).resolve(ReferenceDesign.teacher),
        ),
        scaffoldBackgroundColor: Colors.transparent,
        textButtonTheme: TextButtonThemeData(
          style: Theme.of(context).textButtonTheme.style?.copyWith(
            foregroundColor: WidgetStatePropertyAll(
              ThemePalette.of(context).resolve(ReferenceDesign.teacher),
            ),
          ),
        ),
        outlinedButtonTheme: OutlinedButtonThemeData(
          style: Theme.of(context).outlinedButtonTheme.style?.copyWith(
            foregroundColor: WidgetStatePropertyAll(
              ThemePalette.of(context).resolve(ReferenceDesign.teacher),
            ),
          ),
        ),
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
            backgroundColor: ThemePalette.of(context).dark
                ? ThemePalette.of(context).primaryFill
                : ReferenceDesign.teacher,
            foregroundColor: ThemePalette.of(context).onPrimaryAction,
            minimumSize: const Size(48, 46),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
          ),
        ),
      ),
      child: Builder(
        builder: (context) => Scaffold(
          backgroundColor: Colors.transparent,
          appBar:
              [
                'G4',
                'G7',
                'G8',
                'G10',
                'G12',
                'G13',
                'G18',
                'G19',
              ].contains(screen.id)
              ? AppBar(
                  toolbarHeight: 88,
                  leadingWidth: 68,
                  backgroundColor: ThemePalette.of(context)
                      .fill(ReferenceDesign.teacherBar),
                  scrolledUnderElevation: 0,
                  leading: Padding(
                    padding: const EdgeInsets.only(left: 20),
                    child: Center(
                      child: SizedBox.square(
                        dimension: 48,
                        child: IconButton(
                          tooltip: 'Kembali',
                          onPressed: () => _back(context),
                          icon: const Icon(Icons.chevron_left),
                          style: IconButton.styleFrom(
                            backgroundColor: ThemePalette.of(context)
                                .fillTone(0xFFFFFFFF),
                            side: BorderSide(
                              color: ThemePalette.of(context)
                                  .stroke(ReferenceDesign.teacherHairline),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  title: screen.id == 'G13'
                      ? const ReferenceBrand(teacher: true, size: 38)
                      : Text(
                          ['G4', 'G7', 'G18', 'G19'].contains(screen.id)
                              ? 'Formulir'
                              : screen.title,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                  centerTitle: true,
                  actions: [
                    const ThemeToggle(),
                    if (screen.id != 'G13')
                      TextButton(
                        onPressed: () => _back(context),
                        child: Text(screen.id == 'G12' ? 'Kembali' : 'Batal'),
                      ),
                  ],
                )
              : _header(context, _section),
          body: SafeArea(
            top: false,
            child: Column(
              children: [
                if (screen.placement == NavigationPlacement.detail &&
                    ![
                      'G4',
                      'G7',
                      'G8',
                      'G10',
                      'G12',
                      'G13',
                      'G18',
                      'G19',
                    ].contains(screen.id))
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton.icon(
                      onPressed: () => _back(context),
                      icon: const Icon(Icons.chevron_left, size: 20),
                      label: Text(
                        'Kembali ke ${screen.parentId == 'G3'
                            ? 'data siswa'
                            : screen.parentId == 'G5'
                            ? 'data kelas'
                            : 'menu sebelumnya'}',
                      ),
                    ),
                  ),
                Expanded(
                  child: TeacherPageBody(screen: screen, arguments: arguments),
                ),
              ],
            ),
          ),
          bottomNavigationBar:
              [
                'G4',
                'G7',
                'G8',
                'G10',
                'G12',
                'G13',
                'G18',
                'G19',
              ].contains(screen.id)
              ? null
              : _navigation(context, selected < 0 ? 4 : selected),
        ),
      ),
    );
  }

  void _more(BuildContext context) => showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: ThemePalette.of(context).fill(ReferenceDesign.teacherBar),
    shape: const RoundedRectangleBorder(),
    builder: (sheet) => SizedBox(
      height: MediaQuery.sizeOf(context).height,
      child: Scaffold(
        backgroundColor: ThemePalette.of(context)
            .fill(ReferenceDesign.teacherBar),
        appBar: _header(sheet, 'Lainnya'),
        bottomNavigationBar: _navigation(sheet, 4, sheet: true),
        body: ListView(
          padding: ReferenceDesign.pagePadding,
          children: [
            const ReferenceEyebrow('Perangkat guru', teacher: true),
            const SizedBox(height: 7),
            const Text(
              'Kelola pembelajaran',
              style: TextStyle(fontSize: 32, height: 1.2, letterSpacing: -1.2),
            ),
            const SizedBox(height: 26),
            for (final item in const [
              (
                'G8',
                'Studio Kreasi',
                'Rancang materi dan soal sebagai draf',
                Icons.auto_awesome_outlined,
              ),
              (
                'G20',
                'Tugas kelas',
                'Kelola tugas dan penilaian',
                Icons.assignment_outlined,
              ),
              (
                'G11',
                'Tes diagnostik',
                'Susun dan lihat hasil tes',
                Icons.fact_check_outlined,
              ),
              (
                'G13',
                'Evaluasi rekaman',
                'Rekaman menunggu penilaian',
                Icons.mic_none,
              ),
              (
                'G15',
                'Grafik perkembangan',
                'Lihat kemajuan per kelas',
                Icons.show_chart,
              ),
              (
                'G16',
                'Laporan',
                'Buat laporan periode',
                Icons.description_outlined,
              ),
              (
                'G9',
                'Bank soal',
                'Kelola soal latihan',
                Icons.grid_view_outlined,
              ),
            ])
              ListTile(
                shape: Border(
                  bottom: BorderSide(
                    color: ThemePalette.of(context)
                        .stroke(ReferenceDesign.teacherHairline),
                  ),
                ),
                minTileHeight: 78,
                contentPadding: EdgeInsets.zero,
                horizontalTitleGap: 14,
                leading: item.$1 == 'G8'
                    ? SizedBox(width: 44, height: 44, child: Icon(item.$4, color: ThemePalette.of(context).primary))
                    : Image.asset(
                        'assets/images/reference/menu-${{'G20': 'questions', 'G11': 'diagnostic', 'G13': 'recording', 'G15': 'progress', 'G16': 'report', 'G9': 'questions'}[item.$1]}.png',
                        width: 44,
                        height: 44,
                        excludeFromSemantics: true,
                      ),
                title: Text(
                  item.$2,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                subtitle: Text(
                  item.$1 == 'G13'
                      ? '${TeacherDemoStore.instance.pendingRecordingCount} rekaman menunggu'
                      : item.$3,
                  style: TextStyle(
                    fontSize: 12,
                    color: ThemePalette.of(context)
                        .resolve(ReferenceDesign.teacherBody),
                  ),
                ),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (item.$1 == 'G13' &&
                        TeacherDemoStore.instance.pendingRecordingCount >
                            0) ...[
                      Container(
                        width: 22,
                        height: 22,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: ThemePalette.of(context)
                              .fill(ThemePalette.of(context).error),
                          shape: BoxShape.circle,
                        ),
                        child: Text(
                          '${TeacherDemoStore.instance.pendingRecordingCount}',
                          style: TextStyle(
                            color: ThemePalette.of(context).tone(0xFFFFFFFF),
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                    ],
                    Icon(
                      Icons.arrow_forward_rounded,
                      size: 22,
                      color: ThemePalette.of(context).primary,
                    ),
                  ],
                ),
                onTap: () {
                  Navigator.pop(sheet);
                  Navigator.pushReplacementNamed(
                    context,
                    NavigationPlan.teacher
                        .firstWhere((p) => p.id == item.$1)
                        .path,
                  );
                },
              ),
          ],
        ),
      ),
    ),
  );
}
