import 'dart:async';
import 'package:movie_hub/core/network/api_client.dart';
import 'package:movie_hub/data/models/movie_model.dart';
import 'package:movie_hub/data/models/pagination_model.dart';

import '../models/api_response.dart';

class MovieRepository {
  final ApiClient _apiClient;

  MovieRepository({ApiClient? apiClient})
      : _apiClient = apiClient ?? ApiClient();




  Future<List<MovieModel>> getAllMovies() async {
    final response = await _apiClient.getAllMovies();
    return response.movies;
  }


  Future<ApiResponse> getMoviesPaged({
    int page = 1,
    int limit = 20,
    String? title,
    String? genre,
    int? year,
    String? cast,
    String? search,
  }) async {
    return await _apiClient.getMoviesPaged(
      page: page,
      limit: limit,
      title: title,
      genre: genre,
      year: year,
      cast: cast,
      search: search,
    );
  }

  /// Cursor-based pagination (most efficient for infinite scroll)
  /// Pass the nextCursor from previous response
  Future<ApiResponse> getMoviesCursor({
    String? cursor,
    int limit = 20,
    String? title,
    String? genre,
    int? year,
    String? cast,
    String? search,
  }) async {
    return await _apiClient.getMoviesCursor(
      cursor: cursor,
      limit: limit,
      title: title,
      genre: genre,
      year: year,
      cast: cast,
      search: search,
    );
  }

  // ────────────────────────────────────────────────────────────────────────────
  // 📦 SINGLE MOVIE METHODS
  // ────────────────────────────────────────────────────────────────────────────

  Future<MovieModel> getMovieById(String id) async {
    return await _apiClient.getMovieById(id);
  }

  // ────────────────────────────────────────────────────────────────────────────
  // 🔍 SEARCH & FILTER METHODS (These return ALL matching results)
  // ────────────────────────────────────────────────────────────────────────────

  Future<List<MovieModel>> searchMovies(String query) async {
    final response = await _apiClient.searchMovies(query);
    return response.movies;
  }

  Future<List<MovieModel>> getMoviesByGenre(String genre) async {
    final response = await _apiClient.getMoviesByGenre(genre);
    return response.movies;
  }

  Future<List<MovieModel>> getMoviesByYear(int year) async {
    final response = await _apiClient.getMoviesByYear(year);
    return response.movies;
  }

  Future<List<MovieModel>> getMoviesByCast(String castName) async {
    final response = await _apiClient.getMoviesByCast(castName);
    return response.movies;
  }

  // ────────────────────────────────────────────────────────────────────────────
  // 📊 METADATA EXTRACTION (uses cached local data for performance)
  // ────────────────────────────────────────────────────────────────────────────

  /// Get all unique genres - uses local cache if available
  Future<List<String>> getAllGenres() async {
    final movies = await getAllMovies();
    return movies.map((m) => m.genre).toSet().toList()..sort();
  }

  /// Get all unique actors - uses local cache if available
  Future<List<String>> getAllActors() async {
    final movies = await getAllMovies();
    final allCast = movies.expand((m) => m.cast).toSet().toList();
    allCast.sort();
    return allCast;
  }

  /// Get all unique years sorted newest first
  Future<List<int>> getAllYears() async {
    final movies = await getAllMovies();
    return movies.map((m) => m.year).toSet().toList()
      ..sort((a, b) => b.compareTo(a));
  }

  /// Get similar movies based on genre and cast
  Future<List<MovieModel>> getSimilarMovies(String movieId) async {
    final movie = await getMovieById(movieId);
    final allMovies = await getAllMovies();

    // Score each movie for similarity
    final scoredMovies = <MovieModel, double>{};

    for (final candidate in allMovies) {
      if (candidate.id == movieId) continue;

      double score = 0.0;

      // Same genre = high score
      if (candidate.genre == movie.genre) {
        score += 0.6;
      }

      // Shared cast members
      final sharedCast = candidate.cast
          .where((c) => movie.cast.contains(c))
          .length;
      score += (sharedCast / movie.cast.length).clamp(0.0, 0.3);

      // Close release year
      final yearDiff = (candidate.year - movie.year).abs();
      if (yearDiff <= 2) score += 0.1;
      else if (yearDiff <= 5) score += 0.05;

      scoredMovies[candidate] = score;
    }

    // Sort by score and take top 6
    final sorted = scoredMovies.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return sorted.take(6).map((e) => e.key).toList();
  }
}