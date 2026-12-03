import 'package:flutter/material.dart';

import '../api/learning_session.dart';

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
          return const Center(child: CircularProgressIndicator());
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
