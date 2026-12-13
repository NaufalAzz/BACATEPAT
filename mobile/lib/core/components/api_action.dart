import '../../core/theme/theme_palette.dart';

import 'package:flutter/material.dart';

import '../api/bacatepat_api.dart';
import '../motion/app_motion.dart';

bool _running = false;

Future<bool> apiAction(
  BuildContext context,
  Future<void> Function() action,
) async {
  if (_running) return false;
  _running = true;
  final entry = OverlayEntry(
    builder: (_) => BlockSemantics(
      child: Stack(
        children: [
          ModalBarrier(
            dismissible: false,
            color: ThemePalette.of(context).resolve(Colors.black26),
          ),
          Center(
            child: Semantics(
              label: 'Menyimpan perubahan',
              liveRegion: true,
              child: AppMotion.loading(context),
            ),
          ),
        ],
      ),
    ),
  );
  Overlay.of(context, rootOverlay: true).insert(entry);
  try {
    await action();
    return true;
  } catch (error) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            error is ApiError
                ? error.message
                : error is StateError
                ? error.message
                : 'Perubahan belum tersimpan. Periksa data dan coba lagi.',
          ),
        ),
      );
    }
    return false;
  } finally {
    entry.remove();
    _running = false;
  }
}
