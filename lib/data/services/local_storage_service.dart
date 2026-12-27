// lib/data/services/local_storage_service.dart
import 'dart:convert';
import 'dart:math';
import 'package:flutter/cupertino.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:movie_hub/data/models/watched_movie_model.dart';

class LocalStorageService {
  static late SharedPreferences _prefs;

  static Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
    if (!_prefs.containsKey('recommendation_user_seed')) {
      await _prefs.setInt(
          'recommendation_user_seed', Random.secure().nextInt(0x7fffffff));
    }
  }

  static int getRecommendationSeed() =>
      _prefs.getInt('recommendation_user_seed') ?? 0;

  // ── User Preferences ───────────────────────────────────────────────────────

  static Future<void> setFirstTimeUser(bool value) async {
    await _prefs.setBool('first_time_user', value);
  }

  static bool getFirstTimeUser() {
    return _prefs.getBool('first_time_user') ?? true;
  }

  static Future<void> setUserName(String name) async {
    await _prefs.setString('user_name', name);
  }

  static String getUserName() {
    return _prefs.getString('user_name') ?? 'Movie Lover';
  }

  // ── Theme ──────────────────────────────────────────────────────────────────

  static int? getThemeMode() => _prefs.getInt('theme_mode');

  static Future<void> setThemeMode(int mode) async {
    await _prefs.setInt('theme_mode', mode);
  }

  // ── Selected Genres ────────────────────────────────────────────────────────
  // ✅ setSelectedGenres also bumps the recommendation version so that
  // MovieProvider detects the change and rebuilds immediately, even within
  // the same 12-hour seed window.

  static Future<void> setSelectedGenres(List<String> genres) async {
    await _prefs.setStringList('selected_genres', genres);
    await bumpRecommendationVersion();
  }

  static List<String> getSelectedGenres() {
    return _prefs.getStringList('selected_genres') ?? [];
  }

  // ── Recommendation version counter ────────────────────────────────────────
  // Incremented every time onboarding genres or preferences change.
  // MovieProvider compares its cached version to this to detect staleness
  // without having to compare the full genre list.

  static int getRecommendationVersion() {
    return _prefs.getInt('recommendation_seed_version') ?? 0;
  }

  static Future<void> bumpRecommendationVersion() async {
    final current = getRecommendationVersion();
    await _prefs.setInt('recommendation_seed_version', current + 1);
    debugPrint('🔢 Recommendation version bumped → ${current + 1}');
  }

  // ── Favorites ──────────────────────────────────────────────────────────────

  static Future<void> setFavorites(List<String> movieIds) async {
    await _prefs.setStringList('favorites', movieIds);
  }

  static List<String> getFavorites() {
    return _prefs.getStringList('favorites') ?? [];
  }

  // ── Watchlist ──────────────────────────────────────────────────────────────

  static Future<void> setWatchlist(List<String> movieIds) async {
    await _prefs.setStringList('watchlist', movieIds);
  }

  static List<String> getWatchlist() {
    return _prefs.getStringList('watchlist') ?? [];
  }

  // ── Onboarding ─────────────────────────────────────────────────────────────

  static Future<void> setOnboardingComplete(bool value) async {
    await _prefs.setBool('onboarding_complete', value);
  }

  static bool getOnboardingComplete() {
    return _prefs.getBool('onboarding_complete') ?? false;
  }

  // ── Watched Movies ─────────────────────────────────────────────────────────

  static Future<void> addWatchedMovie(WatchedMovieModel watchedMovie) async {
    final watchedMovies = getWatchedMovies();
    watchedMovies.removeWhere((m) => m.movieId == watchedMovie.movieId);
    watchedMovies.add(watchedMovie);

    if (watchedMovies.length > 50) {
      watchedMovies.sort((a, b) => b.watchedAt.compareTo(a.watchedAt));
      watchedMovies.removeRange(50, watchedMovies.length);
    }

    final jsonList = watchedMovies.map((m) => jsonEncode(m.toJson())).toList();
    await _prefs.setStringList('watched_movies', jsonList);
  }

  static List<WatchedMovieModel> getWatchedMovies() {
    final jsonList = _prefs.getStringList('watched_movies') ?? [];
    return jsonList
        .map((json) => WatchedMovieModel.fromJson(jsonDecode(json)))
        .toList();
  }

  static bool isMovieWatched(String movieId) {
    return getWatchedMovies().any((m) => m.movieId == movieId);
  }

  static Duration getTotalWatchTime(String movieId) {
    final watched = getWatchedMovies().firstWhere(
      (m) => m.movieId == movieId,
      orElse: () => WatchedMovieModel(
        movieId: movieId,
        watchedAt: DateTime.now(),
        watchDuration: Duration.zero,
        completionPercentage: 0.0,
      ),
    );
    return watched.watchDuration;
  }

  // ── User Ratings ───────────────────────────────────────────────────────────

  static Future<void> setUserRating(String movieId, int rating) async {
    final ratings = getUserRatings();
    ratings[movieId] = rating;
    await _prefs.setString('user_ratings', jsonEncode(ratings));
    debugPrint('💾 Saved rating: $movieId = $rating stars');
  }

  static Map<String, int> getUserRatings() {
    final jsonString = _prefs.getString('user_ratings');
    if (jsonString == null || jsonString.isEmpty) return {};
    try {
      final Map<String, dynamic> decoded = jsonDecode(jsonString);
      return decoded.map((key, value) => MapEntry(key, value as int));
    } catch (e) {
      debugPrint('❌ Error parsing user ratings: $e');
      return {};
    }
  }

  static int getTotalRatingsCount() => getUserRatings().length;

  static double getAverageUserRating() {
    final ratings = getUserRatings();
    if (ratings.isEmpty) return 0.0;
    final sum = ratings.values.reduce((a, b) => a + b);
    return sum / ratings.length;
  }

  // ── Streak tracking ────────────────────────────────────────────────────────

  static Future<void> updateLastWatchDate(DateTime date) async {
    await _prefs.setString('last_watch_date', date.toIso8601String());
  }

  static DateTime? getLastWatchDate() {
    final dateStr = _prefs.getString('last_watch_date');
    if (dateStr == null) return null;
    return DateTime.parse(dateStr);
  }

  static Future<void> setCurrentStreak(int streak) async {
    await _prefs.setInt('current_streak', streak);
  }

  static int getCurrentStreak() => _prefs.getInt('current_streak') ?? 0;

  static Future<void> setLongestStreak(int streak) async {
    await _prefs.setInt('longest_streak', streak);
  }

  static int getLongestStreak() => _prefs.getInt('longest_streak') ?? 0;

  // ── Watch time by day ──────────────────────────────────────────────────────

  static Future<void> addWatchTimeForDay(
      DateTime date, Duration duration) async {
    final key = 'watch_${date.year}_${date.month}_${date.day}';
    final current = _prefs.getInt(key) ?? 0;
    await _prefs.setInt(key, current + duration.inMinutes);
  }

  static Map<String, int> getWatchTimeLast7Days() {
    final result = <String, int>{};
    final now = DateTime.now();
    for (int i = 6; i >= 0; i--) {
      final date = now.subtract(Duration(days: i));
      final key = 'watch_${date.year}_${date.month}_${date.day}';
      result[_getDayName(date.weekday)] = _prefs.getInt(key) ?? 0;
    }
    return result;
  }

  static Map<String, int> getWatchTimeLast6Months() {
    final result = <String, int>{};
    final now = DateTime.now();
    for (int i = 5; i >= 0; i--) {
      final date = DateTime(now.year, now.month - i, 1);
      final monthName = _getMonthName(date.month);
      var total = 0;
      for (int d = 1; d <= DateTime(date.year, date.month + 1, 0).day; d++) {
        final key = 'watch_${date.year}_${date.month}_$d';
        total += _prefs.getInt(key) ?? 0;
      }
      result[monthName] = total ~/ 60;
    }
    return result;
  }

  static String _getDayName(int weekday) {
    const days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    return days[weekday - 1];
  }

  static String _getMonthName(int month) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec'
    ];
    return months[month - 1];
  }

  // ── Achievements ───────────────────────────────────────────────────────────

  static Future<void> saveAchievements(
      List<Map<String, dynamic>> achievements) async {
    await _prefs.setString('achievements', jsonEncode(achievements));
  }

  static List<Map<String, dynamic>> getAchievements() {
    final jsonString = _prefs.getString('achievements');
    if (jsonString == null) return [];
    return List<Map<String, dynamic>>.from(jsonDecode(jsonString));
  }

  // ── Weekly Goal ────────────────────────────────────────────────────────────

  static Future<void> setWeeklyGoal(int goal) async {
    await _prefs.setInt('weekly_goal', goal);
  }

  static int getWeeklyGoal() => _prefs.getInt('weekly_goal') ?? 5;

  static int getWeeklyProgress() {
    final now = DateTime.now();
    final weekStart = now.subtract(Duration(days: now.weekday - 1));
    var total = 0;
    for (int i = 0; i < 7; i++) {
      final date = weekStart.add(Duration(days: i));
      final key = 'watch_${date.year}_${date.month}_${date.day}';
      final minutes = _prefs.getInt(key) ?? 0;
      if (minutes >= 30) total++;
    }
    return total;
  }

  static Future<void> clearWatchedMovies() async {
    await _prefs.remove('watched_movies');
  }

  static Future<void> clearAllData() async {
    await _prefs.clear();
    debugPrint('🗑️ All app data cleared');
  }
}
