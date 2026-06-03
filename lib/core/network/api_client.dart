import 'package:dio/dio.dart';
import 'package:movie_hub/core/constants/api_endpoints.dart';
import 'package:movie_hub/data/models/api_response.dart';
import 'package:movie_hub/data/models/movie_model.dart';
import 'package:movie_hub/data/models/pagination_model.dart';
import 'package:movie_hub/data/models/rating_model.dart';

class ApiClient {
  final Dio _dio;

  ApiClient()
      : _dio = Dio(BaseOptions(
    baseUrl: ApiEndpoints.baseUrl,
    connectTimeout: const Duration(seconds: 30),
    receiveTimeout: const Duration(seconds: 30),
    headers: {'Content-Type': 'application/json'},
  )) {
    _dio.interceptors.add(LogInterceptor(
      request: true,
      requestHeader: false, // reduce noise — flip true for debugging
      requestBody: false,
      responseHeader: false,
      responseBody: true,
      error: true,
    ));
  }

  // ── FULL FETCH (warms local cache on first launch) ────────────────────────
  // Passes ?all=true — server skips pagination and returns every movie.
  // Use ONCE on startup, then work from local data.
  Future<ApiResponse> getAllMovies({
    String? title,
    String? genre,
    int? year,
    String? cast,
    String? search,
  }) async {
    return _getMovies(
      title: title,
      genre: genre,
      year: year,
      cast: cast,
      search: search,
      fetchAll: true,
    );
  }

  // ── PAGINATED FETCH (page-based) ──────────────────────────────────────────
  // Used when you want a specific page number (e.g. for MovieListScreen).
  Future<ApiResponse> getMoviesPaged({
    int page = 1,
    int limit = 20,
    String? title,
    String? genre,
    int? year,
    String? cast,
    String? search,
  }) async {
    return _getMovies(
      page: page,
      limit: limit,
      title: title,
      genre: genre,
      year: year,
      cast: cast,
      search: search,
    );
  }

  // ── CURSOR FETCH (infinite scroll, most efficient) ────────────────────────
  // Pass the nextCursor from the previous response to get the next page.
  // On first load: cursor = null
  Future<ApiResponse> getMoviesCursor({
    String? cursor,
    int limit = 20,
    String? title,
    String? genre,
    int? year,
    String? cast,
    String? search,
  }) async {
    return _getMovies(
      cursor: cursor,
      limit: limit,
      title: title,
      genre: genre,
      year: year,
      cast: cast,
      search: search,
    );
  }

  // ── INTERNAL ──────────────────────────────────────────────────────────────
  Future<ApiResponse> _getMovies({
    int? page,
    int? limit,
    String? cursor,
    String? title,
    String? genre,
    int? year,
    String? cast,
    String? search,
    bool fetchAll = false,
  }) async {
    try {
      final params = <String, dynamic>{};
      if (fetchAll)  params['all']    = 'true';
      if (page  != null) params['page']   = page;
      if (limit != null) params['limit']  = limit;
      if (cursor != null) params['cursor'] = cursor;
      if (title  != null) params[ApiEndpoints.paramTitle]  = title;
      if (genre  != null) params[ApiEndpoints.paramGenre]  = genre;
      if (year   != null) params[ApiEndpoints.paramYear]   = year;
      if (cast   != null) params[ApiEndpoints.paramCast]   = cast;
      if (search != null) params[ApiEndpoints.paramSearch] = search;

      final response = await _dio.get(
        ApiEndpoints.movies,
        queryParameters: params.isEmpty ? null : params,
      );

      return ApiResponse.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  // ── SINGLE MOVIE ──────────────────────────────────────────────────────────
  Future<MovieModel> getMovieById(String id) async {
    try {
      final response = await _dio.get('${ApiEndpoints.movies}/$id');
      return MovieModel.fromJson(
          (response.data as Map<String, dynamic>)['movie'] ??
              response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  // ── CONVENIENCE WRAPPERS (kept for backward compat) ───────────────────────
  Future<ApiResponse> searchMovies(String query) =>
      getAllMovies(search: query);

  Future<ApiResponse> getMoviesByGenre(String genre) =>
      getAllMovies(genre: genre);

  Future<ApiResponse> getMoviesByYear(int year) =>
      getAllMovies(year: year);

  Future<ApiResponse> getMoviesByCast(String castName) =>
      getAllMovies(cast: castName);

  // ── RATINGS ───────────────────────────────────────────────────────────────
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
          response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  // ── ERROR ──────────────────────────────────────────────────────────────────
  String _handleError(DioException error) {
    switch (error.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        return 'Connection timeout. Please try again.';
      case DioExceptionType.badResponse:
        return 'Server error: ${error.response?.statusCode}';
      case DioExceptionType.cancel:
        return 'Request cancelled';
      default:
        return 'Network error: ${error.message}';
    }
  }
}