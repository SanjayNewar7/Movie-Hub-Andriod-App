import 'package:flutter/material.dart';
import 'package:movie_hub/data/models/watched_movie_model.dart';
import 'package:movie_hub/data/services/local_storage_service.dart';

class WatchedMovieProvider extends ChangeNotifier {
  List<WatchedMovieModel> _watchedMovies = [];
  static const Duration _minimumWatchTime = Duration(hours: 1); // 60 minutes

  WatchedMovieProvider() {
    _loadWatchedMovies();
  }

  List<WatchedMovieModel> get watchedMovies => _watchedMovies;
  List<String> get watchedMovieIds => _watchedMovies.map((m) => m.movieId).toList();

  void _loadWatchedMovies() {
    _watchedMovies = LocalStorageService.getWatchedMovies();
    notifyListeners();
  }

  bool isWatched(String movieId) {
    return _watchedMovies.any((m) => m.movieId == movieId);
  }

  Duration getWatchTimeForMovie(String movieId) {
    final movie = _watchedMovies.firstWhere(
          (m) => m.movieId == movieId,
      orElse: () => WatchedMovieModel(
        movieId: movieId,
        watchedAt: DateTime.now(),
        watchDuration: Duration.zero,
        completionPercentage: 0.0,
      ),
    );
    return movie.watchDuration;
  }

  Future<void> addOrUpdateWatchedMovie({
    required String movieId,
    required Duration watchDuration,
    Duration? totalDuration,
  }) async {
    final completionPercentage = totalDuration != null && totalDuration > Duration.zero
        ? (watchDuration.inSeconds / totalDuration.inSeconds).clamp(0.0, 1.0)
        : 0.0;

    // Only mark as watched if watched for at least 60 minutes OR 50% of the movie
    final shouldMarkAsWatched = watchDuration >= _minimumWatchTime || completionPercentage >= 0.5;

    if (!shouldMarkAsWatched) {
      debugPrint('⏱️ Watch time insufficient: ${watchDuration.inMinutes} minutes (need ${_minimumWatchTime.inMinutes} minutes)');
      return;
    }

    final watchedMovie = WatchedMovieModel(
      movieId: movieId,
      watchedAt: DateTime.now(),
      watchDuration: watchDuration,
      completionPercentage: completionPercentage,
    );

    await LocalStorageService.addWatchedMovie(watchedMovie);
    _loadWatchedMovies();

    debugPrint('✅ Movie added to watch history: $movieId (${watchDuration.inMinutes} minutes)');

    notifyListeners();
  }

  // Get favorite genres based on watched movies
  List<String> getFavoriteGenresFromWatchHistory(List<dynamic> allMovies) {
    final watchedIds = watchedMovieIds;
    if (watchedIds.isEmpty) return [];

    final watchedMoviesData = allMovies
        .where((movie) => watchedIds.contains(movie.id))
        .toList();

    final genreCount = <String, int>{};
    for (var movie in watchedMoviesData) {
      genreCount[movie.genre] = (genreCount[movie.genre] ?? 0) + 1;
    }

    final sortedGenres = genreCount.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    debugPrint('🎯 Favorite genres from watch history: ${sortedGenres.map((e) => e.key).take(5).toList()}');

    return sortedGenres.map((e) => e.key).take(5).toList();
  }

  // Get favorite actors from watch history
  List<String> getFavoriteActorsFromWatchHistory(List<dynamic> allMovies) {
    final watchedIds = watchedMovieIds;
    if (watchedIds.isEmpty) return [];

    final watchedMoviesData = allMovies
        .where((movie) => watchedIds.contains(movie.id))
        .toList();

    final actorCount = <String, int>{};
    for (var movie in watchedMoviesData) {
      for (var actor in movie.cast) {
        actorCount[actor] = (actorCount[actor] ?? 0) + 1;
      }
    }

    final sortedActors = actorCount.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    debugPrint('🎯 Favorite actors from watch history: ${sortedActors.map((e) => e.key).take(10).toList()}');

    return sortedActors.map((e) => e.key).take(10).toList();
  }

  // Get recently watched movies (last 5)
  List<String> getRecentlyWatchedMovieIds({int count = 5}) {
    final sorted = List<WatchedMovieModel>.from(_watchedMovies)
      ..sort((a, b) => b.watchedAt.compareTo(a.watchedAt));
    return sorted.take(count).map((m) => m.movieId).toList();
  }

  Future<void> clearWatchHistory() async {
    await LocalStorageService.clearWatchedMovies();
    _watchedMovies = [];
    notifyListeners();
    debugPrint('🗑️ Watch history cleared');
  }
}