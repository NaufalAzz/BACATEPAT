import 'package:flutter/material.dart';
import 'package:web/web.dart' as web;

Widget youtubeEmbed(String id, {Future<void> Function()? onStart, VoidCallback? onStop}) => LayoutBuilder(builder: (context, constraints) {
  return SizedBox(
    height: (constraints.maxWidth * 9 / 16).clamp(200.0, 540.0),
    child: HtmlElementView.fromTagName(
      tagName: 'iframe',
      onElementCreated: (element) {
        final frame = element as web.HTMLIFrameElement;
        frame
          ..title = 'Video pembelajaran'
          ..referrerPolicy = 'strict-origin-when-cross-origin'
          ..allow = 'fullscreen; encrypted-media; picture-in-picture'
          ..allowFullscreen = true;
        frame.setAttribute('sandbox', 'allow-scripts allow-same-origin allow-presentation');
        frame.style
          ..width = '100%'
          ..height = '100%'
          ..border = '0';
        frame.src = 'https://www.youtube-nocookie.com/embed/$id';
      },
    ),
  );
});
