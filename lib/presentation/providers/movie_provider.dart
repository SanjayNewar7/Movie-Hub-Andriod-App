import 'dart:math';
import 'package:flutter/material.dart';
import 'package:movie_hub/data/models/movie_model.dart';
import 'package:movie_hub/data/models/pagination_model.dart';
import 'package:movie_hub/data/models/watched_movie_model.dart';
import 'package:movie_hub/data/repositories/movie_repository.dart';
import 'package:movie_hub/data/services/local_storage_service.dart';
import 'package:movie_hub/data/services/movie_cache_service.dart';

// ─────────────────────────────────────────────────────────────────────────────
// THREE BUGS FIXED — all three chained together to freeze recommendations
// ─────────────────────────────────────────────────────────────────────────────
//
// BUG 1 — initialize() returns early when _isDataLoaded = true
// ─────────────────────────────────────────────────────────────
// Old code:
//   if (_isDataLoaded && !forceRefresh) return;   ← line 6 of old initialize()
//
// _isDataLoaded is set to true once on first load and never cleared.
// When the user closes and reopens the app (or navigates away and back),
// the screen calls initialize() again, hits this guard, and returns instantly
// without ever calling _buildAllSubLists() → _buildRecommendedMovies().
// The half-day seed check inside _buildRecommendedMovies never even runs.
//
// FIX: Replace the blunt _isDataLoaded guard with a seed-aware check.
// On every initialize(), compute the current half-day seed and compare it
// to _lastHalfDaySeed. If they differ, run _buildRecommendedMovies even
// when data is already loaded.
//
// BUG 2 — _isCacheFresh swallows the rotation window
// ──────────────────────────────────────────────────
// Old code:
//   if (!forceRefresh && _isCacheFresh && _isDataLoaded) return;
//   static const Duration _dataCacheTTL = Duration(minutes: 5);
//
// For the 5 minutes after any load, initialize() exits at the very first
// guard. If the half-day boundary happens to fall inside that window
// (unlikely, but possible at exactly 12:00 noon/midnight) the rotation
// is silently skipped.
//
// FIX: _isCacheFresh now only skips the *network fetch*, never the
// sublist/recommendation rebuild. The rebuild is seed-gated, so it's
// a no-op anyway when the seed hasn't changed — zero cost.
//
// BUG 3 — _lastHalfDaySeed persists across app lifecycles in-memory
// ──────────────────────────────────────────────────────────────────
// The ChangeNotifier lives for the lifetime of the app process. If the
// user:
//   1. Opens app at 9 AM  → recommendations built, _lastHalfDaySeed = AM_SEED
//   2. Minimises app
//   3. Opens app at 2 PM  → initialize() returns early (Bug 1)
//                         → _buildRecommendedMovies never runs (seed never checked)
//
// Even after fixing Bug 1, if somehow _buildRecommendedMovies IS reached,
// it correctly detects AM_SEED ≠ PM_SEED and rotates. So Bug 3 is only
// a problem in combination with Bug 1. Fixing Bug 1 fixes Bug 3 too.
//
// ROOT CAUSE SUMMARY
// The seed math (halfDaySeed) was always correct. The problem was that
// the code path containing the seed check was unreachable after first load
// because initialize() returned early before ever calling _buildAllSubLists.
// ─────────────────────────────────────────────────────────────────────────────

class MovieProvider extends ChangeNotifier {
  final MovieRepository _repository;
  final MovieCacheService _cacheService = MovieCacheService();

  List<MovieModel> _allMovies         = [];
  List<MovieModel> _randomAllMovies   = [];
  List<MovieModel> _trendingMovies    = [];
  List<MovieModel> _latestMovies      = [];
  List<MovieModel> _recommendedMovies = [];
  List<MovieModel> _searchResults     = [];
  List<String>     _genres            = [];
  List<String>     _actors            = [];
  List<int>        _years             = [];

  final Map<String, List<MovieModel>> _randomGenreCache = {};

  static const int _allMoviesPageSize = 24;
  List<MovieModel> _visibleAllMovies  = [];
  bool             _hasMoreAllMovies  = false;

  PaginationModel _lastPagination = PaginationModel.empty();

  bool    _isLoading      = false;
  bool    _isLoadingMore  = false;
  bool    _isInitializing = false;
  String? _error;
  bool    _isDataLoaded   = false;

