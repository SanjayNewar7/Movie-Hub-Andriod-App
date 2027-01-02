import 'package:flutter/foundation.dart';

class ApiEndpoints {
  static const String baseUrl = String.fromEnvironment(
    'MOVIEHUB_API_BASE_URL',
    defaultValue: kReleaseMode
        ? 'https://moviehub2026.netlify.app/api'
        : 'https://deploy-preview-1--moviehub2026.netlify.app/api',
  );
  static const String movies = '/movies';
  static const String ratings = '/ratings';

  // Query Parameters
  static const String paramTitle = 'title';
  static const String paramGenre = 'genre';
  static const String paramYear = 'year';
  static const String paramCast = 'cast';
  static const String paramSearch = 'q';
}
