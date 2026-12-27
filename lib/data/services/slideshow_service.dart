import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:movie_hub/core/constants/api_endpoints.dart';
import 'package:movie_hub/data/models/movie_model.dart';
import 'package:movie_hub/data/services/movie_feedback_service.dart';

class SlideSelection {
  final String title;
  final List<MovieModel> movies;
  const SlideSelection(this.title, this.movies);
}

/// Fetches only the active slide selection. The existing local recommendations
/// remain visible while this request runs, fails, or has no matching template.
class SlideshowService {
  SlideshowService._();
  static final instance = SlideshowService._();
  final ValueNotifier<SlideSelection?> current = ValueNotifier(null);
  final Dio _dio = Dio(BaseOptions(
    baseUrl: ApiEndpoints.baseUrl,
    connectTimeout: const Duration(seconds: 5),
    receiveTimeout: const Duration(seconds: 5),
  ));
  DateTime? _lastFetch;
  Future<void>? _pending;

  Future<void> refresh() {
    if (_lastFetch != null &&
        DateTime.now().difference(_lastFetch!) < const Duration(minutes: 15)) {
      return Future<void>.value();
    }
    return _pending ??= _fetch().whenComplete(() => _pending = null);
  }

  Future<void> _fetch() async {
    try {
      final id = await MovieFeedbackService.installationId();
      final response = await _dio
          .get('/slideshows/current', queryParameters: {'installationId': id});
      final data = Map<String, dynamic>.from(response.data as Map);
      if (data['mode'] == 'custom') {
        final movies = (data['movies'] as List)
            .map((value) =>
                MovieModel.fromJson(Map<String, dynamic>.from(value as Map)))
            .where((movie) => movie.id.isNotEmpty && movie.thumbnail.isNotEmpty)
            .take(8)
            .toList(growable: false);
        current.value = movies.isEmpty
            ? null
            : SlideSelection(
                data['title'] as String? ?? 'Featured Movies', movies);
      } else {
        current.value = null;
      }
      _lastFetch = DateTime.now();
    } catch (error) {
      debugPrint('Keeping default slideshow: $error');
    }
  }
}
