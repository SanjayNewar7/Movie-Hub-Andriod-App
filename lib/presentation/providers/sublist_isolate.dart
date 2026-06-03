// lib/presentation/providers/sublist_isolate.dart
import 'dart:math';
import 'package:movie_hub/data/models/movie_model.dart';

// ── Input / Output data classes ───────────────────────────────────────────────
// Plain Dart objects — no Flutter, no plugins — safe across isolate boundaries.

class SubListInput {
  final List<MovieModel> allMovies;
  final List<String> favoriteIds;
  final List<String> watchlistIds;
  final List<String> watchedMovieIds;
  final List<WatchedMovieEntry> watchedEntries;
  final List<String> userSelectedGenres;
  final int daySeed;
  final int halfDaySeed; // pass -1 to skip recommendation rebuild

  const SubListInput({
    required this.allMovies,
    required this.favoriteIds,
    required this.watchlistIds,
    required this.watchedMovieIds,
    required this.watchedEntries,
    required this.userSelectedGenres,
    required this.daySeed,
    required this.halfDaySeed,
  });
}

class WatchedMovieEntry {
  final String movieId;
  final DateTime watchedAt;

  const WatchedMovieEntry({required this.movieId, required this.watchedAt});
}

class SubListResult {
  final List<MovieModel> randomAllMovies;
  final List<MovieModel> visibleMovies;
  final bool hasMore;
  final List<MovieModel> trendingMovies;
  final List<MovieModel> latestMovies;
  final List<MovieModel> recommendedMovies; // [] when halfDaySeed == -1

  const SubListResult({
    required this.randomAllMovies,
    required this.visibleMovies,
    required this.hasMore,
    required this.trendingMovies,
    required this.latestMovies,
    required this.recommendedMovies,
  });
}

// ── Entry point called by compute() ──────────────────────────────────────────

const int _pageSize = 24;

SubListResult buildSubLists(SubListInput input) {
  final movies = input.allMovies;
  if (movies.isEmpty) {
    return const SubListResult(
      randomAllMovies:   [],
      visibleMovies:     [],
      hasMore:           false,
      trendingMovies:    [],
      latestMovies:      [],
      recommendedMovies: [],
    );
  }

  final random   = _buildRandom(movies);
  final trending = _buildTrending(movies, input.daySeed);
  final latest   = _buildLatest(movies);

  // halfDaySeed == -1 signals "no rebuild needed" — return [] as sentinel
  final recommended = input.halfDaySeed == -1
      ? <MovieModel>[]
      : _buildRecommended(
    movies:             movies,
    favoriteIds:        input.favoriteIds,
    watchlistIds:       input.watchlistIds,
    watchedMovieIds:    input.watchedMovieIds,
    watchedEntries:     input.watchedEntries,
    userSelectedGenres: input.userSelectedGenres,
    halfDaySeed:        input.halfDaySeed,
  );

  return SubListResult(
    randomAllMovies:   random,
    visibleMovies:     random.take(_pageSize).toList(),
    hasMore:           random.length > _pageSize,
    trendingMovies:    trending,
    latestMovies:      latest,
    recommendedMovies: recommended,
  );
}

// ── List builders ─────────────────────────────────────────────────────────────

List<MovieModel> _buildRandom(List<MovieModel> movies) {
  return List<MovieModel>.from(movies)..shuffle(Random());
}

List<MovieModel> _buildTrending(List<MovieModel> movies, int daySeed) {
  return (List<MovieModel>.from(movies)..shuffle(Random(daySeed)))
      .take(10)
      .toList();
}

List<MovieModel> _buildLatest(List<MovieModel> movies) {
  return (List<MovieModel>.from(movies)
    ..sort((a, b) {
      final yc = b.year.compareTo(a.year);
      if (yc != 0) return yc;
      return b.createdAt.compareTo(a.createdAt);
    }))
      .take(10)
      .toList();
}

