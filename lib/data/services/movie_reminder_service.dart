import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:movie_hub/core/navigation/app_navigator.dart';
import 'package:movie_hub/data/models/movie_model.dart';
import 'package:movie_hub/data/repositories/movie_repository.dart';
import 'package:movie_hub/data/services/local_storage_service.dart';
import 'package:movie_hub/data/services/movie_reminder_plan.dart';
import 'package:movie_hub/presentation/providers/movie_provider.dart';
import 'package:movie_hub/presentation/screens/movie_detail_screen.dart';
import 'package:movie_hub/presentation/screens/movie_list_screen.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest.dart' as timezone_data;
import 'package:timezone/timezone.dart' as tz;
import 'package:url_launcher/url_launcher.dart';

class MovieReminderService {
  MovieReminderService._();
  static final instance = MovieReminderService._();

  static const _anchorKey = 'movie_reminder_anchor';
  static const _fingerprintKey = 'movie_reminder_fingerprint';
  static const _enabledKey = 'movie_reminders_enabled';
  static const _permissionAskedKey = 'movie_reminder_permission_asked';
  static const _firstId = 22000;
  static const _lastId = 22103;
  static const _channelId = 'movie_picks_v1';

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  final ValueNotifier<bool> enabled = ValueNotifier<bool>(true);
  SharedPreferences? _prefs;
  Future<void> _syncQueue = Future<void>.value();
  String? _pendingPayload;
  bool _opening = false;
  bool _initialized = false;
  bool _navigationReady = false;

  void setNavigationReady(bool value) {
    _navigationReady = value;
    if (value) unawaited(openPending());
  }

  void openReportedMovie(String movieId) {
    _pendingPayload = 'movie:$movieId';
    unawaited(openPending());
  }

  void openInboxAction(String action) {
    _pendingPayload = action;
    unawaited(openPending());
  }

  Future<void> requestReportNotificationPermission() async {
    await initialize();
    if (!_supported) return;
    await _plugin
        .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
        ?.requestNotificationsPermission();
  }

