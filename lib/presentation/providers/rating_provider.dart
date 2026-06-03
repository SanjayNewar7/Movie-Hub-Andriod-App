import 'package:flutter/material.dart';
import 'package:movie_hub/core/network/api_client.dart';
import 'package:movie_hub/data/models/rating_model.dart';
import 'package:movie_hub/data/services/local_storage_service.dart';

class RatingProvider extends ChangeNotifier {
  final ApiClient _apiClient;
  final Map<String, RatingModel> _ratingCache = {};
  final Map<String, int> _userRatings = {};
  bool _isLoading = false;
  String? _error;

  RatingProvider({ApiClient? apiClient}) : _apiClient = apiClient ?? ApiClient() {
    _loadUserRatings();
  }

  bool get isLoading => _isLoading;
  String? get error => _error;

  void _loadUserRatings() {
    final saved = LocalStorageService.getUserRatings();
    _userRatings.addAll(saved);
    debugPrint('📊 Loaded user ratings: ${_userRatings.length}');
  }

  int? getUserRating(String movieId) {
    return _userRatings[movieId];
  }

  // NEW: Get all user ratings
  Map<String, int> get allUserRatings => Map.unmodifiable(_userRatings);

  // NEW: Get total ratings count
  int get totalRatingsGiven => _userRatings.length;

  // NEW: Get average rating given by user
  double get averageRatingGiven {
    if (_userRatings.isEmpty) return 0.0;
    final sum = _userRatings.values.reduce((a, b) => a + b);
    return sum / _userRatings.length;
  }

  // NEW: Get ratings breakdown
  Map<int, int> get ratingsBreakdown {
    final breakdown = <int, int>{1: 0, 2: 0, 3: 0, 4: 0, 5: 0};
    for (var rating in _userRatings.values) {
      breakdown[rating] = (breakdown[rating] ?? 0) + 1;
    }
    return breakdown;
  }

  RatingModel? getCachedRating(String movieId) {
    return _ratingCache[movieId];
  }

  Future<RatingModel> fetchRating(String movieId) async {
    if (_ratingCache.containsKey(movieId)) {
      return _ratingCache[movieId]!;
    }

    _setLoading(true);
    _error = null;

    try {
      final rating = await _apiClient.getRating(movieId);
      _ratingCache[movieId] = rating;
      return rating;
    } catch (e) {
      _error = e.toString();
      return RatingModel(
        movieId: movieId,
        averageRating: 0.0,
        totalRatings: 0,
        breakdown: {},
      );
    } finally {
      _setLoading(false);
      notifyListeners();
    }
  }

  Future<bool> submitRating({
    required String movieId,
    required int rating,
  }) async {
    if (rating < 1 || rating > 5) {
      _error = 'Rating must be between 1 and 5';
      notifyListeners();
      return false;
    }

    _setLoading(true);
    _error = null;

    try {
      final response = await _apiClient.submitRating(
        movieId: movieId,
        rating: rating,
      );

      if (response.success) {
        _userRatings[movieId] = rating;
        await LocalStorageService.setUserRating(movieId, rating);

        if (response.rating != null) {
          _ratingCache[movieId] = response.rating!;
        } else {
          _ratingCache.remove(movieId);
          await fetchRating(movieId);
        }

        debugPrint('📊 Rating submitted: $movieId = $rating stars');
        notifyListeners();
        return true;
      }

      _error = response.message ?? 'Failed to submit rating';
      notifyListeners();
      return false;
    } catch (e) {
      _error = e.toString();
      notifyListeners();
      return false;
    } finally {
      _setLoading(false);
    }
  }

  void clearCache() {
    _ratingCache.clear();
    notifyListeners();
  }

  void _setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }
}