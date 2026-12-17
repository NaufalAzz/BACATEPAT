import 'package:flutter/material.dart';

import '../audio/device_permissions.dart';

class DevicePermissionSection extends StatefulWidget {
  const DevicePermissionSection({super.key, this.teacher = false});
  final bool teacher;

  @override
  State<DevicePermissionSection> createState() =>
      _DevicePermissionSectionState();
}

class _DevicePermissionSectionState extends State<DevicePermissionSection>
    with WidgetsBindingObserver {
  String _microphone = 'checking';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _refresh();
  }

  Future<void> _refresh() async {
    final status = await DevicePermissions.microphoneStatus();
    if (mounted) setState(() => _microphone = status);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _refresh();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final label = switch (_microphone) {
      'granted' => 'Diizinkan',
      'blocked' => 'Belum diizinkan · buka pengaturan',
      'denied' => 'Belum diizinkan',
      'not_requested' => 'Belum diizinkan',
      'checking' => 'Memeriksa izin…',
      _ => 'Tidak didukung',
    };
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Izin perangkat',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.mic_none_rounded),
            title: const Text('Mikrofon'),
            subtitle: Text(widget.teacher
                ? 'Tidak digunakan oleh alur guru; rekaman dibuat oleh siswa.'
                : '$label · untuk latihan baca lisan'),
          ),
          const ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Icon(Icons.perm_media_outlined),
            title: Text('Foto, video, dan audio dari perangkat'),
            subtitle: Text('Tidak diperlukan · dipilih melalui pemilih sistem'),
          ),
          if (DevicePermissions.isAndroid && !widget.teacher)
            TextButton.icon(
              onPressed: () async {
                await DevicePermissions.openSettings();
                if (mounted) await _refresh();
              },
              icon: const Icon(Icons.settings_outlined),
              label: const Text('Buka pengaturan aplikasi'),
            ),
        ],
      ),
    );
  }
}