  bool get _supported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  Future<void> initialize() async {
    if (_initialized) return;
    _prefs = await SharedPreferences.getInstance();
    enabled.value = _prefs!.getBool(_enabledKey) ?? true;
    if (!_supported) {
      _initialized = true;
      return;
    }
    timezone_data.initializeTimeZones();
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('ic_stat_moviehub'),
      ),
      onDidReceiveNotificationResponse: (response) {
        if (response.payload?.isNotEmpty == true) {
          _pendingPayload = response.payload;
          unawaited(openPending());
        }
      },
    );
    final launch = await _plugin.getNotificationAppLaunchDetails();
    if (launch?.didNotificationLaunchApp == true) {
      _pendingPayload = launch?.notificationResponse?.payload;
    }
    _initialized = true;
  }

  Future<void> setEnabled(bool value, List<MovieModel> movies) async {
    await initialize();
    enabled.value = value;
    await _prefs!.setBool(_enabledKey, value);
    if (!value) {
      await _syncQueue;
      await _cancelOwnPending();
      return;
    }
    await _prefs!.setBool(_permissionAskedKey, false);
    await syncFromMovies(movies, requestPermission: true);
  }

  Future<void> syncFromMovies(
    List<MovieModel> movies, {
    bool requestPermission = false,
  }) {
    final snapshot = List<MovieModel>.of(movies);
    final work = _syncQueue
        .then((_) => _syncNow(snapshot, requestPermission: requestPermission));
    _syncQueue = work.catchError((Object error, StackTrace stack) {
      debugPrint('Movie reminder scheduling failed: $error');
    });
    return _syncQueue;
  }

  Future<void> _syncNow(
    List<MovieModel> movies, {
    required bool requestPermission,
  }) async {
    await initialize();
    if (!_supported || !enabled.value || movies.isEmpty) return;

    if (requestPermission && !(_prefs!.getBool(_permissionAskedKey) ?? false)) {
      final granted = await _plugin
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>()
          ?.requestNotificationsPermission();
      await _prefs!.setBool(_permissionAskedKey, true);
      if (granted != true) {
        enabled.value = false;
        await _prefs!.setBool(_enabledKey, false);
        return;
      }
    }

    final selectedGenres = LocalStorageService.getSelectedGenres();
    final watched = LocalStorageService.getWatchedMovies()
        .map((movie) => movie.movieId)
        .toList();
    final seed = LocalStorageService.getRecommendationSeed();
    final fingerprint = '${movies.length}:${movies.first.id}:'
        '${movies.first.updatedAt.millisecondsSinceEpoch}:'
        '${selectedGenres.join(",")}:${watched.join(",")}';
    final pending = await _plugin.pendingNotificationRequests();
    final ownCount = pending
        .where((item) => item.id >= _firstId && item.id <= _lastId)
        .length;
    if (_prefs!.getString(_fingerprintKey) == fingerprint && ownCount >= 20) {
      return;
    }

    final now = DateTime.now();
    final storedAnchor = _prefs!.getString(_anchorKey);
    final anchor = DateTime.tryParse(storedAnchor ?? '') ??
        DateTime(now.year, now.month, now.day + 3, 19);
    if (storedAnchor == null) {
      await _prefs!.setString(_anchorKey, anchor.toIso8601String());
    }

    final plans = buildMovieReminderPlan(
      now: now,
      anchor: anchor,
      movies: movies,
      selectedGenres: selectedGenres,
      watchedIds: watched,
      seed: seed,
    );
    await _cancelOwnPending(pending);
    for (final plan in plans) {
      if (!enabled.value) break;
      await _plugin.zonedSchedule(
        id: plan.id,
        title: plan.title,
        body: plan.body,
        payload: plan.payload,
        scheduledDate: tz.TZDateTime.from(plan.scheduledAt.toUtc(), tz.UTC),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        notificationDetails: NotificationDetails(
          android: AndroidNotificationDetails(
            _channelId,
            'Movie picks',
            channelDescription: 'Movie reminders based on your preferences',
            importance: Importance.defaultImportance,
            priority: Priority.defaultPriority,
            icon: 'ic_stat_moviehub',
            largeIcon: const DrawableResourceAndroidBitmap('ic_moviehub_large'),
            color: const Color(0xFF00C853),
            styleInformation: BigTextStyleInformation(plan.body),
          ),
        ),
      );
    }
    if (!enabled.value) {
      await _cancelOwnPending();
      return;
    }
    await _prefs!.setString(_fingerprintKey, fingerprint);
    debugPrint('Scheduled ${plans.length} movie reminders');
  }

  Future<void> _cancelOwnPending(
      [List<PendingNotificationRequest>? current]) async {
    if (!_supported) return;
    final items = current ?? await _plugin.pendingNotificationRequests();
    for (final item in items) {
      if (item.id >= _firstId && item.id <= _lastId) {
        await _plugin.cancel(id: item.id);
      }
    }
  }

  Future<void> openPending() async {
    if (!_navigationReady || _opening || _pendingPayload == null) return;
    final navigator = appNavigatorKey.currentState;
    final context = appNavigatorKey.currentContext;
    if (navigator == null || context == null) return;
    final provider = context.read<MovieProvider>();
    _opening = true;
    final payload = _pendingPayload!;
    try {
      if (payload.startsWith('movie:')) {
        final id = payload.substring(6);
        MovieModel? movie;
        for (final item in provider.allMovies) {
          if (item.id == id) {
            movie = item;
            break;
          }
        }
        movie ??= await MovieRepository().getMovieById(id);
        if (navigator.mounted) {
          navigator.push(MaterialPageRoute<void>(
            builder: (_) => MovieDetailScreen(movie: movie!),
          ));
        }
      } else if (payload.startsWith('genre:')) {
        final genre = payload.substring(6);
        var movies = provider.getMoviesByGenre(genre);
        if (movies.isEmpty) {
          movies = await MovieRepository().getMoviesByGenre(genre);
        }
        if (navigator.mounted && movies.isNotEmpty) {
          navigator.push(MaterialPageRoute<void>(
            builder: (_) => MovieListScreen(
              title: '$genre Movies',
              movies: movies,
            ),
          ));
        }
      } else if (payload == 'movies') {
        final movies = provider.allMovies.isNotEmpty
            ? provider.allMovies
            : (await MovieRepository().getMoviesPaged(limit: 20)).movies;
        if (navigator.mounted && movies.isNotEmpty) {
          navigator.push(MaterialPageRoute<void>(
            builder: (_) => MovieListScreen(title: 'Movies', movies: movies),
          ));
        }
      } else if (payload == 'store') {
        await launchUrl(
          Uri.parse('https://play.google.com/store/apps/details?id=com.sanjaya.moviehub'),
          mode: LaunchMode.externalApplication,
        );
      }
      _pendingPayload = null;
    } catch (error) {
      debugPrint('Could not open movie reminder: $error');
      _pendingPayload = null;
    } finally {
      _opening = false;
    }
  }
}
