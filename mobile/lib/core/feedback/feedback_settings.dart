import 'dart:async';

import 'package:flutter/material.dart';

import 'feedback_manager.dart';
import 'feedback_preferences.dart';

class FeedbackSettings extends StatelessWidget {
  const FeedbackSettings({super.key, this.preferences});
  final FeedbackPreferences? preferences;

  @override
  Widget build(BuildContext context) {
    final prefs = preferences ?? FeedbackPreferences.instance;
    final colors = Theme.of(context).colorScheme;
    Widget row(
      String title,
      String description,
      bool value,
      ValueChanged<bool> change,
    ) => SwitchListTile.adaptive(
      contentPadding: EdgeInsets.zero,
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
      subtitle: Text(description),
      value: value,
      onChanged: change,
    );
    return ListenableBuilder(
      listenable: prefs,
      builder: (context, _) => Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Suara & Getaran',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 4),
            Text(
              'Efek singkat untuk tindakan penting. Audio belajar tetap terpisah.',
              style: TextStyle(color: colors.onSurfaceVariant),
            ),
            const SizedBox(height: 8),
            row(
              'Efek suara',
              'Aktifkan suara interaksi dan umpan balik.',
              prefs.enabled,
              (v) => prefs.update(enabled: v),
            ),
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                'Volume efek suara  ${(prefs.volume * 100).round()}%',
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
            Slider.adaptive(
              value: prefs.volume,
              min: 0,
              max: 1,
              divisions: 20,
              label: '${(prefs.volume * 100).round()}%',
              onChanged: prefs.enabled ? prefs.previewVolume : null,
              onChangeEnd: prefs.enabled
                  ? (v) => prefs.update(volume: v)
                  : null,
            ),
            row(
              'Suara interaksi',
              'Ketukan dan pilihan jawaban.',
              prefs.interaction,
              (v) => prefs.update(interaction: v),
            ),
            row(
              'Umpan balik latihan',
              'Setelah jawaban benar atau perlu dicoba lagi.',
              prefs.exercise,
              (v) => prefs.update(exercise: v),
            ),
            row(
              'Perayaan keberhasilan',
              'Saat materi atau latihan benar-benar selesai.',
              prefs.celebration,
              (v) => prefs.update(celebration: v),
            ),
            row(
              'Suara notifikasi',
              'Simpan, pemberitahuan, dan kesalahan.',
              prefs.notification,
              (v) => prefs.update(notification: v),
            ),
            row(
              'Getaran sentuhan',
              'Getaran ringan pada tindakan penting.',
              prefs.haptic,
              (v) => prefs.update(haptic: v),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                OutlinedButton.icon(
                  onPressed: prefs.enabled && prefs.interaction
                      ? () => unawaited(
                          MobileFeedback.instance.play(
                            FeedbackCue.click,
                            preview: true,
                          ),
                        )
                      : null,
                  icon: const Icon(Icons.volume_up_outlined),
                  label: const Text('Contoh interaksi'),
                ),
                OutlinedButton.icon(
                  onPressed: prefs.enabled && prefs.exercise
                      ? () => unawaited(
                          MobileFeedback.instance.play(
                            FeedbackCue.correct,
                            preview: true,
                          ),
                        )
                      : null,
                  icon: const Icon(Icons.check_circle_outline_rounded),
                  label: const Text('Contoh latihan'),
                ),
                OutlinedButton.icon(
                  onPressed: prefs.haptic
                      ? () => unawaited(MobileFeedback.instance.previewHaptic())
                      : null,
                  icon: const Icon(Icons.vibration_rounded),
                  label: const Text('Coba getaran'),
                ),
                TextButton(
                  onPressed: prefs.reset,
                  child: const Text('Kembalikan ke default'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