  DateTime? _dataFetchedAt;
  // FIX 2: _dataCacheTTL only gates network re-fetch, not sublist rebuild
  static const Duration _dataCacheTTL = Duration(minutes: 5);

  bool _backgroundRefreshDone = false;

  // FIX 1+3: track the seed that was last used to build recommendations
  // so we can detect rotation need independently of _isDataLoaded
  int? _lastHalfDaySeed;
  int? _lastRecommendationVersion;
  int? _lastDaySeed; // for trending rotation check

  bool get _isNetworkFresh =>
      _dataFetchedAt != null &&
          DateTime.now().difference(_dataFetchedAt!) < _dataCacheTTL &&
          _allMovies.isNotEmpty;

  String? _selectedGenre;
  int?    _selectedYear;
  String  _searchQuery = '';

  final Map<String, List<MovieModel>> _similarMoviesCache     = {};
  final Map<String, DateTime>         _similarMoviesCacheTime = {};
  static const Duration _cacheDuration = Duration(minutes: 30);

  MovieProvider({MovieRepository? repository})
      : _repository = repository ?? MovieRepository();

  // ── Getters ────────────────────────────────────────────────────────────────
  List<MovieModel> get allMovies          => _allMovies;
  List<MovieModel> get randomAllMovies    => _randomAllMovies;
  List<MovieModel> get visibleAllMovies   => _visibleAllMovies;
  bool             get hasMoreAllMovies   => _hasMoreAllMovies;
  List<MovieModel> get trendingMovies     => _trendingMovies;
  List<MovieModel> get latestMovies       => _latestMovies;
  List<MovieModel> get recommendedMovies  => _recommendedMovies;
  List<MovieModel> get searchResults      => _searchResults;
  List<String>     get genres             => _genres;
  List<String>     get actors             => _actors;
  List<int>        get years              => _years;
  bool             get isLoading          => _isLoading;
  bool             get isLoadingMore      => _isLoadingMore;
  String?          get error              => _error;
  String?          get selectedGenre      => _selectedGenre;
  int?             get selectedYear       => _selectedYear;
  String           get searchQuery        => _searchQuery;
  bool             get isDataLoaded       => _isDataLoaded;
  PaginationModel  get lastPagination     => _lastPagination;

  Future<String> getCacheAge()  => _cacheService.getCacheAge();
  Future<double> getCacheSize() => _cacheService.getCacheSize();

  // ── SEED HELPERS ──────────────────────────────────────────────────────────

  /// Seed that changes once every 12 hours (AM / PM).
  /// 9 AM  → ...day*100 + 0
  /// 2 PM  → ...day*100 + 12
  static int _computeHalfDaySeed() {
    final now       = DateTime.now();
    final hourBlock = now.hour < 12 ? 0 : 12;
    return now.year * 1000000 + now.month * 10000 + now.day * 100 + hourBlock;
  }

  /// Seed that changes once per calendar day — used by Trending.
  static int _computeDaySeed() {
    final now = DateTime.now();
    return now.year * 10000 + now.month * 100 + now.day;
  }

  // ── INITIALIZE ────────────────────────────────────────────────────────────
  Future<void> initialize({bool forceRefresh = false}) async {
    // FIX 1: compute the current seeds FIRST so we can decide what needs work
    final currentHalfDaySeed = _computeHalfDaySeed();
    final currentDaySeed     = _computeDaySeed();
    final currentVersion     = LocalStorageService.getRecommendationVersion();

    final recommendationsStale = _lastHalfDaySeed   != currentHalfDaySeed
        || _recommendedMovies.isEmpty
        || _lastRecommendationVersion != currentVersion;

    final trendingStale = _lastDaySeed != currentDaySeed
        || _trendingMovies.isEmpty;

    // FIX 2: only skip entirely when network is fresh AND sublists are current
    // Previously: "if (_isDataLoaded && !forceRefresh) return" — too broad.
    // Now: skip only when nothing has changed at all.
    if (!forceRefresh && _isDataLoaded && !recommendationsStale && !trendingStale) {
      debugPrint('📦 Data + recommendations are current — skipping');
      return;
    }

    // If data is loaded and only the time-based sublists are stale,
    // just rebuild those in-place without re-fetching anything.
    if (!forceRefresh && _isDataLoaded && _allMovies.isNotEmpty
        && (recommendationsStale || trendingStale)) {
      debugPrint('🔄 Seed changed — rebuilding sublists only (no network call)');
      await Future.microtask(_buildAllSubLists);
      notifyListeners();
      return;
    }

    if (_isInitializing) {
      debugPrint('⏳ initialize() already running — skipping');
      return;
    }

    _isInitializing = true;
    _backgroundRefreshDone = false;

    try {
      final cachedMovies = await _cacheService.getCachedMovies();

      if (cachedMovies != null && cachedMovies.isNotEmpty && !forceRefresh) {
        debugPrint('⚡ PHASE 1: Loading ${cachedMovies.length} movies from DISK CACHE');
        _allMovies = cachedMovies;
        _deriveMetadata();
        await Future.microtask(_buildAllSubLists);
        _isDataLoaded  = true;
        _dataFetchedAt = DateTime.now();
        notifyListeners();
        debugPrint('✅ UI rendered from disk cache');
        _refreshInBackground(forceRefresh: forceRefresh);
      } else {
        debugPrint('🌐 No valid cache found, loading from network...');
        await _fetchFromNetwork(forceRefresh: forceRefresh);
      }
    } catch (e) {
      debugPrint('❌ Error initializing: $e');
      _error        = e.toString();
      _isDataLoaded = true;
      notifyListeners();
    } finally {
      _isInitializing = false;
    }
  }

