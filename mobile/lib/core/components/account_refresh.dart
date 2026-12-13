import 'package:flutter/material.dart';

import '../api/learning_session.dart';
import '../motion/app_motion.dart';

class AccountRefresh extends StatefulWidget {
  const AccountRefresh({required this.child, super.key});
  final Widget child;
  @override
  State<AccountRefresh> createState() => _AccountRefreshState();
}

class _AccountRefreshState extends State<AccountRefresh> {
  late Future<void> _loading;
  @override
  void initState() {
    super.initState();
    _loading = LearningSession.enabled
        ? LearningSession.refresh()
        : Future.value();
  }

  @override
  Widget build(BuildContext context) {
    if (!LearningSession.enabled) return widget.child;
    return FutureBuilder<void>(
      future: _loading,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return Semantics(
            label: 'Konten halaman sedang dimuat',
            liveRegion: true,
            child: Padding(
              padding: const EdgeInsets.all(22),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  AppMotion.loading(context, linear: true),
                  const SizedBox(height: 20),
                  Text(
                    'Memuat halaman…',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 14),
                  for (final width in [.7, 1.0, .85])
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: FractionallySizedBox(
                        alignment: Alignment.centerLeft,
                        widthFactor: width,
                        child: Container(
                          height: 16,
                          color: Theme.of(context)
                              .colorScheme
                              .surfaceContainerHighest,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          );
        }
        if (snapshot.hasError) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('${snapshot.error}', textAlign: TextAlign.center),
                  TextButton(
                    onPressed: () =>
                        setState(() => _loading = LearningSession.refresh()),
                    child: const Text('Coba lagi'),
                  ),
                ],
              ),
            ),
          );
        }
        return RefreshIndicator(
          onRefresh: LearningSession.refresh,
          child: widget.child,
        );
      },
    );
  }
}
