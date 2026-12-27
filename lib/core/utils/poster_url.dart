/// Requests poster-sized images from hosts with known resize URL formats.
String posterUrl(String source, {int width = 480}) {
  final uri = Uri.tryParse(source);
  if (uri == null) {
    return source;
  }
  final size = width.clamp(100, 1200);
  if (uri.host == 'res.cloudinary.com' &&
      uri.path.contains('/image/upload/')) {
    const marker = '/image/upload/';
    final transform = 'f_auto,q_auto,c_limit,w_$size/';
    if (uri.path.contains('$marker$transform')) return source;
    return uri
        .replace(path: uri.path.replaceFirst(marker, '$marker$transform'))
        .toString();
  }
  if (uri.host == 'm.media-amazon.com' && uri.path.contains('/images/M/')) {
    final resized = uri.path.replaceFirst(
      RegExp(r'\._V1(?:_[^/]*)?_\.jpg$', caseSensitive: false),
      '._V1_UX${size}_.jpg',
    );
    if (resized != uri.path) return uri.replace(path: resized).toString();
  }
  return source;
}
