import 'package:flutter/material.dart';
import 'package:movie_hub/data/models/user_stats_model.dart';
import 'package:movie_hub/data/services/local_storage_service.dart';
import 'package:movie_hub/presentation/providers/movie_provider.dart';
import 'package:movie_hub/presentation/providers/favorite_provider.dart';
import 'package:movie_hub/presentation/providers/watched_movie_provider.dart';
import 'package:movie_hub/presentation/providers/rating_provider.dart';

class StatsProvider extends ChangeNotifier {
  UserStatsModel _stats = UserStatsModel.empty();
  bool _isLoading = false;

  UserStatsModel get stats => _stats;
  bool get isLoading => _isLoading;

  void refreshStats({
    required MovieProvider movieProvider,
    required FavoriteProvider favoriteProvider,
    required WatchedMovieProvider watchedProvider,
    required RatingProvider ratingProvider,
  }) {
    _isLoading = true;
    notifyListeners();

    try {
      _calculateStats(
        movieProvider: movieProvider,
        favoriteProvider: favoriteProvider,
        watchedProvider: watchedProvider,
        ratingProvider: ratingProvider,
      );
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void _calculateStats({
    required MovieProvider movieProvider,
    required FavoriteProvider favoriteProvider,
    required WatchedMovieProvider watchedProvider,
    required RatingProvider ratingProvider,
  }) {
    final watchedMovies = watchedProvider.watchedMovies;
    final favorites = favoriteProvider.favorites;
    final watchlist = favoriteProvider.watchlist;

    // Total watch time
    Duration totalWatchTime = Duration.zero;
    for (var movie in watchedMovies) {
      totalWatchTime += movie.watchDuration;
    }

    // Genre breakdown
    final genreBreakdown = <String, int>{};
    for (var watched in watchedMovies) {
      try {
        final movie = movieProvider.allMovies.firstWhere((m) => m.id == watched.movieId);
        genreBreakdown[movie.genre] = (genreBreakdown[movie.genre] ?? 0) + 1;
      } catch (e) {
        // Movie not found
      }
    }

    // FIXED: Get ratings data directly from RatingProvider
    final totalRatingsGiven = ratingProvider.totalRatingsGiven;
    final averageRatingGiven = ratingProvider.averageRatingGiven;
    final ratingsBreakdown = ratingProvider.ratingsBreakdown;

    debugPrint('📊 Stats: totalRatings=$totalRatingsGiven, avgRating=$averageRatingGiven');

    // Watch time by day and month
    final watchTimeByDay = LocalStorageService.getWatchTimeLast7Days();
    final watchTimeByMonth = LocalStorageService.getWatchTimeLast6Months();

    // Achievements
    final achievements = _calculateAchievements(
      totalMoviesWatched: watchedMovies.length,
      totalWatchHours: totalWatchTime.inHours,
      genreBreakdown: genreBreakdown,
      favoritesCount: favorites.length,
      ratingsCount: totalRatingsGiven,
    );

    _stats = UserStatsModel(
      totalMoviesWatched: watchedMovies.length,
      totalWatchTime: totalWatchTime,
      totalFavorites: favorites.length,
      totalWatchlist: watchlist.length,
      totalRatingsGiven: totalRatingsGiven,
      averageRatingGiven: averageRatingGiven,
      currentStreak: LocalStorageService.getCurrentStreak(),
      longestStreak: LocalStorageService.getLongestStreak(),
      lastWatchDate: LocalStorageService.getLastWatchDate() ?? DateTime.now(),
      genreBreakdown: genreBreakdown,
      ratingsBreakdown: ratingsBreakdown,
      watchTimeByDay: watchTimeByDay,
      watchTimeByMonth: watchTimeByMonth,
      achievements: achievements,
      weeklyGoal: LocalStorageService.getWeeklyGoal(),
      weeklyProgress: LocalStorageService.getWeeklyProgress(),
    );
  }

  List<Achievement> _calculateAchievements({
    required int totalMoviesWatched,
    required int totalWatchHours,
    required Map<String, int> genreBreakdown,
    required int favoritesCount,
    required int ratingsCount,
  }) {
    final achievements = <Achievement>[];

    // Movie Watcher Achievements
    achievements.add(Achievement(
      id: 'movie_1',
      title: 'Movie Novice',
      description: 'Watch your first movie',
      icon: '🎬',
      isUnlocked: totalMoviesWatched >= 1,
      progress: totalMoviesWatched.clamp(0, 1),
      target: 1,
    ));

    achievements.add(Achievement(
      id: 'movie_5',
      title: 'Movie Fan',
      description: 'Watch 5 movies',
      icon: '🎬',
      isUnlocked: totalMoviesWatched >= 5,
      progress: totalMoviesWatched.clamp(0, 5),
      target: 5,
    ));

    achievements.add(Achievement(
      id: 'movie_10',
      title: 'Movie Enthusiast',
      description: 'Watch 10 movies',
      icon: '🎬',
      isUnlocked: totalMoviesWatched >= 10,
      progress: totalMoviesWatched.clamp(0, 10),
      target: 10,
    ));

    achievements.add(Achievement(
      id: 'movie_25',
      title: 'Cinephile',
      description: 'Watch 25 movies',
      icon: '🎬',
      isUnlocked: totalMoviesWatched >= 25,
      progress: totalMoviesWatched.clamp(0, 25),
      target: 25,
    ));

    achievements.add(Achievement(
      id: 'movie_50',
      title: 'Movie Master',
      description: 'Watch 50 movies',
      icon: '🏆',
      isUnlocked: totalMoviesWatched >= 50,
      progress: totalMoviesWatched.clamp(0, 50),
      target: 50,
    ));

    // Watch Time Achievements
    achievements.add(Achievement(
      id: 'time_10',
      title: '10 Hours',
      description: 'Watch 10 hours of content',
      icon: '⏰',
      isUnlocked: totalWatchHours >= 10,
      progress: totalWatchHours.clamp(0, 10),
      target: 10,
    ));

    achievements.add(Achievement(
      id: 'time_50',
      title: '50 Hours',
      description: 'Watch 50 hours of content',
      icon: '⏰',
      isUnlocked: totalWatchHours >= 50,
      progress: totalWatchHours.clamp(0, 50),
      target: 50,
    ));

    achievements.add(Achievement(
      id: 'time_100',
      title: 'Century Club',
      description: 'Watch 100 hours of content',
      icon: '💯',
      isUnlocked: totalWatchHours >= 100,
      progress: totalWatchHours.clamp(0, 100),
      target: 100,
    ));

    // Genre Master Achievement
    final topGenre = genreBreakdown.entries.isNotEmpty
        ? genreBreakdown.entries.reduce((a, b) => a.value > b.value ? a : b)
        : null;

    if (topGenre != null && topGenre.value >= 5) {
      achievements.add(Achievement(
        id: 'genre_${topGenre.key}',
        title: '${topGenre.key} Expert',
        description: 'Watch 5 ${topGenre.key} movies',
        icon: _getGenreIcon(topGenre.key),
        isUnlocked: true,
        progress: topGenre.value,
        target: 5,
      ));
    }

    // Favorite Collector
    achievements.add(Achievement(
      id: 'fav_10',
      title: 'Favorite Collector',
      description: 'Add 10 movies to favorites',
      icon: '❤️',
      isUnlocked: favoritesCount >= 10,
      progress: favoritesCount.clamp(0, 10),
      target: 10,
    ));

    // Rating Critic - FIXED: Now uses ratingsCount
    achievements.add(Achievement(
      id: 'rating_1',
      title: 'First Rating',
      description: 'Rate your first movie',
      icon: '⭐',
      isUnlocked: ratingsCount >= 1,
      progress: ratingsCount.clamp(0, 1),
      target: 1,
    ));

    achievements.add(Achievement(
      id: 'rating_5',
      title: 'Rating Rookie',
      description: 'Rate 5 movies',
      icon: '⭐',
      isUnlocked: ratingsCount >= 5,
      progress: ratingsCount.clamp(0, 5),
      target: 5,
    ));

    achievements.add(Achievement(
      id: 'rating_10',
      title: 'Movie Critic',
      description: 'Rate 10 movies',
      icon: '⭐',
      isUnlocked: ratingsCount >= 10,
      progress: ratingsCount.clamp(0, 10),
      target: 10,
    ));

    achievements.add(Achievement(
      id: 'rating_20',
      title: 'Top Critic',
      description: 'Rate 20 movies',
      icon: '🏅',
      isUnlocked: ratingsCount >= 20,
      progress: ratingsCount.clamp(0, 20),
      target: 20,
    ));

    return achievements;
  }

  String _getGenreIcon(String genre) {
    switch (genre.toLowerCase()) {
      case 'action': return '💥';
      case 'comedy': return '😂';
      case 'drama': return '🎭';
      case 'horror': return '👻';
      case 'sci-fi': return '🚀';
      case 'romance': return '💕';
      case 'thriller': return '🔪';
      case 'animation': return '🎨';
      default: return '🎬';
    }
  }

  Future<void> updateWeeklyGoal(int goal) async {
    await LocalStorageService.setWeeklyGoal(goal);
    _stats = UserStatsModel(
      totalMoviesWatched: _stats.totalMoviesWatched,
      totalWatchTime: _stats.totalWatchTime,
      totalFavorites: _stats.totalFavorites,
      totalWatchlist: _stats.totalWatchlist,
      totalRatingsGiven: _stats.totalRatingsGiven,
      averageRatingGiven: _stats.averageRatingGiven,
      currentStreak: _stats.currentStreak,
      longestStreak: _stats.longestStreak,
      lastWatchDate: _stats.lastWatchDate,
      genreBreakdown: _stats.genreBreakdown,
      ratingsBreakdown: _stats.ratingsBreakdown,
      watchTimeByDay: _stats.watchTimeByDay,
      watchTimeByMonth: _stats.watchTimeByMonth,
      achievements: _stats.achievements,
      weeklyGoal: goal,
      weeklyProgress: _stats.weeklyProgress,
    );
    notifyListeners();
  }
}