  Future<void> _refreshInBackground({bool forceRefresh = false}) async {
    if (_backgroundRefreshDone) return;
    _backgroundRefreshDone = true;
    await Future.delayed(const Duration(milliseconds: 500));
    try {
      debugPrint('🔄 PHASE 2: Background refresh started');
      final freshMovies = await _repository.getAllMovies();
      final needsUpdate = freshMovies.length != _allMovies.length ||
          freshMovies.first.updatedAt != _allMovies.first.updatedAt ||
          freshMovies.first.title     != _allMovies.first.title;
      if (needsUpdate || forceRefresh) {
        debugPrint('📡 Network has new data — updating UI');
        _allMovies = freshMovies;
        await _cacheService.cacheMovies(_allMovies);
        _deriveMetadata();
        await Future.microtask(_buildAllSubLists);
        _dataFetchedAt = DateTime.now();
        notifyListeners();
        debugPrint('✅ Background refresh complete');
      } else {
        debugPrint('✓ Network data matches cache — no update needed');
      }
    } catch (e) {
      debugPrint('⚠️ Background refresh failed (using cached data): $e');
    }
  }

  Future<void> _fetchFromNetwork({bool forceRefresh = false}) async {
    _setLoading(true);
    try {
      _allMovies = await _repository.getAllMovies();
      debugPrint('✅ Loaded ${_allMovies.length} movies from NETWORK');
      await _cacheService.cacheMovies(_allMovies);
      _deriveMetadata();
      await Future.microtask(_buildAllSubLists);
      _error         = null;
      _isDataLoaded  = true;
      _dataFetchedAt = DateTime.now();
    } catch (e) {
      _error = e.toString();
      debugPrint('❌ Network fetch failed: $e');
      final cachedMovies = await _cacheService.getCachedMovies();
      if (cachedMovies != null && cachedMovies.isNotEmpty) {
        debugPrint('🔄 Falling back to expired cache');
        _allMovies = cachedMovies;
        _deriveMetadata();
        await Future.microtask(_buildAllSubLists);
        _isDataLoaded  = true;
        _dataFetchedAt = DateTime.now();
      }
    } finally {
      _setLoading(false);
    }
  }

  Future<void> refreshAllData() async {
    debugPrint('🔄 Force refresh requested');
    _isDataLoaded          = false;
    _dataFetchedAt         = null;
    _backgroundRefreshDone = false;
    // FIX: also clear the seed cache so sublists always rebuild on force refresh
    _lastHalfDaySeed           = null;
    _lastDaySeed               = null;
    _lastRecommendationVersion = null;
    await initialize(forceRefresh: true);
  }

