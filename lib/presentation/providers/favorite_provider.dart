import 'dart:async';
import 'package:flutter/material.dart';
import 'package:movie_hub/data/services/movie_feedback_service.dart';
import 'package:movie_hub/data/services/local_storage_service.dart';

class FavoriteProvider extends ChangeNotifier {
  List<String> _favorites = [];
  List<String> _watchlist = [];

  FavoriteProvider() {
    _loadData();
  }

  List<String> get favorites => _favorites;
  List<String> get watchlist => _watchlist;

  void _loadData() {
    _favorites = LocalStorageService.getFavorites();
    _watchlist = LocalStorageService.getWatchlist();
    notifyListeners();
    _syncFavorites();
  }

  void _syncFavorites() {
    unawaited(MovieFeedbackService.syncFavorites(List<String>.of(_favorites))
        .catchError((Object _) {}));
  }

  bool isFavorite(String movieId) => _favorites.contains(movieId);
  bool isInWatchlist(String movieId) => _watchlist.contains(movieId);

  Future<void> toggleFavorite(String movieId) async {
    if (_favorites.contains(movieId)) {
      _favorites.remove(movieId);
    } else {
      _favorites.add(movieId);
    }
    await LocalStorageService.setFavorites(_favorites);
    notifyListeners();
    _syncFavorites();
  }

  Future<void> toggleWatchlist(String movieId) async {
    if (_watchlist.contains(movieId)) {
      _watchlist.remove(movieId);
    } else {
      _watchlist.add(movieId);
    }
    await LocalStorageService.setWatchlist(_watchlist);
    notifyListeners();
  }

  Future<void> clearFavorites() async {
    _favorites.clear();
    await LocalStorageService.setFavorites([]);
    notifyListeners();
    _syncFavorites();
  }

  Future<void> clearWatchlist() async {
    _watchlist.clear();
    await LocalStorageService.setWatchlist([]);
    notifyListeners();
  }

  Future<void> clearAll() async {
    _favorites.clear();
    _watchlist.clear();
    await LocalStorageService.setFavorites([]);
    await LocalStorageService.setWatchlist([]);
    notifyListeners();
    _syncFavorites();
  }
}