// ── Recommendation engine ─────────────────────────────────────────────────────
//
// Priority signal order (highest → lowest):
//   1. Onboarding genres selected by the user   ← always comes first
//   2. Genres from favorited movies             (weight × 3)
//   3. Genres from watchlisted movies           (weight × 2)
//   4. Genres from watch history
//   5. Everything else in the catalog
//
// When the user has no history at all, only signals #1 and #5 apply, meaning
// onboarding genres are the sole driver of recommendations.

List<MovieModel> _buildRecommended({
  required List<MovieModel> movies,
  required List<String> favoriteIds,
  required List<String> watchlistIds,
  required List<String> watchedMovieIds,
  required List<WatchedMovieEntry> watchedEntries,
  required List<String> userSelectedGenres,
  required int halfDaySeed,
}) {
  final random = Random(halfDaySeed);

  final bool hasHistory = favoriteIds.isNotEmpty
      || watchlistIds.isNotEmpty
      || watchedEntries.isNotEmpty;

  // ── Index movies by id for O(1) lookup ────────────────────────────────────
  final movieById = <String, MovieModel>{for (final m in movies) m.id: m};

  // ── Build engagement signals ──────────────────────────────────────────────
  final watchedGenreCount  = <String, int>{};
  final favoriteActors     = <String, int>{};
  final favoriteGenreCount = <String, int>{};
  final watchlistGenreCount = <String, int>{};

  for (final entry in watchedEntries) {
    final movie = movieById[entry.movieId];
    if (movie == null) continue;
    watchedGenreCount[movie.genre] =
        (watchedGenreCount[movie.genre] ?? 0) + 1;
    for (final actor in movie.cast) {
      favoriteActors[actor] = (favoriteActors[actor] ?? 0) + 1;
    }
  }

  for (final id in favoriteIds) {
    final movie = movieById[id];
    if (movie == null) continue;
    favoriteGenreCount[movie.genre] =
        (favoriteGenreCount[movie.genre] ?? 0) + 1;
    for (final actor in movie.cast) {
      favoriteActors[actor] = (favoriteActors[actor] ?? 0) + 1;
    }
  }

  for (final id in watchlistIds) {
    final movie = movieById[id];
    if (movie == null) continue;
    watchlistGenreCount[movie.genre] =
        (watchlistGenreCount[movie.genre] ?? 0) + 1;
  }

  // ── Build ORDERED priority genre list ────────────────────────────────────
  //
  // userSelectedGenres are inserted FIRST so they always get the best
  // affinity score, regardless of watch history.
  final priorityGenres = <String>[...userSelectedGenres];

  if (hasHistory) {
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

    // Append engagement genres after onboarding genres (no duplicates)
    for (final e in sortedEngagement) {
      if (!priorityGenres.contains(e.key)) priorityGenres.add(e.key);
    }
  }

  // Fill any remaining catalog genres at the end
  for (final m in movies) {
    if (!priorityGenres.contains(m.genre)) priorityGenres.add(m.genre);
  }

  // ── Top actors for cast-match scoring ─────────────────────────────────────
  final topActorNames = (favoriteActors.entries.toList()
    ..sort((a, b) => b.value.compareTo(a.value)))
      .take(10)
      .map((e) => e.key)
      .toSet();

  // ── Recent watch similarity ───────────────────────────────────────────────
  final sortedWatchedEntries = List<WatchedMovieEntry>.from(watchedEntries)
    ..sort((a, b) => b.watchedAt.compareTo(a.watchedAt));
  final recentWatchedMovies = sortedWatchedEntries
      .take(3)
      .map((e) => movieById[e.movieId])
      .whereType<MovieModel>()
      .toList();

  final favMovies = favoriteIds
      .take(5)
      .map((id) => movieById[id])
      .whereType<MovieModel>()
      .toList();

  // ── Score every movie ─────────────────────────────────────────────────────
  final watchedSet   = watchedMovieIds.toSet();
  final favoriteSet  = favoriteIds.toSet();
  final watchlistSet = watchlistIds.toSet();

  // Lowercase set of onboarding genres for fast O(1) lookup
  final selectedGenreSet =
  userSelectedGenres.map((g) => g.toLowerCase()).toSet();

  final movieScores = <MovieModel, double>{};

  for (final movie in movies) {
    double score           = 0.0;
    final isFavorited      = favoriteSet.contains(movie.id);
    final isInWatchlist    = watchlistSet.contains(movie.id);
    final isWatched        = watchedSet.contains(movie.id);
    final movieGenreLower  = movie.genre.toLowerCase();

    // ── 1. Onboarding genre base boost ───────────────────────────────────
    // Guarantees movies from user-selected genres always score above
    // random catalog movies, even with zero engagement history.
    if (selectedGenreSet.isNotEmpty &&
        selectedGenreSet.contains(movieGenreLower)) {
      final idx = userSelectedGenres
          .indexWhere((g) => g.toLowerCase() == movieGenreLower);
      // +0.30 base, +0.10 for being listed earlier in onboarding selection
      final posBonus =
      idx >= 0 ? (1.0 - idx * 0.1).clamp(0.0, 1.0) * 0.10 : 0.0;
      score += 0.30 + posBonus;
    }

    // ── 2. Genre affinity from ordered priority list (35%) ────────────────
    final genreIndex = priorityGenres
        .indexWhere((g) => g.toLowerCase() == movieGenreLower);
    if (genreIndex >= 0) {
      score += (1.0 - genreIndex * 0.04).clamp(0.15, 1.0) * 0.35;
    }

    // ── 3. Cast match from favorites / watch history (20%) ────────────────
    if (topActorNames.isNotEmpty && movie.cast.isNotEmpty) {
      final matches = movie.cast.where(topActorNames.contains).length;
      if (matches > 0) {
        score += (matches / movie.cast.length).clamp(0.0, 1.0) * 0.20;
      }
    }

    // ── 4. Similarity to favorited movies (15%) ───────────────────────────
    if (favMovies.isNotEmpty && !isFavorited) {
      double maxSim = 0.0;
      for (final fav in favMovies) {
        final sim = _calculateSimilarity(fav, movie, skipLevenshtein: true);
        if (sim > maxSim) maxSim = sim;
      }
      score += maxSim * 0.15;
    }

    // ── 5. Similarity to recently watched movies (10%) ────────────────────
    if (recentWatchedMovies.isNotEmpty && !isWatched) {
      double maxSim = 0.0;
      for (final w in recentWatchedMovies) {
        final sim = _calculateSimilarity(w, movie, skipLevenshtein: true);
        if (sim > maxSim) maxSim = sim;
      }
      score += maxSim * 0.10;
    }

    // ── 6. Recency bonus (8%) ─────────────────────────────────────────────
    final yearScore = movie.year >= 2024 ? 1.0
        : movie.year >= 2022             ? 0.85
        : movie.year >= 2020             ? 0.70
        : movie.year >= 2015             ? 0.45
        : 0.2;
    score += yearScore * 0.08;

    // ── 7. Light engagement signals ───────────────────────────────────────
    if (!isWatched)    score += 0.07; // prefer unseen movies
    if (isInWatchlist) score += 0.05; // user already expressed interest

    movieScores[movie] = score;
  }

  // ── Pick top candidates with smart genre diversity ────────────────────────
  //
  // Per-genre caps:
  //   User-selected genre  → up to 3 slots (guarantees representation)
  //   Other genres         → up to 1 slot  (prevents crowding)
  //
  // When no onboarding genres exist, fall back to balanced caps (2–3).

  final sorted = movieScores.entries.toList()
    ..sort((a, b) => b.value.compareTo(a.value));

  // Larger pool when onboarding genres exist so each genre has candidates
  final candidateCount = selectedGenreSet.isNotEmpty ? 40 : 25;
  final candidates     = sorted.take(candidateCount).map((e) => e.key).toList();

  final selected   = <MovieModel>[];
  final genreCount = <String, int>{};

  int capFor(String genre) {
    if (selectedGenreSet.isEmpty) {
      return selected.length < 8 ? 2 : 3;
    }
    return selectedGenreSet.contains(genre.toLowerCase()) ? 3 : 1;
  }

  for (final movie in candidates) {
    if (selected.length >= 10) break;
    final gc  = genreCount[movie.genre] ?? 0;
    if (gc < capFor(movie.genre)) {
      selected.add(movie);
      genreCount[movie.genre] = gc + 1;
    }
  }

  // Fill any remaining slots uncapped
  for (final movie in candidates) {
    if (selected.length >= 10) break;
    if (!selected.contains(movie)) selected.add(movie);
  }

  selected.shuffle(random);
  return selected.take(10).toList();
}

