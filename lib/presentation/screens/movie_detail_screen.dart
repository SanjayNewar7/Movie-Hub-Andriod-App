import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'dart:async';
import 'dart:ui' show ImageFilter;
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:provider/provider.dart';
import 'package:youtube_player_flutter/youtube_player_flutter.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:share_plus/share_plus.dart';
import 'package:movie_hub/data/models/movie_model.dart';
import 'package:movie_hub/data/services/app_activity_service.dart';
import 'package:movie_hub/presentation/providers/movie_provider.dart';
import 'package:movie_hub/presentation/providers/favorite_provider.dart';
import 'package:movie_hub/core/constants/app_colors.dart';
import '../widgets/movie_detail/similar_movies_section.dart';
import '../widgets/movie_detail/report_movie_dialog.dart';
import '../widgets/optimized_network_image.dart';
import 'package:movie_hub/presentation/providers/watched_movie_provider.dart';
import '../widgets/rating_widget.dart';
import '../widgets/fullscreen_video_player.dart';
import 'package:movie_hub/core/utils/youtube_helper.dart';

import 'home_screen.dart';

// ─────────────────────────────────────────────────────────────────────────────
// INTERNET CONNECTION SERVICE - SAME AS HOME SCREEN
// ─────────────────────────────────────────────────────────────────────────────

class InternetConnectionService {
  static final InternetConnectionService _instance =
      InternetConnectionService._internal();
  factory InternetConnectionService() => _instance;
  InternetConnectionService._internal();

  final Connectivity _connectivity = Connectivity();
  StreamSubscription<ConnectivityResult>? _subscription;
  bool _dialogDismissed = false;
  bool _isDialogShowing = false;
  BuildContext? _dialogContext;

  void startMonitoring(
      Function(bool isConnected) onConnectionChange, BuildContext context) {
    _subscription?.cancel();
    _subscription =
        _connectivity.onConnectivityChanged.listen((ConnectivityResult result) {
      final bool isConnected = result != ConnectivityResult.none;
      onConnectionChange(isConnected);

      if (!isConnected &&
          !_dialogDismissed &&
          !_isDialogShowing &&
          mounted(context)) {
        _showNoInternetDialog(context);
      } else if (isConnected) {
        _dialogDismissed = false;
        if (_isDialogShowing &&
            _dialogContext != null &&
            mounted(_dialogContext!)) {
          Navigator.of(_dialogContext!).pop();
          _isDialogShowing = false;
          _dialogContext = null;
          if (mounted(context)) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: const Row(
                  children: [
                    Icon(Icons.wifi, color: Colors.white, size: 20),
                    SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Internet connection restored!',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
                backgroundColor: Colors.green,
                behavior: SnackBarBehavior.floating,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                duration: const Duration(seconds: 3),
              ),
            );
          }
        }
      }
    });

