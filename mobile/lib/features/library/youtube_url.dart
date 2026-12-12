String? youtubeId(String value) {
  final uri = Uri.tryParse(value);
  if (uri == null || uri.scheme != 'https' || uri.userInfo.isNotEmpty ||
      !const ['youtube.com', 'www.youtube.com', 'youtu.be', 'www.youtube-nocookie.com'].contains(uri.host)) {
    return null;
  }
  final id = uri.host == 'youtu.be' ? uri.pathSegments.firstOrNull :
      uri.queryParameters['v'] ?? uri.pathSegments.lastOrNull;
  return id != null && RegExp(r'^[\w-]{11}$').hasMatch(id) ? id : null;
}
