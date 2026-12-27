import 'package:flutter_test/flutter_test.dart';
import 'package:movie_hub/data/models/movie_model.dart';
import 'package:movie_hub/data/models/rating_model.dart';
import 'package:movie_hub/data/services/movie_reminder_plan.dart';

MovieModel movie(String id, String title, String genre, int year,
    {double rating = 0}) {
  return MovieModel(
    id: id,
    title: title,
    genre: genre,
    year: year,
    distributor: '',
    cast: const [],
    youtubeLink: '',
    thumbnail: '',
    description: '',
    createdAt: DateTime(2026),
    updatedAt: DateTime(2026),
    rating: RatingModel(
      movieId: id,
      averageRating: rating,
      totalRatings: rating > 0 ? 10 : 0,
      breakdown: const {},
    ),
  );
}

void main() {
  final movies = [
    movie('action-one', 'Action One', 'Action', 2023),
    movie('action-two', 'Action Two', 'Action', 2024),
    movie('drama', 'Drama Pick', 'Drama', 2025, rating: 4.8),
    movie('comedy', 'Comedy Pick', 'Comedy', 2026),
  ];

  test('reminders keep a 3 to 4 day cadence at 7 PM', () {
    final plans = buildMovieReminderPlan(
      now: DateTime(2026, 9, 25, 10),
      anchor: DateTime(2026, 9, 28, 19),
      movies: movies,
      selectedGenres: const ['Action'],
      watchedIds: const [],
      seed: 42,
      count: 20,
    );
    expect(plans.length, 20);
    expect(plans.first.scheduledAt, DateTime(2026, 9, 28, 19));
    for (var i = 0; i < plans.length; i++) {
      expect(plans[i].scheduledAt.hour, 19);
      expect(plans[i].title, isNotEmpty);
      expect(plans[i].body, contains(' '));
      expect(
          plans[i].payload, anyOf(startsWith('movie:'), startsWith('genre:')));
      if (i > 0) {
        final days =
            plans[i].scheduledAt.difference(plans[i - 1].scheduledAt).inDays;
        expect(days, anyOf(3, 4));
      }
    }
    expect(plans.any((p) => p.title == 'Friday movie night'), isTrue);
  });

  test('reopening the app does not reset the next reminder', () {
    final original = buildMovieReminderPlan(
      now: DateTime(2026, 9, 25),
      anchor: DateTime(2026, 9, 28, 19),
      movies: movies,
      selectedGenres: const ['Action'],
      watchedIds: const [],
      seed: 42,
      count: 3,
    );
    final reopened = buildMovieReminderPlan(
      now: DateTime(2026, 9, 27),
      anchor: DateTime(2026, 9, 28, 19),
      movies: movies,
      selectedGenres: const ['Action'],
      watchedIds: const [],
      seed: 42,
      count: 3,
    );
    expect(reopened.first.scheduledAt, original.first.scheduledAt);
    expect(reopened.first.payload, original.first.payload);
  });
}