// ── Similarity helpers (pure functions, no Flutter dependency) ────────────────

double _calculateSimilarity(
    MovieModel a,
    MovieModel b, {
      bool skipLevenshtein = false,
    }) {
  double score = 0.0;

  score += _titleSimilarity(
    a.title.toLowerCase(),
    b.title.toLowerCase(),
    skipLevenshtein: skipLevenshtein,
  ) * 0.50;

  final ac  = a.cast.map((c) => c.toLowerCase()).toSet();
  final bc  = b.cast.map((c) => c.toLowerCase()).toSet();
  final uni = ac.union(bc).length;
  score += (uni > 0 ? ac.intersection(bc).length / uni : 0.0) * 0.25;

  final yd = (a.year - b.year).abs();
  final ys = yd == 0 ? 1.0
      : yd <= 2       ? 0.8
      : yd <= 5       ? 0.5
      : yd <= 10      ? 0.3
      : 0.1;
  score += ys * 0.15;

  score += (a.distributor.toLowerCase() == b.distributor.toLowerCase()
      ? 1.0 : 0.0) * 0.10;

  return score;
}

double _titleSimilarity(
    String a,
    String b, {
      bool skipLevenshtein = false,
    }) {
  if (a == b) return 1.0;
  if (a.contains(b) || b.contains(a)) return 0.9;

  const stopWords = {
    'the', 'a', 'an', 'of', 'in', 'on', 'at', 'to', 'and', 'or', 'is', 'it'
  };
  final aw = a
      .split(RegExp(r'\s+'))
      .where((w) => !stopWords.contains(w) && w.isNotEmpty)
      .toSet();
  final bw = b
      .split(RegExp(r'\s+'))
      .where((w) => !stopWords.contains(w) && w.isNotEmpty)
      .toSet();

  double jac = aw.union(bw).length > 0
      ? aw.intersection(bw).length / aw.union(bw).length
      : 0.0;
  if (aw.isNotEmpty && bw.isNotEmpty && aw.first == bw.first) jac += 0.2;

  if (skipLevenshtein || jac < 0.3) return jac.clamp(0.0, 1.0);

  final maxLen = a.length > b.length ? a.length : b.length;
  if (maxLen == 0) return 1.0;
  final lev = 1.0 - (_levenshteinDistance(a, b) / maxLen);
  return (jac * 0.6 + lev * 0.4).clamp(0.0, 1.0);
}

int _levenshteinDistance(String a, String b) {
  if (a.isEmpty) return b.length;
  if (b.isEmpty) return a.length;

  // Rolling two-row array → O(min(m,n)) space
  var prev = List<int>.generate(b.length + 1, (j) => j);
  var curr = List<int>.filled(b.length + 1, 0);

  for (int i = 1; i <= a.length; i++) {
    curr[0] = i;
    for (int j = 1; j <= b.length; j++) {
      if (a[i - 1] == b[j - 1]) {
        curr[j] = prev[j - 1];
      } else {
        curr[j] = 1 +
            [prev[j], curr[j - 1], prev[j - 1]]
                .reduce((x, y) => x < y ? x : y);
      }
    }
    final tmp = prev;
    prev = curr;
    curr = tmp;
  }
  return prev[b.length];
}