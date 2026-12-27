import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:movie_hub/core/constants/api_endpoints.dart';
import 'package:movie_hub/data/models/api_response.dart';
import 'package:movie_hub/data/models/movie_model.dart';
import 'package:movie_hub/data/models/pagination_model.dart';
import 'package:movie_hub/data/models/rating_model.dart';

// ─────────────────────────────────────────────────────────────────────────────
// FIXES IN THIS FILE
// ─────────────────────────────────────────────────────────────────────────────
//
// BUG 1 — LogInterceptor with responseBody: true
//   Dio's LogInterceptor calls response.toString() on the full payload before
//   handing it to your app. For 350 movies that is ~800 KB of JSON being
//   serialised to a string a SECOND TIME just for the log output.
//   On a budget Android device this adds ~200–400 ms purely for logging.
//   FIX: disabled in release builds; only active in debug.
//
// BUG 2 — JSON decoded on the main isolate (Dio default)
//   Dio's default transformer decodes JSON synchronously on the main thread.
//   800 KB of JSON → jsonDecode() → List<dynamic> blocks the UI thread for
//   ~100–250 ms, causing a visible frame-drop / jank right after the response
//   arrives.
//   FIX: BackgroundTransformer() routes JSON decoding to a background isolate.
//
// BUG 3 — Timeouts set to 30 s (too lenient for a fast CDN)
//   A 30-second timeout means a stalled request hangs the splash for 30 s
//   before showing the error. Netlify's CDN edge nodes respond in <2 s under
//   normal conditions.
//   FIX: connectTimeout → 10 s, receiveTimeout → 15 s.
//   Still generous enough for slow mobile connections.
// ─────────────────────────────────────────────────────────────────────────────

class ApiClient {
  final Dio _dio;

  ApiClient() : _dio = Dio(BaseOptions(
    baseUrl: ApiEndpoints.baseUrl,
    // FIX 3: tighter timeouts — splash won't hang for 30 s on a bad connection
    connectTimeout: const Duration(seconds: 10),
    receiveTimeout: const Duration(seconds: 15),
    headers: {'Content-Type': 'application/json'},
    // FIX 2: tell Dio to hand the raw bytes to BackgroundTransformer below
    responseType: ResponseType.json,
  )) {
    // FIX 2: decode JSON on a background isolate, not the UI thread
    _dio.transformer = BackgroundTransformer();

    // FIX 1: only log in debug mode — responseBody logging re-serialises
    // the full 800 KB payload to a string just to print it
    if (kDebugMode) {
      _dio.interceptors.add(LogInterceptor(
        request: true,
        requestHeader: false,
        requestBody: false,
        responseHeader: false,
        responseBody: false, // keep false even in debug — too noisy / slow
        error: true,
      ));
    }
  }

  // ── FULL FETCH ─────────────────────────────────────────────────────────────
  Future<ApiResponse> getAllMovies({
    String? title,
    String? genre,
    int? year,
    String? cast,
    String? search,
  }) async {
    return _getMovies(
      title: title, genre: genre, year: year,
      cast: cast, search: search, fetchAll: true,
    );
  }

  // ── PAGINATED (page-based) ─────────────────────────────────────────────────
  Future<ApiResponse> getMoviesPaged({
    int page = 1, int limit = 20,
    String? title, String? genre, int? year, String? cast, String? search,
  }) async {
    return _getMovies(
      page: page, limit: limit,
      title: title, genre: genre, year: year, cast: cast, search: search,
    );
  }

  // ── CURSOR (infinite scroll) ───────────────────────────────────────────────
  Future<ApiResponse> getMoviesCursor({
    String? cursor, int limit = 20,
    String? title, String? genre, int? year, String? cast, String? search,
  }) async {
    return _getMovies(
      cursor: cursor, limit: limit,
      title: title, genre: genre, year: year, cast: cast, search: search,
    );
  }

  // ── INTERNAL ───────────────────────────────────────────────────────────────
  Future<ApiResponse> _getMovies({
    int? page, int? limit, String? cursor,
    String? title, String? genre, int? year, String? cast, String? search,
    bool fetchAll = false,
  }) async {
    try {
      final params = <String, dynamic>{};
      if (fetchAll)       params['all']                     = 'true';
      if (page   != null) params['page']                    = page;
      if (limit  != null) params['limit']                   = limit;
      if (cursor != null) params['cursor']                  = cursor;
      if (title  != null) params[ApiEndpoints.paramTitle]   = title;
      if (genre  != null) params[ApiEndpoints.paramGenre]   = genre;
      if (year   != null) params[ApiEndpoints.paramYear]    = year;
      if (cast   != null) params[ApiEndpoints.paramCast]    = cast;
      if (search != null) params[ApiEndpoints.paramSearch]  = search;

      final response = await _dio.get(
        ApiEndpoints.movies,
        queryParameters: params.isEmpty ? null : params,
      );


      return ApiResponse.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  // ── SINGLE MOVIE ───────────────────────────────────────────────────────────
  Future<MovieModel> getMovieById(String id) async {
    try {
      final response = await _dio.get('${ApiEndpoints.movies}/$id');
      return MovieModel.fromJson(
        (response.data as Map<String, dynamic>)['movie'] ?? response.data,
      );
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  // ── CONVENIENCE WRAPPERS ───────────────────────────────────────────────────
  Future<ApiResponse> searchMovies(String query)    => getAllMovies(search: query);
  Future<ApiResponse> getMoviesByGenre(String genre) => getAllMovies(genre: genre);
  Future<ApiResponse> getMoviesByYear(int year)      => getAllMovies(year: year);
  Future<ApiResponse> getMoviesByCast(String name)   => getAllMovies(cast: name);

  // ── RATINGS ────────────────────────────────────────────────────────────────
  Future<RatingModel> getRating(String movieId) async {
    try {
      final response = await _dio.get('${ApiEndpoints.ratings}/$movieId');
      final data = response.data as Map<String, dynamic>;
      if (data['success'] == true && data['rating'] != null) {
        return RatingModel.fromJson(data['rating'] as Map<String, dynamic>);
      }
      throw Exception('Failed to load rating');
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  Future<RatingSubmissionResponse> submitRating({
    required String movieId,
    required int rating,
  }) async {
    try {
      final response = await _dio.post(
        '${ApiEndpoints.ratings}/$movieId',
        data: {'rating': rating},
      );
      return RatingSubmissionResponse.fromJson(
        response.data as Map<String, dynamic>,
      );
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  // ── ERROR ───────────────────────────────────────────────────────────────────
  String _handleError(DioException error) {
    switch (error.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        return 'Connection timeout. Please check your internet and try again.';
      case DioExceptionType.badResponse:
        return 'Server error: ${error.response?.statusCode}';
      case DioExceptionType.cancel:
        return 'Request cancelled';
      case DioExceptionType.connectionError:
        return 'No internet connection. Please check your network.';
      default:
        return 'Network error: ${error.message}';
    }
  }
}
