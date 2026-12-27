import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:movie_hub/presentation/providers/watched_movie_provider.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:movie_hub/app.dart';
import 'package:movie_hub/presentation/providers/movie_provider.dart';
import 'package:movie_hub/presentation/providers/theme_provider.dart';
import 'package:movie_hub/presentation/providers/onboarding_provider.dart';
import 'package:movie_hub/presentation/providers/favorite_provider.dart';
import 'package:movie_hub/presentation/providers/user_preferences_provider.dart';
import 'package:movie_hub/data/services/local_storage_service.dart';
import 'package:movie_hub/data/services/movie_reminder_service.dart';
import 'package:movie_hub/data/services/app_activity_service.dart';
import 'package:movie_hub/data/services/resolution_notification_service.dart';
import 'package:movie_hub/data/services/device_inbox_service.dart';
import 'package:movie_hub/presentation/providers/rating_provider.dart';
import 'package:movie_hub/presentation/providers/stats_provider.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  await LocalStorageService.init();
  await MovieReminderService.instance.initialize();
  await ResolutionNotificationService.initialize();

  // Optimized image cache configuration
  PaintingBinding.instance.imageCache.maximumSize = 200;
  PaintingBinding.instance.imageCache.maximumSizeBytes = 100 << 20; // 100 MB

  // Disable CachedNetworkImage logging for performance
  CachedNetworkImage.logLevel = CacheManagerLogLevel.none;

  // Lock orientation to portrait only initially
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  // Disable debug flags for performance
  debugProfileBuildsEnabled = false;
  debugProfilePaintsEnabled = false;

  // Enable optimized builds
  RendererBinding.instance.deferFirstFrame();

  GoogleFonts.config.allowRuntimeFetching = false;

  runApp(const MovieHubApp());
}

class MovieHubApp extends StatefulWidget {
  const MovieHubApp({super.key});

  @override
  State<MovieHubApp> createState() => _MovieHubAppState();
}

class _MovieHubAppState extends State<MovieHubApp> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    AppActivityService.instance.resume();
    unawaited(DeviceInboxService.instance.initialize());
    RendererBinding.instance.allowFirstFrame();
  }

  @override
  void dispose() {
    AppActivityService.instance.pause();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didHaveMemoryPressure() {
    super.didHaveMemoryPressure();
    // Clear caches on memory pressure
    PaintingBinding.instance.imageCache.clear();
    PaintingBinding.instance.imageCache.clearLiveImages();
    imageCache.clear();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      AppActivityService.instance.resume();
      unawaited(DeviceInboxService.instance.initialize());
    }
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached) {
      AppActivityService.instance.pause();
    }
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => ThemeProvider()),
        ChangeNotifierProvider(create: (_) => MovieProvider()),
        ChangeNotifierProvider(create: (_) => OnboardingProvider()),
        ChangeNotifierProvider(create: (_) => FavoriteProvider()),
        ChangeNotifierProvider(create: (_) => UserPreferencesProvider()),
        ChangeNotifierProvider(create: (_) => WatchedMovieProvider()),
        ChangeNotifierProvider(create: (_) => RatingProvider()),
        ChangeNotifierProvider(create: (_) => StatsProvider()),
      ],
      child: const App(),
    );
  }
}