  // ── SUB-LIST BUILDER ───────────────────────────────────────────────────────
  void _buildAllSubLists() {
    if (_allMovies.isEmpty) return;

    final userSelectedGenres = LocalStorageService.getSelectedGenres();
    final favoriteIds        = LocalStorageService.getFavorites();
    final watchlistIds       = LocalStorageService.getWatchlist();
    final watchedMovies      = LocalStorageService.getWatchedMovies();
    final currentVersion     = LocalStorageService.getRecommendationVersion();

    debugPrint('🎯 Building sublists from ${_allMovies.length} movies');

    _buildRandomAllMovies();
    _buildTrendingMovies();
    _buildLatestMovies();
    _buildRecommendedMovies(
      userSelectedGenres: userSelectedGenres,
      favoriteIds:        favoriteIds,
      watchlistIds:       watchlistIds,
      watchedMovies:      watchedMovies,
      currentVersion:     currentVersion,
    );
    _rebuildGenreCache();
    _similarMoviesCache.clear();
    _similarMoviesCacheTime.clear();
  }

  // ── RANDOM ALL ─────────────────────────────────────────────────────────────
  void _buildRandomAllMovies() {
    _randomAllMovies  = List<MovieModel>.from(_allMovies)..shuffle(Random());
    _visibleAllMovies = _randomAllMovies.take(_allMoviesPageSize).toList();
    _hasMoreAllMovies = _randomAllMovies.length > _allMoviesPageSize;
  }

  // ── TRENDING ───────────────────────────────────────────────────────────────
  void _buildTrendingMovies() {
    final daySeed   = _computeDaySeed();
    _lastDaySeed    = daySeed;
    _trendingMovies = (List<MovieModel>.from(_allMovies)..shuffle(Random(daySeed)))
        .take(10)
        .toList();
  }

  // ── LATEST ─────────────────────────────────────────────────────────────────
  void _buildLatestMovies() {
    _latestMovies = (List<MovieModel>.from(_allMovies)
      ..sort((a, b) {
        final yc = b.year.compareTo(a.year);
        return yc != 0 ? yc : b.createdAt.compareTo(a.createdAt);
      }))
        .take(10)
        .toList();
  }

