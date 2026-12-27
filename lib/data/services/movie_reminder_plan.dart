import 'dart:math';

import 'package:movie_hub/data/models/movie_model.dart';

class MovieReminderPlan {
  final int id;
  final DateTime scheduledAt;
  final String title;
  final String body;
  final String payload;

  const MovieReminderPlan({
    required this.id,
    required this.scheduledAt,
    required this.title,
    required this.body,
    required this.payload,
  });
}

/// Builds a stable, varied schedule. [anchor] is stored once, so opening the
/// app never pushes the next reminder further into the future.
List<MovieReminderPlan> buildMovieReminderPlan({
  required DateTime now,
  required DateTime anchor,
  required List<MovieModel> movies,
  required List<String> selectedGenres,
  required List<String> watchedIds,
  required int seed,
  int count = 104,
}) {
  final unique = <String, MovieModel>{
    for (final movie in movies)
      if (movie.id.isNotEmpty && movie.title.trim().isNotEmpty) movie.id: movie,
  };
  if (unique.isEmpty) return [];

  final watched = watchedIds.toSet();
  final genres = selectedGenres.map((g) => g.toLowerCase()).toSet();
  final available =
      unique.values.where((m) => !watched.contains(m.id)).toList();
  final source = available.isEmpty ? unique.values.toList() : available;
  final preferred =
      source.where((m) => genres.contains(m.genre.toLowerCase())).toList();
  final personalPool = preferred.isEmpty ? source : preferred;

  int gapAfter(int index) => 3 + Random(seed ^ (index * 7919)).nextInt(2);
  DateTime advance(DateTime date, int days) =>
      DateTime(date.year, date.month, date.day + days, 19);

  var date = anchor;
  var index = 0;
  while (!date.isAfter(now)) {
    date = advance(date, gapAfter(index));
    index++;
  }

  String? previousMovieId;
  MovieModel choose(List<MovieModel> candidates, int offset) {
    final pool = candidates.isEmpty ? personalPool : candidates;
    var selected = pool[(seed + offset).abs() % pool.length];
    if (pool.length > 1 && selected.id == previousMovieId) {
      selected = pool[((seed + offset).abs() + 1) % pool.length];
    }
    previousMovieId = selected.id;
    return selected;
  }

  final result = <MovieReminderPlan>[];
  for (var n = 0; n < count; n++) {
    final slot = index + n;
    final selected = choose(personalPool, slot);
    var movie = selected;
    var title = 'A movie pick for you';
    var body = '${selected.title} matches your taste. Watch it tonight.';
    var payload = 'movie:${selected.id}';

    if (date.weekday == DateTime.friday) {
      title = 'Friday movie night';
      body = 'Start the weekend with ${selected.title}.';
    } else {
      switch (slot % 6) {
        case 0:
          final action = source
              .where((m) => m.genre.toLowerCase().contains('action'))
              .toList();
          if (action.isNotEmpty) {
            movie = choose(action, slot);
            title = 'Your action movie pick';
            body = '${movie.title} is ready for an action-filled night.';
          }
          break;
        case 1:
          final rated = source
              .where((m) =>
                  (m.rating?.totalRatings ?? 0) > 0 &&
                  (m.rating?.averageRating ?? 0) >= 4)
              .toList()
            ..sort((a, b) => (b.rating?.averageRating ?? 0)
                .compareTo(a.rating?.averageRating ?? 0));
          if (rated.isNotEmpty) {
            movie = choose(rated.take(10).toList(), slot);
            title = 'A highly rated movie for you';
            body = 'See why viewers rate ${movie.title} so highly.';
          }
          break;
        case 2:
          final latest = source.toList()
            ..sort((a, b) {
              final byYear = b.year.compareTo(a.year);
              return byYear != 0 ? byYear : b.createdAt.compareTo(a.createdAt);
            });
          movie = choose(latest.take(10).toList(), slot);
          title = 'Try a recent release';
          body = '${movie.title} could be your next watch.';
          break;
        case 3:
          title = 'Movie night starts here';
          body = 'Settle in with ${selected.title} tonight.';
          break;
        case 4:
          if (preferred.isNotEmpty && selected.genre.isNotEmpty) {
            title = 'More ${selected.genre} movies for you';
            body = 'Explore movies like ${selected.title}.';
            payload = 'genre:${selected.genre}';
          }
          break;
        case 5:
          title = 'Enjoy your evening';
          body = '${selected.title} is waiting in Movie Hub.';
          break;
      }
    }

    if (payload.startsWith('movie:')) payload = 'movie:${movie.id}';
    result.add(MovieReminderPlan(
      id: 22000 + n,
      scheduledAt: date,
      title: title,
      body: body,
      payload: payload,
    ));
    date = advance(date, gapAfter(slot));
  }
  return result;
}
