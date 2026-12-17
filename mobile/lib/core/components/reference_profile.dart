import '../../core/theme/theme_palette.dart';

import 'package:flutter/material.dart';

import 'reference_design.dart';
import 'device_permission_section.dart';
import '../audio/device_permissions.dart';

class ReferenceProfile extends StatelessWidget {
  const ReferenceProfile({
    required this.name,
    required this.caption,
    required this.username,
    required this.largerText,
    required this.onLargerText,
    required this.onPassword,
    required this.onLogout,
    required this.details,
    this.teacher = false,
    this.onRetention,
    this.retentionDays,
    super.key,
  });
  final String name, caption, username;
  final bool teacher, largerText;
  final ValueChanged<bool> onLargerText;
  final VoidCallback onPassword, onLogout;
  final Widget details;
  final VoidCallback? onRetention;
  final int? retentionDays;
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: ReadingPreferences.instance,
    builder: (context, _) => ListView(
      padding: const EdgeInsets.fromLTRB(20, 30, 20, 32),
      children: [
        if (teacher) ...[
          Text(
            'PROFIL & PENGATURAN',
            style: TextStyle(
              fontSize: 10.5,
              letterSpacing: 1.1,
              fontWeight: FontWeight.w800,
              color: ThemePalette.of(context).resolve(ReferenceDesign.teacher),
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Akun guru',
            style: TextStyle(fontSize: 30, letterSpacing: -1.1, height: 1.2),
          ),
          const SizedBox(height: 22),
        ],
        Container(
          padding: teacher
              ? const EdgeInsets.fromLTRB(18, 20, 18, 20)
              : EdgeInsets.zero,
          decoration: teacher
              ? BoxDecoration(
                  color: ThemePalette.of(context).fillTone(0xFFEAF1ED),
                  borderRadius: ReferenceDesign.tileRadius,
                )
              : null,
          child: Row(
            children: [
              Container(
                width: 82,
                height: 92,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: teacher
                      ? ThemePalette.of(context).fillTone(0xFFFDE8D3)
                      : ThemePalette.of(context).fillTone(0xFFFFF0B9),
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(38),
                    topRight: Radius.circular(38),
                    bottomLeft: Radius.circular(16),
                    bottomRight: Radius.circular(16),
                  ),
                ),
                child: Text(
                  name
                      .split(RegExp(r'\s+'))
                      .where((part) => part.isNotEmpty)
                      .take(teacher ? 2 : 1)
                      .map((part) => part.characters.first.toUpperCase())
                      .join(),
                  style: const TextStyle(
                    fontSize: 32,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ReferenceEyebrow(caption, teacher: teacher),
                    const SizedBox(height: 6),
                    Text(
                      name,
                      style: const TextStyle(fontSize: 26, letterSpacing: -1.2),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      username,
                      style: TextStyle(
                        fontSize: 12,
                        color: ThemePalette.of(context).mutedText,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 30),
        ReferencePanel(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text('Kenyamanan membaca', style: TextStyle(fontSize: 18)),
              const SizedBox(height: 12),
              SwitchListTile(
                key: ValueKey(
                  teacher ? 'teacher-larger-text' : 'student-larger-text',
                ),
                contentPadding: EdgeInsets.zero,
                value: largerText,
                onChanged: onLargerText,
                secondary: Icon(
                  Icons.menu_book_outlined,
                  size: 22,
                  color: ThemePalette.of(context).text,
                ),
                title: const Text(
                  'Teks lebih besar',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                ),
                subtitle: Text(
                  teacher
                      ? 'Perbesar teks pembelajaran'
                      : 'Perbesar teks pendek',
                  style: TextStyle(
                    fontSize: 12,
                    color: ThemePalette.of(context).mutedText,
                  ),
                ),
              ),
              const Divider(height: 1),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                value: ReadingPreferences.instance.reducedMotion,
                onChanged: ReadingPreferences.instance.setReducedMotion,
                secondary: Icon(
                  Icons.motion_photos_off_outlined,
                  size: 22,
                  color: ThemePalette.of(context).text,
                ),
                title: const Text(
                  'Kurangi gerakan',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                ),
                subtitle: Text(
                  'Batasi animasi antarlayar',
                  style: TextStyle(
                    fontSize: 12,
                    color: ThemePalette.of(context).mutedText,
                  ),
                ),
              ),
              if (onRetention != null) ...[
                const Divider(height: 1),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  onTap: onRetention,
                  leading: Icon(
                    Icons.schedule_rounded,
                    size: 22,
                    color: ThemePalette.of(context).text,
                  ),
                  title: const Text(
                    'Retensi rekaman',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    'Hapus otomatis setelah $retentionDays hari',
                    style: TextStyle(
                      fontSize: 12,
                      color: ThemePalette.of(context).mutedText,
                    ),
                  ),
                  trailing: Text(
                    '$retentionDays hari  →',
                    style: TextStyle(
                      color: ThemePalette.of(context)
                          .resolve(ReferenceDesign.teacher),
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        if (DevicePermissions.isAndroid) ...[
          const SizedBox(height: 16),
          ReferencePanel(child: DevicePermissionSection(teacher: teacher)),
        ],
        const SizedBox(height: 16),
        ReferencePanel(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text('Akun', style: TextStyle(fontSize: 18)),
              const SizedBox(height: 10),
              const Divider(height: 1),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Image.asset(
                  'assets/images/reference/account-lock.png',
                  width: 22,
                  height: 24,
                  excludeFromSemantics: true,
                ),
                onTap: onPassword,
                title: const Text(
                  'Ganti kata sandi',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                ),
                subtitle: Text(
                  'Perbarui keamanan akun',
                  style: TextStyle(
                    fontSize: 12,
                    color: ThemePalette.of(context).mutedText,
                  ),
                ),
                trailing: Icon(
                  Icons.arrow_forward_rounded,
                  size: 22,
                  color: ThemePalette.of(context).primary,
                ),
              ),
              const Divider(height: 1),
              ListTile(
                key: ValueKey(teacher ? 'teacher-logout' : 'student-logout'),
                contentPadding: EdgeInsets.zero,
                onTap: onLogout,
                leading: Image.asset(
                  'assets/images/reference/account-logout.png',
                  width: 22,
                  height: 24,
                  excludeFromSemantics: true,
                ),
                title: Text(
                  'Keluar',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: ThemePalette.of(context).coralDark,
                  ),
                ),
                subtitle: Text(
                  'Kembali ke halaman masuk',
                  style: TextStyle(
                    fontSize: 12,
                    color: ThemePalette.of(context).mutedText,
                  ),
                ),
                trailing: Icon(
                  Icons.arrow_forward,
                  size: 20,
                  color: ThemePalette.of(context).coralDark,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        Text(
          'BACATEPAT · Versi prototipe 3.0',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 10,
            color: ThemePalette.of(context).mutedText,
          ),
        ),
        const SizedBox(height: 24),
        ExpansionTile(
          title: const Text(
            'Informasi dan pengaturan lainnya',
            style: TextStyle(fontSize: 12),
          ),
          children: [SizedBox(height: 600, child: details)],
        ),
      ],
    ),
  );
}