    _checkInitialConnection(context);
  }

  Future<void> _checkInitialConnection(BuildContext context) async {
    final ConnectivityResult result = await _connectivity.checkConnectivity();
    final bool isConnected = result != ConnectivityResult.none;

    if (!isConnected &&
        !_dialogDismissed &&
        !_isDialogShowing &&
        mounted(context)) {
      _showNoInternetDialog(context);
    }
  }

  void _showNoInternetDialog(BuildContext context) {
    _isDialogShowing = true;

    showDialog(
      context: context,
      barrierDismissible: false,
      barrierColor: Colors.black.withValues(alpha: 0.3),
      builder: (dialogContext) {
        _dialogContext = dialogContext;
        return _NoInternetDialog(
          onDismiss: () {
            _dialogDismissed = true;
            _isDialogShowing = false;
            _dialogContext = null;
          },
        );
      },
    );
  }

  bool mounted(BuildContext context) {
    try {
      return context.mounted;
    } catch (_) {
      return false;
    }
  }

  void dispose() {
    _subscription?.cancel();
    _dialogContext = null;
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// NO INTERNET DIALOG - SAME AS HOME SCREEN
// ─────────────────────────────────────────────────────────────────────────────

class _NoInternetDialog extends StatelessWidget {
  final VoidCallback onDismiss;

  const _NoInternetDialog({required this.onDismiss});

  @override
  Widget build(BuildContext context) {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;
    final primaryColor =
        isDarkMode ? AppColors.darkPrimary : AppColors.lightPrimary;

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      alignment: Alignment.center,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 400),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(24),
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned.fill(
                  child: BackdropFilter(
                    filter: ImageFilter.blur(
                      sigmaX: isDarkMode ? 15 : 10,
                      sigmaY: isDarkMode ? 15 : 10,
                    ),
                    child: Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: isDarkMode
                              ? [
                                  Colors.grey[900]!.withValues(alpha: 0.45),
                                  Colors.black.withValues(alpha: 0.55),
                                ]
                              : [
                                  Colors.white.withValues(alpha: 0.25),
                                  Colors.grey[100]!.withValues(alpha: 0.35),
                                ],
                        ),
                      ),
                    ),
                  ),
                ),
                Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(
                      color: primaryColor.withValues(alpha: 0.3),
                      width: 1.5,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.3),
                        blurRadius: 20,
                        spreadRadius: 5,
                      ),
                    ],
                  ),
                  child: Material(
                    color: Colors.transparent,
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          TweenAnimationBuilder(
                            tween: Tween<double>(begin: 0, end: 1),
                            duration: const Duration(milliseconds: 500),
                            curve: Curves.elasticOut,
                            builder: (context, value, child) {
                              return Transform.scale(
                                scale: value,
                                child: Container(
                                  padding: const EdgeInsets.all(16),
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      colors: [
                                        primaryColor.withValues(alpha: 0.2),
                                        primaryColor.withValues(alpha: 0.05),
                                      ],
                                    ),
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(
                                    Icons.wifi_off_rounded,
                                    size: 60,
                                    color: primaryColor,
                                  ),
                                ),
                              );
                            },
                          ),
                          const SizedBox(height: 20),
                          Text(
                            'No Internet Connection',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              color: isDarkMode ? Colors.white : Colors.black87,
                              letterSpacing: 0.5,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'Please check your internet connection and try again.',
                            style: TextStyle(
                              fontSize: 14,
                              color: isDarkMode
                                  ? Colors.grey[400]
                                  : Colors.black87,
                              height: 1.4,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 24),
                          Row(
                            children: [
                              Expanded(
                                child: TextButton(
                                  onPressed: () {
                                    Navigator.of(context).pop();
                                    onDismiss();
                                  },
                                  style: TextButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(
                                        vertical: 12),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                      side: BorderSide(
                                        color:
                                            primaryColor.withValues(alpha: 0.5),
                                        width: 1,
                                      ),
                                    ),
                                  ),
                                  child: Text(
                                    'Dismiss',
                                    style: TextStyle(
                                      color: isDarkMode
                                          ? Colors.grey[400]
                                          : Colors.black87,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: ElevatedButton(
                                  onPressed: () async {
                                    final ConnectivityResult result =
                                        await Connectivity()
                                            .checkConnectivity();
                                    final bool isConnected =
                                        result != ConnectivityResult.none;

                                    if (isConnected) {
                                      Navigator.of(context).pop();
                                      onDismiss();
                                    } else {
                                      if (context.mounted) {
                                        ScaffoldMessenger.of(context)
                                            .showSnackBar(
                                          SnackBar(
                                            content: const Text(
                                              'Still no internet connection',
                                              style: TextStyle(
                                                color: Colors.white,
                                                fontWeight: FontWeight.w500,
                                              ),
                                            ),
                                            backgroundColor: isDarkMode
                                                ? Colors.red[900]
                                                : Colors.red,
                                            behavior: SnackBarBehavior.floating,
                                            shape: RoundedRectangleBorder(
                                              borderRadius:
                                                  BorderRadius.circular(10),
                                            ),
                                            duration:
                                                const Duration(seconds: 2),
                                          ),
                                        );
                                      }
                                    }
                                  },
                                  style: ElevatedButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(
                                        vertical: 12),
                                    backgroundColor: primaryColor,
                                    foregroundColor: Colors.white,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    elevation: 2,
                                  ),
                                  child: const Text(
                                    'Try Again',
                                    style:
                                        TextStyle(fontWeight: FontWeight.bold),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class MovieDetailScreen extends StatefulWidget {
  final MovieModel movie;

  const MovieDetailScreen({
    super.key,
    required this.movie,
  });

  @override
  State<MovieDetailScreen> createState() => _MovieDetailScreenState();
}

class _MovieDetailScreenState extends State<MovieDetailScreen>
    with TickerProviderStateMixin, WidgetsBindingObserver {
  YoutubePlayerController? _youtubeController;
  List<MovieModel> _similarMovies = [];
  bool _isLoadingSimilar = true;
  bool _isVideoReady = false;
  bool _captionsEnabled = true;
  String? _currentVideoId;

  String _skipIndicator = '';
  bool _showSkipIndicator = false;

  DateTime? _watchStartTime;
  Duration _accumulatedWatchTime = Duration.zero;
  bool _isMovieMarkedAsWatched = false;
  bool _analyticsWatchRecorded = false;
  static const Duration _watchThreshold = Duration(hours: 1);

  // ── Internet monitoring ────────────────────────────────────────────────────
  final InternetConnectionService _internetService =
      InternetConnectionService();

  late AnimationController _favoriteAnimationController;
  late AnimationController _watchlistAnimationController;
  late AnimationController _skipAnimationController;
  late Animation<double> _favoriteScaleAnimation;
  late Animation<double> _watchlistScaleAnimation;
  late Animation<double> _skipFadeAnimation;
  late final ValueNotifier<bool> _captionsEnabledNotifier;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _currentVideoId = YoutubeHelper.getVideoId(widget.movie.youtubeLink);
    _initializeYoutubePlayer();
    _loadSimilarMovies();
    _initializeAnimations();
    _captionsEnabledNotifier = ValueNotifier<bool>(_captionsEnabled);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _startInternetMonitoring();
    });
  }

  void _startInternetMonitoring() {
    _internetService.startMonitoring((isConnected) {
      if (isConnected && mounted) {
        if (_similarMovies.isEmpty) {
          _loadSimilarMovies();
        }
      }
    }, context);
  }

  void _initializeAnimations() {
    _favoriteAnimationController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );
    _favoriteScaleAnimation = Tween<double>(begin: 1.0, end: 1.4).animate(
      CurvedAnimation(
        parent: _favoriteAnimationController,
        curve: Curves.elasticOut,
      ),
    );

    _watchlistAnimationController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );
    _watchlistScaleAnimation = Tween<double>(begin: 1.0, end: 1.4).animate(
      CurvedAnimation(
        parent: _watchlistAnimationController,
        curve: Curves.elasticOut,
      ),
    );

    _skipAnimationController = AnimationController(
      duration: const Duration(milliseconds: 600),
      vsync: this,
    );
    _skipFadeAnimation = TweenSequence<double>([
      TweenSequenceItem(
        tween: ConstantTween<double>(1.0),
        weight: 50,
      ),
      TweenSequenceItem(
        tween: Tween<double>(begin: 1.0, end: 0.0)
            .chain(CurveTween(curve: Curves.easeOut)),
        weight: 50,
      ),
    ]).animate(_skipAnimationController);
  }

  void _initializeYoutubePlayer({
    bool autoPlay = false,
    int startAt = 0,
  }) {
    if (_currentVideoId == null || _currentVideoId!.isEmpty) return;

    _youtubeController?.removeListener(_onControllerUpdate);
    _youtubeController?.dispose();

    _youtubeController = YoutubePlayerController(
      initialVideoId: _currentVideoId!,
      flags: YoutubePlayerFlags(
        autoPlay: autoPlay,
        mute: false,
        enableCaption: _captionsEnabled,
        hideControls: false,
        showLiveFullscreenButton: false,
        disableDragSeek: false,
        loop: false,
        isLive: false,
        forceHD: false,
        startAt: startAt,
      ),
    )..addListener(_onControllerUpdate);
  }

  void _onControllerUpdate() {
    if (_youtubeController == null) return;

    if (_youtubeController!.value.isPlaying) {
      _startWatchTracking();
      if (!_analyticsWatchRecorded &&
          _watchStartTime != null &&
          DateTime.now().difference(_watchStartTime!).inSeconds >= 15) {
        _analyticsWatchRecorded = true;
        unawaited(AppActivityService.instance.watchStarted(widget.movie.id));
      }
    } else {
      _pauseWatchTracking();
    }

    if (_youtubeController!.value.isReady && !_isVideoReady) {
      if (mounted) setState(() => _isVideoReady = true);
    }
  }

  void _startWatchTracking() {
    if (_watchStartTime == null) {
      _watchStartTime = DateTime.now();
    }
  }

  void _pauseWatchTracking() {
    if (_watchStartTime != null) {
      _accumulatedWatchTime += DateTime.now().difference(_watchStartTime!);
      _watchStartTime = null;
      debugPrint(
          '⏱️ Accumulated watch time: ${_accumulatedWatchTime.inMinutes} minutes');
    }
    _checkAndMarkAsWatched();
  }

  void _checkAndMarkAsWatched() {
    if (_isMovieMarkedAsWatched) return;

    final totalWatchTime = _accumulatedWatchTime;
    debugPrint(
        '⏱️ Total watch time: ${totalWatchTime.inMinutes} minutes / ${_watchThreshold.inMinutes} minutes threshold');

    if (totalWatchTime >= _watchThreshold) {
      _markMovieAsWatched();
    }
  }

  Future<void> _markMovieAsWatched() async {
    if (_isMovieMarkedAsWatched) return;
    _isMovieMarkedAsWatched = true;

    final watchedProvider = context.read<WatchedMovieProvider>();
    final movieProvider = context.read<MovieProvider>();

    final rawDuration = _youtubeController?.value.metaData.duration;
    final totalDuration = (rawDuration == null || rawDuration == Duration.zero)
        ? null
        : rawDuration;

    await watchedProvider.addOrUpdateWatchedMovie(
      movieId: widget.movie.id,
      watchDuration: _accumulatedWatchTime,
      totalDuration: totalDuration,
    );

    movieProvider.refreshRecommendationsFromWatchHistory();

    debugPrint(
        '✅ Movie marked as watched: ${widget.movie.title} (${_accumulatedWatchTime.inMinutes} minutes watched)');
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) {
      _pauseWatchTracking();
      _youtubeController?.pause();
    } else if (state == AppLifecycleState.resumed) {
      _startWatchTracking();
    }
  }

  void _toggleCaptions() {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;
    final currentPosition = _youtubeController!.value.position;
    final wasPlaying = _youtubeController!.value.isPlaying;

    setState(() {
      _captionsEnabled = !_captionsEnabled;
    });
    _captionsEnabledNotifier.value = _captionsEnabled;

    _youtubeController!.load(
      _currentVideoId!,
      startAt: currentPosition.inSeconds,
    );

    if (!wasPlaying) {
      Future.microtask(() => _youtubeController?.pause());
    }

    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(
              _captionsEnabled
                  ? Icons.closed_caption
                  : Icons.closed_caption_off,
              color: Colors.white,
              size: 20,
            ),
            const SizedBox(width: 12),
            Text(
              _captionsEnabled ? 'Subtitles enabled' : 'Subtitles disabled',
              style: const TextStyle(fontWeight: FontWeight.w500),
            ),
          ],
        ),
        duration: const Duration(seconds: 1),
        backgroundColor:
            isDarkMode ? AppColors.darkPrimary : AppColors.lightPrimary,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  void _enterFullScreen() {
    if (_youtubeController == null || _currentVideoId == null) return;

    final startAt = _youtubeController!.value.position;
    final wasPlaying = _youtubeController!.value.isPlaying;

    _youtubeController!.pause();

    Navigator.push(
      context,
      PageRouteBuilder(
        pageBuilder: (context, animation, secondaryAnimation) =>
            FullscreenVideoPlayer(
          videoId: _currentVideoId!,
          startAt: startAt,
          isPlaying: wasPlaying,
          movieTitle: widget.movie.title,
          movieId: widget.movie.id,
        ),
        transitionDuration: const Duration(milliseconds: 300),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          return FadeTransition(opacity: animation, child: child);
        },
        fullscreenDialog: true,
      ),
    ).then((result) {
      if (!mounted) return;

      if (result is Map) {
        final position = result['position'] as Duration?;
        final shouldPlay = result['isPlaying'] as bool? ?? false;

        if (position != null) {
          _youtubeController!.seekTo(position);
        }
        if (shouldPlay) {
          _youtubeController!.play();
        }
      }
    });
  }

  void _handleDoubleTapDown(TapDownDetails details) {
    if (_youtubeController == null || !_isVideoReady) return;
    final screenWidth = MediaQuery.of(context).size.width;
    final isRightSide = details.localPosition.dx > screenWidth / 2;
    _skipSeconds(isForward: isRightSide);
  }

  void _skipSeconds({required bool isForward}) {
    if (_youtubeController == null) return;

    final currentPosition = _youtubeController!.value.position;
    final duration = _youtubeController!.value.metaData.duration;
    if (duration == Duration.zero) return;

    Duration newPosition;
    final String skipText;

    if (isForward) {
      newPosition = currentPosition + const Duration(seconds: 10);
      skipText = '+10s';
      if (newPosition > duration) newPosition = duration;
    } else {
      newPosition = currentPosition - const Duration(seconds: 10);
      skipText = '-10s';
      if (newPosition < Duration.zero) newPosition = Duration.zero;
    }

    _youtubeController!.seekTo(newPosition);
    _skipAnimationController.stop();
    _skipAnimationController.reset();

    if (mounted) {
      setState(() {
        _skipIndicator = skipText;
        _showSkipIndicator = true;
      });
    }

    _skipAnimationController.forward().then((_) {
      if (mounted) {
        setState(() => _showSkipIndicator = false);
      }
    });
  }

  Future<void> _loadSimilarMovies() async {
    try {
      final movieProvider = context.read<MovieProvider>();
      final similarMovies =
          await movieProvider.getSimilarMovies(widget.movie.id);

      if (mounted) {
        setState(() {
          _similarMovies = similarMovies;
          _isLoadingSimilar = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoadingSimilar = false);
      }
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _pauseWatchTracking();
    _youtubeController?.pause();
    _youtubeController?.removeListener(_onControllerUpdate);
    _youtubeController?.dispose();
    _youtubeController = null;
    _favoriteAnimationController.dispose();
    _watchlistAnimationController.dispose();
    _skipAnimationController.dispose();
    _captionsEnabledNotifier.dispose();
    _internetService.dispose();
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
    ]);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;

    if (_youtubeController == null) {
      return Scaffold(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        body: CustomScrollView(
          slivers: [
            _buildSliverAppBar(),
            SliverToBoxAdapter(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildNoVideoPlaceholder(isDarkMode),
                  _buildMovieInfo(),
                  _buildActionButtons(),
                  Divider(
                      height: 1,
                      color: isDarkMode ? Colors.grey[800] : Colors.grey[300]),
                  _buildCastList(),
                  Divider(
                      height: 1,
                      color: isDarkMode ? Colors.grey[800] : Colors.grey[300]),
                  _buildDescription(),
                  const SizedBox(height: 20),
                  SimilarMoviesSection(
                    movies: _similarMovies,
                    isLoading: _isLoadingSimilar,
                    currentMovieId: widget.movie.id,
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: Stack(
        children: [
          CustomScrollView(
            slivers: [
              _buildSliverAppBar(),
              SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Stack(
                      children: [
                        AspectRatio(
                          aspectRatio: 16 / 9,
                          child: Stack(
                            children: [
                              YoutubePlayer(
                                controller: _youtubeController!,
                                showVideoProgressIndicator: true,
                                progressIndicatorColor: isDarkMode
                                    ? AppColors.darkPrimary
                                    : AppColors.lightPrimary,
                                progressColors: ProgressBarColors(
                                  playedColor: isDarkMode
                                      ? AppColors.darkPrimary
                                      : AppColors.lightPrimary,
                                  handleColor: isDarkMode
                                      ? AppColors.darkSecondary
                                      : AppColors.lightSecondary,
                                  bufferedColor: const Color(0xFF81C784),
                                ),
                                bottomActions: [
                                  const CurrentPosition(),
                                  const ProgressBar(isExpanded: true),
                                  const RemainingDuration(),
                                  ValueListenableBuilder<bool>(
                                    valueListenable: _captionsEnabledNotifier,
                                    builder: (context, enabled, _) {
                                      return IconButton(
                                        icon: Icon(
                                          enabled
                                              ? Icons.closed_caption
                                              : Icons.closed_caption_off,
                                          color: enabled
                                              ? (isDarkMode
                                                  ? AppColors.darkPrimary
                                                  : AppColors.lightPrimary)
                                              : Colors.grey,
                                        ),
                                        onPressed: _toggleCaptions,
                                        tooltip: enabled
                                            ? 'Disable subtitles'
                                            : 'Enable subtitles',
                                      );
                                    },
                                  ),
                                  IconButton(
                                    icon: const Icon(Icons.fullscreen),
                                    onPressed: _enterFullScreen,
                                    tooltip: 'Fullscreen',
                                  ),
                                ],
                              ),
                              if (_showSkipIndicator)
                                AnimatedBuilder(
                                  animation: _skipFadeAnimation,
                                  builder: (context, child) {
                                    return Positioned.fill(
                                      child: IgnorePointer(
                                        child: Opacity(
                                          opacity: _skipFadeAnimation.value,
                                          child: child,
                                        ),
                                      ),
                                    );
                                  },
                                  child: _buildSkipIndicatorOverlay(),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    _buildMovieInfo(),
                    _buildActionButtons(),
                    Divider(
                        height: 1,
                        color:
                            isDarkMode ? Colors.grey[800] : Colors.grey[300]),
                    _buildCastList(),
                    Divider(
                        height: 1,
                        color:
                            isDarkMode ? Colors.grey[800] : Colors.grey[300]),
                    _buildDescription(),
                    const SizedBox(height: 20),
                    SimilarMoviesSection(
                      movies: _similarMovies,
                      isLoading: _isLoadingSimilar,
                      currentMovieId: widget.movie.id,
                    ),
                  ],
                ),
              ),
            ],
          ),
          Positioned(
            left: 0,
            right: 0,
            top: 0,
            bottom: 56,
            child: Row(
              children: [
                Expanded(
                  child: GestureDetector(
                    onDoubleTap: () => _skipSeconds(isForward: false),
                    behavior: HitTestBehavior.translucent,
                    excludeFromSemantics: true,
                  ),
                ),
                Expanded(
                  child: GestureDetector(
                    onDoubleTap: () => _skipSeconds(isForward: true),
                    behavior: HitTestBehavior.translucent,
                    excludeFromSemantics: true,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSkipIndicatorOverlay() {
    return Container(
      color: Colors.black.withOpacity(0.25),
      child: Center(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
          decoration: BoxDecoration(
            color: Colors.black.withOpacity(0.65),
            borderRadius: BorderRadius.circular(30),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                _skipIndicator.startsWith('+')
                    ? Icons.fast_forward
                    : Icons.fast_rewind,
                color: Colors.white,
                size: 24,
              ),
              const SizedBox(width: 8),
              Text(
                _skipIndicator,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNoVideoPlaceholder(bool isDarkMode) {
    return AspectRatio(
      aspectRatio: 16 / 9,
      child: Container(
        color: isDarkMode ? Colors.grey[900] : Colors.grey[200],
        child: const Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.videocam_off, size: 48, color: Colors.grey),
              SizedBox(height: 8),
              Text('Video unavailable', style: TextStyle(color: Colors.grey)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSliverAppBar() {
    return SliverAppBar(
      expandedHeight: 0,
      floating: true,
      pinned: true,
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      title: Text(
        widget.movie.title,
        style: TextStyle(
          fontWeight: FontWeight.bold,
          fontSize: 18,
          color: Theme.of(context).textTheme.titleLarge?.color,
        ),
        overflow: TextOverflow.ellipsis,
      ),
      actions: [
        _buildAnimatedFavoriteButton(),
        _buildAnimatedWatchlistButton(),
        PopupMenuButton<String>(
          tooltip: 'More movie options',
          icon: const Icon(Icons.more_vert_rounded),
          onSelected: (value) async {
            if (value == 'share') {
              await Share.share('Watch ${widget.movie.title} on Movie Hub: '
                  'https://play.google.com/store/apps/details?id=com.sanjaya.moviehub');
            } else if (value == 'report') {
              final sent = await showDialog<bool>(
                context: context,
                barrierColor: Colors.black.withValues(alpha: 0.55),
                builder: (_) => ReportMovieDialog(movie: widget.movie),
              );
              if (sent == true && mounted) {
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                  content: Text(
                      'Report sent. Thank you for helping improve Movie Hub.'),
                  behavior: SnackBarBehavior.floating,
                ));
              }
            }
          },
          itemBuilder: (_) => const [
            PopupMenuItem(
                value: 'share',
                child: ListTile(
                  leading: Icon(Icons.share_outlined),
                  title: Text('Share'),
                  contentPadding: EdgeInsets.zero,
                )),
            PopupMenuItem(
                value: 'report',
                child: ListTile(
                  leading: Icon(Icons.flag_outlined),
                  title: Text('Report this movie'),
                  contentPadding: EdgeInsets.zero,
                )),
          ],
        ),
      ],
    );
  }

  Widget _buildAnimatedFavoriteButton() {
    return Consumer<FavoriteProvider>(
      builder: (context, favoriteProvider, child) {
        final isFavorite = favoriteProvider.isFavorite(widget.movie.id);

        return ScaleTransition(
          scale: _favoriteScaleAnimation,
          child: IconButton(
            icon: AnimatedSwitcher(
              duration: const Duration(milliseconds: 300),
              transitionBuilder: (Widget child, Animation<double> animation) {
                return ScaleTransition(scale: animation, child: child);
              },
              child: Icon(
                isFavorite ? Icons.favorite : Icons.favorite_border,
                key: ValueKey<bool>(isFavorite),
                color: isFavorite ? Colors.red : null,
              ),
            ),
            onPressed: () {
              _favoriteAnimationController
                  .forward()
                  .then((_) => _favoriteAnimationController.reverse());
              favoriteProvider.toggleFavorite(widget.movie.id);
              _showFavoriteSnackBar(isFavorite);
            },
          ),
        );
      },
    );
  }

  Widget _buildAnimatedWatchlistButton() {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;

    return Consumer<FavoriteProvider>(
      builder: (context, favoriteProvider, child) {
        final isInWatchlist = favoriteProvider.isInWatchlist(widget.movie.id);

        return ScaleTransition(
          scale: _watchlistScaleAnimation,
          child: IconButton(
            icon: AnimatedSwitcher(
              duration: const Duration(milliseconds: 300),
              transitionBuilder: (Widget child, Animation<double> animation) {
                return ScaleTransition(scale: animation, child: child);
              },
              child: Icon(
                isInWatchlist ? Icons.bookmark : Icons.bookmark_border,
                key: ValueKey<bool>(isInWatchlist),
                color: isInWatchlist
                    ? (isDarkMode
                        ? AppColors.darkPrimary
                        : AppColors.lightPrimary)
                    : null,
              ),
            ),
            onPressed: () {
              _watchlistAnimationController
                  .forward()
                  .then((_) => _watchlistAnimationController.reverse());
              favoriteProvider.toggleWatchlist(widget.movie.id);
              _showWatchlistSnackBar(isInWatchlist);
            },
          ),
        );
      },
    );
  }

  void _showFavoriteSnackBar(bool wasFavorite) {
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(
              wasFavorite ? Icons.favorite_border : Icons.favorite,
              color: Colors.white,
              size: 20,
            ),
            const SizedBox(width: 12),
            Text(wasFavorite ? 'Removed from favorites' : 'Added to favorites'),
          ],
        ),
        duration: const Duration(seconds: 2),
        backgroundColor: wasFavorite ? Colors.grey[800] : Colors.red,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  void _showWatchlistSnackBar(bool wasInWatchlist) {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(
              wasInWatchlist ? Icons.bookmark_border : Icons.bookmark,
              color: Colors.white,
              size: 20,
            ),
            const SizedBox(width: 12),
            Text(wasInWatchlist
                ? 'Removed from watchlist'
                : 'Added to watchlist'),
          ],
        ),
        duration: const Duration(seconds: 2),
        backgroundColor: wasInWatchlist
            ? Colors.grey[800]
            : (isDarkMode ? AppColors.darkPrimary : AppColors.lightPrimary),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  Widget _buildMovieInfo() {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Hero(
            tag: 'movie-poster-${widget.movie.id}',
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: OptimizedNetworkImage(
                imageUrl: widget.movie.thumbnail,
                width: 100,
                height: 140,
                memCacheWidth: 200,
                memCacheHeight: 280,
                useShimmer: true,
                fit: BoxFit.cover,
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.movie.title,
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: Theme.of(context).textTheme.titleLarge?.color,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 8),
                _buildInfoRow(Icons.calendar_today, '${widget.movie.year}'),
                const SizedBox(height: 4),
                _buildInfoRow(Icons.category, widget.movie.genre),
                const SizedBox(height: 4),
                _buildInfoRow(Icons.business, widget.movie.distributor),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: RatingDisplay(
                    movieId: widget.movie.id,
                    rating: widget.movie.rating,
                    starSize: 22,
                    interactive: true,
                    onRated: () {
                      setState(() {});
                    },
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoRow(IconData icon, String text) {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;

    return Row(
      children: [
        Icon(
          icon,
          size: 16,
          color: isDarkMode ? Colors.grey[500] : Colors.grey[600],
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: TextStyle(
              fontSize: 14,
              color: isDarkMode ? Colors.grey[400] : Colors.grey[700],
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }

  Widget _buildActionButtons() {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;

    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Row(
        children: [
          Expanded(
            child: Consumer<FavoriteProvider>(
              builder: (context, provider, child) {
                final isInWatchlist = provider.isInWatchlist(widget.movie.id);
                return ElevatedButton.icon(
                  onPressed: () {
                    _watchlistAnimationController
                        .forward()
                        .then((_) => _watchlistAnimationController.reverse());
                    provider.toggleWatchlist(widget.movie.id);
                    _showWatchlistSnackBar(isInWatchlist);
                  },
                  icon: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 300),
                    transitionBuilder:
                        (Widget child, Animation<double> animation) {
                      return ScaleTransition(scale: animation, child: child);
                    },
                    child: Icon(
                      isInWatchlist ? Icons.bookmark : Icons.bookmark_border,
                      key: ValueKey<bool>(isInWatchlist),
                    ),
                  ),
                  label: Text(isInWatchlist ? 'Saved' : 'Watch Later'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: isInWatchlist
                        ? (isDarkMode
                            ? AppColors.darkPrimary
                            : AppColors.lightPrimary)
                        : (isDarkMode ? Colors.grey[800] : Colors.grey[200]),
                    foregroundColor: isInWatchlist
                        ? Colors.white
                        : (isDarkMode ? Colors.white70 : Colors.black87),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                );
              },
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Consumer<FavoriteProvider>(
              builder: (context, provider, child) {
                final isFavorite = provider.isFavorite(widget.movie.id);
                return ElevatedButton.icon(
                  onPressed: () {
                    _favoriteAnimationController
                        .forward()
                        .then((_) => _favoriteAnimationController.reverse());
                    provider.toggleFavorite(widget.movie.id);
                    _showFavoriteSnackBar(isFavorite);
                  },
                  icon: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 300),
                    transitionBuilder:
                        (Widget child, Animation<double> animation) {
                      return ScaleTransition(scale: animation, child: child);
                    },
                    child: Icon(
                      isFavorite ? Icons.favorite : Icons.favorite_border,
                      key: ValueKey<bool>(isFavorite),
                      color: isFavorite ? Colors.white : Colors.red,
                    ),
                  ),
                  label: Text(isFavorite ? 'Favorited' : 'Favorite'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: isFavorite
                        ? Colors.red
                        : (isDarkMode ? Colors.grey[800] : Colors.grey[200]),
                    foregroundColor: isFavorite
                        ? Colors.white
                        : (isDarkMode ? Colors.white70 : Colors.black87),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCastList() {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;

    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Cast',
            style: TextStyle(
              fontFamily: 'DarkGrotesque',
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Theme.of(context).textTheme.titleLarge?.color,
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: widget.movie.cast.map((actor) {
              return Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: isDarkMode ? Colors.grey[800] : Colors.grey[200],
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  actor,
                  style: TextStyle(
                    fontFamily: 'DarkGrotesque',
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: isDarkMode ? Colors.white70 : Colors.black87,
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildDescription() {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;

    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Description',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Theme.of(context).textTheme.titleLarge?.color,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            widget.movie.description,
            style: TextStyle(
              fontSize: 14,
              color: isDarkMode ? Colors.grey[400] : Colors.grey[600],
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }
}