  // ── RECOMMENDATIONS ────────────────────────────────────────────────────────
  void _buildRecommendedMovies({
    required List<String> userSelectedGenres,
    required List<String> favoriteIds,
    required List<String> watchlistIds,
    required List<WatchedMovieModel> watchedMovies,
    required int currentVersion,
  }) {
    final halfDaySeed = _computeHalfDaySeed();

    // FIX 1: this check is now actually reachable on every initialize() call
    // because we no longer exit early when _isDataLoaded = true
    final shouldRotate = _lastHalfDaySeed        != halfDaySeed
        || _recommendedMovies.isEmpty
        || _lastRecommendationVersion != currentVersion;

    if (!shouldRotate) {
      debugPrint('📦 Recommendations current (seed=$halfDaySeed) — skipping rebuild');
      return;
    }

    debugPrint('🔀 Rotating recommendations (seed=$halfDaySeed, was=$_lastHalfDaySeed)');
    _lastHalfDaySeed           = halfDaySeed;
    _lastRecommendationVersion = currentVersion;

    final random = Random(halfDaySeed);

    final movieById = <String, MovieModel>{
      for (final m in _allMovies) m.id: m
    };

    final watchedGenreCount   = <String, int>{};
    final favoriteGenreCount  = <String, int>{};
    final watchlistGenreCount = <String, int>{};
    final favoriteActors      = <String, int>{};

    for (final w in watchedMovies) {
      final m = movieById[w.movieId];
      if (m == null) continue;
      watchedGenreCount[m.genre] = (watchedGenreCount[m.genre] ?? 0) + 1;
      for (final a in m.cast) favoriteActors[a] = (favoriteActors[a] ?? 0) + 1;
    }
    for (final id in favoriteIds) {
      final m = movieById[id];
      if (m == null) continue;
      favoriteGenreCount[m.genre] = (favoriteGenreCount[m.genre] ?? 0) + 1;
      for (final a in m.cast) favoriteActors[a] = (favoriteActors[a] ?? 0) + 1;
    }
    for (final id in watchlistIds) {
      final m = movieById[id];
      if (m == null) continue;
      watchlistGenreCount[m.genre] = (watchlistGenreCount[m.genre] ?? 0) + 1;
    }

    final priorityGenres = <String>[...userSelectedGenres];

    final engagementScore = <String, int>{};
    for (final e in favoriteGenreCount.entries) {
      engagementScore[e.key] = (engagementScore[e.key] ?? 0) + e.value * 3;
    }
    for (final e in watchlistGenreCount.entries) {
      engagementScore[e.key] = (engagementScore[e.key] ?? 0) + e.value * 2;
    }
    for (final e in watchedGenreCount.entries) {
      engagementScore[e.key] = (engagementScore[e.key] ?? 0) + e.value;
    }
    final sortedEngagement = engagementScore.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    for (final e in sortedEngagement) {
      if (!priorityGenres.contains(e.key)) priorityGenres.add(e.key);
    }
    for (final m in _allMovies) {
      if (!priorityGenres.contains(m.genre)) priorityGenres.add(m.genre);
    }

    final topActorNames = (favoriteActors.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value)))
        .take(10)
        .map((e) => e.key)
        .toSet();

    final recentWatched = (watchedMovies.toList()
      ..sort((a, b) => b.watchedAt.compareTo(a.watchedAt)))
        .take(3)
        .map((w) => movieById[w.movieId])
        .whereType<MovieModel>()
        .toList();

    final favMovies = favoriteIds
        .take(5)
        .map((id) => movieById[id])
        .whereType<MovieModel>()
        .toList();

    final watchedSet       = watchedMovies.map((w) => w.movieId).toSet();
    final favoriteSet      = favoriteIds.toSet();
    final watchlistSet     = watchlistIds.toSet();
    final selectedGenreSet = userSelectedGenres.map((g) => g.toLowerCase()).toSet();

    final scores = <MovieModel, double>{};

    for (final movie in _allMovies) {
      double score        = 0.0;
      final isFavorited   = favoriteSet.contains(movie.id);
      final isInWatchlist = watchlistSet.contains(movie.id);
      final isWatched     = watchedSet.contains(movie.id);
      final genreLower    = movie.genre.toLowerCase();

      if (selectedGenreSet.isNotEmpty && selectedGenreSet.contains(genreLower)) {
        final idx = userSelectedGenres
            .indexWhere((g) => g.toLowerCase() == genreLower);
        final posBonus =
        idx >= 0 ? (1.0 - idx * 0.1).clamp(0.0, 1.0) * 0.10 : 0.0;
        score += 0.30 + posBonus;
      }

      final gi =
      priorityGenres.indexWhere((g) => g.toLowerCase() == genreLower);
      if (gi >= 0) score += (1.0 - gi * 0.04).clamp(0.15, 1.0) * 0.35;

      if (topActorNames.isNotEmpty && movie.cast.isNotEmpty) {
        final matches = movie.cast.where(topActorNames.contains).length;
        if (matches > 0) {
          score += (matches / movie.cast.length).clamp(0.0, 1.0) * 0.20;
        }
      }

      if (favMovies.isNotEmpty && !isFavorited) {
        double maxSim = 0.0;
        for (final fav in favMovies) {
          final s = _simScore(fav, movie);
          if (s > maxSim) maxSim = s;
        }
        score += maxSim * 0.15;
      }

      if (recentWatched.isNotEmpty && !isWatched) {
        double maxSim = 0.0;
        for (final w in recentWatched) {
          final s = _simScore(w, movie);
          if (s > maxSim) maxSim = s;
        }
        score += maxSim * 0.10;
      }

      final ys = movie.year >= 2024 ? 1.0
          : movie.year >= 2022      ? 0.85
          : movie.year >= 2020      ? 0.70
          : movie.year >= 2015      ? 0.45
          : 0.2;
      score += ys * 0.08;

      if (!isWatched)    score += 0.07;
      if (isInWatchlist) score += 0.05;

      scores[movie] = score;
    }

    final sorted     = scores.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final candidates = sorted
        .take(selectedGenreSet.isNotEmpty ? 40 : 25)
        .map((e) => e.key)
        .toList();

    final selected   = <MovieModel>[];
    final genreCount = <String, int>{};

    int capFor(String genre) {
      if (selectedGenreSet.isEmpty) return selected.length < 8 ? 2 : 3;
      return selectedGenreSet.contains(genre.toLowerCase()) ? 3 : 1;
    }

    for (final m in candidates) {
      if (selected.length >= 10) break;
      final gc = genreCount[m.genre] ?? 0;
      if (gc < capFor(m.genre)) {
        selected.add(m);
        genreCount[m.genre] = gc + 1;
      }
    }
    for (final m in candidates) {
      if (selected.length >= 10) break;
      if (!selected.contains(m)) selected.add(m);
    }

    selected.shuffle(random);
    _recommendedMovies = selected.take(10).toList();
    debugPrint('✅ Built ${_recommendedMovies.length} recommendations');
  }

  // ── GENRE CACHE ────────────────────────────────────────────────────────────
  void _rebuildGenreCache() {
    _randomGenreCache.clear();
    final rand = Random();
    for (final genre in _genres) {
      final list = _allMovies
          .where((m) => m.genre.toLowerCase() == genre.toLowerCase())
          .toList()
        ..shuffle(rand);
      _randomGenreCache[genre] = list.take(10).toList();
    }
  }

  List<MovieModel> getCachedGenreMovies(String genre) =>
      _randomGenreCache[genre] ??
          (getMoviesByGenre(genre)..shuffle(Random())).take(10).toList();

  // ── "ALL MOVIES" PAGINATION ────────────────────────────────────────────────
  void loadMoreAllMovies() {
    if (!_hasMoreAllMovies || _isLoadingMore) return;
    _isLoadingMore = true;
    notifyListeners();

    final nextEnd = (_visibleAllMovies.length + _allMoviesPageSize)
        .clamp(0, _randomAllMovies.length);
    _visibleAllMovies = _randomAllMovies.sublist(0, nextEnd);
    _hasMoreAllMovies = nextEnd < _randomAllMovies.length;

    _isLoadingMore = false;
    notifyListeners();
  }

  // ── METADATA ───────────────────────────────────────────────────────────────
  void _deriveMetadata() {
    final genreSet = <String>{};
    final actorSet = <String>{};
    final yearSet  = <int>{};
    for (final m in _allMovies) {
      if (m.genre.isNotEmpty) genreSet.add(m.genre);
      for (final a in m.cast) { if (a.isNotEmpty) actorSet.add(a); }
      if (m.year > 0) yearSet.add(m.year);
    }
    _genres = genreSet.toList()..sort();
    _actors = actorSet.toList()..sort();
    _years  = yearSet.toList()..sort((a, b) => b.compareTo(a));
  }

  Future<void> fetchGenres({bool forceRefresh = false}) async {
    if (_genres.isNotEmpty && !forceRefresh) return;
    _deriveMetadata();
    notifyListeners();
  }

  Future<void> fetchActors({bool forceRefresh = false}) async {
    if (_actors.isNotEmpty && !forceRefresh) return;
    _deriveMetadata();
    notifyListeners();
  }

  Future<void> fetchYears({bool forceRefresh = false}) async {
    if (_years.isNotEmpty && !forceRefresh) return;
    _deriveMetadata();
    notifyListeners();
  }

  // ── RECOMMENDATION REFRESH ─────────────────────────────────────────────────
  void refreshRecommendedMovies() {
    _buildAllSubLists();
    notifyListeners();
  }

  void refreshRecommendationsFromWatchHistory() {
    _lastHalfDaySeed           = null;
    _lastRecommendationVersion = null;
    _buildAllSubLists();
    notifyListeners();
  }

  // ── SEARCH & FILTERS ───────────────────────────────────────────────────────
  void searchMovies(String query) {
    _searchQuery = query;
    if (query.isEmpty) {
      _searchResults = [];
    } else {
      final lq = query.toLowerCase().trim();
      _searchResults = _allMovies
          .where((m) => m.title.toLowerCase().contains(lq))
          .toList()
        ..sort((a, b) {
          final as_ = a.title.toLowerCase().startsWith(lq);
          final bs_ = b.title.toLowerCase().startsWith(lq);
          if (as_ && !bs_) return -1;
          if (!as_ && bs_) return 1;
          return a.title.length.compareTo(b.title.length);
        });
    }
    notifyListeners();
  }

  void clearSearch()                 { _searchQuery = ''; _searchResults = []; notifyListeners(); }
  void setGenreFilter(String? genre) { _selectedGenre = genre; notifyListeners(); }
  void setYearFilter(int? year)      { _selectedYear  = year;  notifyListeners(); }
  void clearFilters()                { _selectedGenre = null; _selectedYear = null; notifyListeners(); }

  void shuffleAllMovies() {
    if (_allMovies.isEmpty) return;
    _randomAllMovies  = List<MovieModel>.from(_allMovies)..shuffle(Random());
    _visibleAllMovies = _randomAllMovies.take(_allMoviesPageSize).toList();
    _hasMoreAllMovies = _randomAllMovies.length > _allMoviesPageSize;
    notifyListeners();
  }

  // ── GENRE HELPERS ──────────────────────────────────────────────────────────
  List<MovieModel> getMoviesByGenre(String genre) => _allMovies
      .where((m) => m.genre.toLowerCase() == genre.toLowerCase())
      .toList();

  List<MovieModel> getMoviesByGenreRandom(String genre) =>
      getCachedGenreMovies(genre);

  Future<List<MovieModel>> getMoviesByActor(String actorName) =>
      _repository.getMoviesByCast(actorName);

  // ── SIMILARITY ─────────────────────────────────────────────────────────────
  List<MovieModel> getAllSimilarMoviesRanked(String movieId) {
    try {
      final current = _allMovies.firstWhere((m) => m.id == movieId);
      return (_allMovies
          .where((m) => m.id != movieId && m.genre == current.genre)
          .toList()
        ..sort((a, b) =>
            _simScore(current, b).compareTo(_simScore(current, a))));
    } catch (_) {
      return [];
    }
  }

  Future<List<MovieModel>> getSimilarMovies(String movieId) async {
    if (_isSimilarCacheValid(movieId)) return _similarMoviesCache[movieId]!;
    final r = getAllSimilarMoviesRanked(movieId);
    _similarMoviesCache[movieId]     = r;
    _similarMoviesCacheTime[movieId] = DateTime.now();
    return r;
  }

  List<MovieModel> getSimilarMoviesSync(String movieId) {
    if (_isSimilarCacheValid(movieId)) return _similarMoviesCache[movieId]!;
    final r = getAllSimilarMoviesRanked(movieId);
    _similarMoviesCache[movieId]     = r;
    _similarMoviesCacheTime[movieId] = DateTime.now();
    return r;
  }

  bool _isSimilarCacheValid(String id) {
    final t = _similarMoviesCacheTime[id];
    return t != null &&
        _similarMoviesCache.containsKey(id) &&
        DateTime.now().difference(t) < _cacheDuration;
  }

  double _simScore(MovieModel a, MovieModel b) {
    double s = 0.0;
    s += _titleJaccard(a.title.toLowerCase(), b.title.toLowerCase()) * 0.50;
    final ac = a.cast.map((c) => c.toLowerCase()).toSet();
    final bc = b.cast.map((c) => c.toLowerCase()).toSet();
    final u  = ac.union(bc).length;
    s += (u > 0 ? ac.intersection(bc).length / u : 0.0) * 0.25;
    final yd = (a.year - b.year).abs();
    s += (yd == 0 ? 1.0 : yd <= 2 ? 0.8 : yd <= 5 ? 0.5 : yd <= 10 ? 0.3 : 0.1) * 0.15;
    s += (a.distributor.toLowerCase() == b.distributor.toLowerCase() ? 1.0 : 0.0) * 0.10;
    return s;
  }

  double _titleJaccard(String a, String b) {
    if (a == b) return 1.0;
    if (a.contains(b) || b.contains(a)) return 0.9;
    const sw = {'the','a','an','of','in','on','at','to','and','or','is','it'};
    final aw = a.split(RegExp(r'\s+')).where((w) => !sw.contains(w) && w.isNotEmpty).toSet();
    final bw = b.split(RegExp(r'\s+')).where((w) => !sw.contains(w) && w.isNotEmpty).toSet();
    final u  = aw.union(bw).length;
    return (u > 0 ? aw.intersection(bw).length / u : 0.0).clamp(0.0, 1.0);
  }

  // ── MISC ───────────────────────────────────────────────────────────────────
  void _setLoading(bool v) { _isLoading = v; notifyListeners(); }

  void resetDataLoaded() {
    _isDataLoaded              = false;
    _isInitializing            = false;
    _dataFetchedAt             = null;
    _lastHalfDaySeed           = null;
    _lastDaySeed               = null;
    _lastRecommendationVersion = null;
    _allMovies                 = [];
    _randomAllMovies           = [];
    _visibleAllMovies          = [];
    _hasMoreAllMovies          = false;
    _trendingMovies            = [];
    _latestMovies              = [];
    _recommendedMovies         = [];
    _genres = []; _actors = []; _years = [];
    _randomGenreCache.clear();
    _similarMoviesCache.clear();
    _similarMoviesCacheTime.clear();
    _selectedGenre         = null;
    _selectedYear          = null;
    _searchQuery           = '';
    _searchResults         = [];
    _backgroundRefreshDone = false;
    notifyListeners();
  }
}