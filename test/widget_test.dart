import 'package:flutter_test/flutter_test.dart';
import 'package:movie_hub/core/utils/poster_url.dart';

void main() {
  test('Cloudinary posters request a phone-sized optimized image', () {
    const original = 'https://res.cloudinary.com/demo/image/upload/v123/poster.jpg';
    expect(
      posterUrl(original, width: 400),
      'https://res.cloudinary.com/demo/image/upload/f_auto,q_auto,c_limit,w_400/v123/poster.jpg',
    );
    expect(posterUrl('https://example.com/poster.jpg'),
        'https://example.com/poster.jpg');
  });

  test('Amazon movie posters use a bounded width and share that URL', () {
    const original =
        'https://m.media-amazon.com/images/M/poster._V1_.jpg';
    const resized =
        'https://m.media-amazon.com/images/M/poster._V1_UX400_.jpg';
    expect(posterUrl(original, width: 400), resized);
    expect(posterUrl(resized, width: 400), resized);
    expect(posterUrl('https://m.media-amazon.com/images/S/poster.jpg'),
        'https://m.media-amazon.com/images/S/poster.jpg');
  });
}
