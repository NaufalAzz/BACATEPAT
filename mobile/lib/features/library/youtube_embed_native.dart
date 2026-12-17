import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';

Widget youtubeEmbed(String id, {Future<void> Function()? onStart, VoidCallback? onStop}) =>
    _YoutubeEmbed(id: id, onStart: onStart, onStop: onStop);

class _YoutubeEmbed extends StatefulWidget {
  const _YoutubeEmbed({required this.id, this.onStart, this.onStop});
  final String id;
  final Future<void> Function()? onStart;
  final VoidCallback? onStop;

  @override
  State<_YoutubeEmbed> createState() => _YoutubeEmbedState();
}

class _YoutubeEmbedState extends State<_YoutubeEmbed> {
  WebViewController? controller;
  bool failed = false;

  Future<void> open() async {
    try {
      await widget.onStart?.call();
      if (!mounted) return;
      final next = WebViewController()
        ..setJavaScriptMode(JavaScriptMode.unrestricted)
        ..setNavigationDelegate(NavigationDelegate(
          onWebResourceError: (error) {
            if (error.isForMainFrame == true && mounted) {
              widget.onStop?.call();
              setState(() => failed = true);
            }
          },
        ));
      await next.loadRequest(
        Uri.https('www.youtube-nocookie.com', '/embed/${widget.id}', {
          'playsinline': '1', 'enablejsapi': '1',
        }),
        headers: const {'Referer': 'https://bacatepat.web.id/'},
      );
      if (mounted) setState(() { controller = next; failed = false; });
    } catch (_) {
      widget.onStop?.call();
      if (mounted) setState(() => failed = true);
    }
  }

  @override
  void dispose() {
    widget.onStop?.call();
    final active = controller;
    if (active != null) {
      active.loadRequest(Uri.parse('about:blank'));
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AspectRatio(
    aspectRatio: 16 / 9,
    child: controller == null || failed
        ? ColoredBox(
            color: Theme.of(context).colorScheme.surfaceContainerLow,
            child: Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
              if (failed) const Text('Video belum dapat diputar di halaman.'),
              FilledButton.icon(
                onPressed: open,
                icon: const Icon(Icons.play_arrow_rounded),
                label: Text(failed ? 'Coba lagi' : 'Putar video di halaman'),
              ),
            ])),
          )
        : WebViewWidget(controller: controller!),
  );
}
