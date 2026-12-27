// ignore_for_file: deprecated_member_use
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:movie_hub/core/constants/app_colors.dart';
import 'package:youtube_player_flutter/youtube_player_flutter.dart';
import 'package:screen_brightness/screen_brightness.dart';
import 'package:volume_controller/volume_controller.dart';
import 'package:movie_hub/data/services/picture_in_picture_service.dart';
import 'package:movie_hub/data/services/app_activity_service.dart';

// ─────────────────────────────────────────────────────────────────────────────
// FullscreenVideoPlayer
//
// Uses youtube_player_flutter which works with YouTube's official player.
// This handles copyright restrictions properly.
// ─────────────────────────────────────────────────────────────────────────────

class FullscreenVideoPlayer extends StatefulWidget {
  final String videoId;
  final Duration startAt;
  final bool isPlaying;
  final String movieTitle;
  final String movieId;

  const FullscreenVideoPlayer({
    super.key,
    required this.videoId,
    required this.startAt,
    required this.isPlaying,
    required this.movieTitle,
    required this.movieId,
  });

  @override
  State<FullscreenVideoPlayer> createState() => _FullscreenVideoPlayerState();
}

class _FullscreenVideoPlayerState extends State<FullscreenVideoPlayer>
    with TickerProviderStateMixin, WidgetsBindingObserver {
  late YoutubePlayerController _controller;
  bool _playerReady = false;
  bool _pipSupported = false;
  bool _inPip = false;
  bool _pipPlaying = false;
  DateTime? _analyticsPlaybackAt;
  bool _analyticsWatchRecorded = false;

  // Playback state
  bool _isPlaying = false;
  Duration _position = Duration.zero;
  Duration _duration = Duration.zero;

  // Controls visibility
  bool _showControls = true;
  Timer? _hideControlsTimer;

  // Brightness
  double _brightness = 0.5;
  bool _showBrightnessSlider = false;

  // Volume
  double _volume = 0.7;
  bool _showVolumeSlider = false;

  // Aspect ratio
  _FitMode _fitMode = _FitMode.fit;

  // Skip indicator
  String _skipText = '';
  bool _showSkipOverlay = false;

  // Vertical drag
  double _dragStartY = 0;
  double _dragStartValue = 0;
  _DragType _activeDrag = _DragType.none;

  // Animations
  late AnimationController _skipAnimController;
  late Animation<double> _skipFadeAnim;
  late AnimationController _controlsFadeController;
  late Animation<double> _controlsFadeAnim;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _isPlaying = widget.isPlaying;
    _position = widget.startAt;

    _initAnimations();
    _initBrightness();
    _initVolume();
    _initPlayer();
    _enterFullscreenMode();
    PictureInPictureService.active.addListener(_onPipChanged);
    PictureInPictureService.onTogglePlayback = () {
      _controller.value.isPlaying ? _controller.pause() : _controller.play();
    };
    PictureInPictureService.supported().then((supported) {
      if (mounted) setState(() => _pipSupported = supported);
    });
  }

  void _onPipChanged() {
    if (!mounted) return;
    setState(() => _inPip = PictureInPictureService.active.value);
    if (!_inPip) _showControlsTemporarily();
  }

  void _initAnimations() {
    _skipAnimController = AnimationController(
      duration: const Duration(milliseconds: 700),
      vsync: this,
    );
    _skipFadeAnim = TweenSequence<double>([
      TweenSequenceItem(tween: ConstantTween(1.0), weight: 40),
      TweenSequenceItem(
        tween: Tween(begin: 1.0, end: 0.0)
            .chain(CurveTween(curve: Curves.easeOut)),
        weight: 60,
      ),
    ]).animate(_skipAnimController);

    _controlsFadeController = AnimationController(
      duration: const Duration(milliseconds: 250),
      vsync: this,
      value: 1.0,
    );
    _controlsFadeAnim = CurvedAnimation(
      parent: _controlsFadeController,
      curve: Curves.easeInOut,
    );
  }

  Future<void> _initBrightness() async {
    try {
      _brightness = await ScreenBrightness().current;
      if (mounted) setState(() {});
    } catch (_) {}
  }

  void _initVolume() {
    VolumeController().getVolume().then((v) {
      if (mounted) setState(() => _volume = v);
    });
    VolumeController().listener((v) {
      if (mounted) setState(() => _volume = v);
    });
  }

  void _initPlayer() {
    _controller = YoutubePlayerController(
      initialVideoId: widget.videoId,
      flags: YoutubePlayerFlags(
        autoPlay: widget.isPlaying,
        mute: false,
        enableCaption: true,
        hideControls: true, // We'll use custom controls
        showLiveFullscreenButton: false,
        disableDragSeek: false,
        loop: false,
        isLive: false,
        forceHD: true,
        startAt: widget.startAt.inSeconds,
      ),
    )..addListener(_onPlayerStateChange);
  }

  void _onPlayerStateChange() {
    if (!_controller.value.isReady) return;

    final isPlaying = _controller.value.isPlaying;
    if (isPlaying) {
      _analyticsPlaybackAt ??= DateTime.now();
      if (!_analyticsWatchRecorded &&
          DateTime.now().difference(_analyticsPlaybackAt!).inSeconds >= 15) {
        _analyticsWatchRecorded = true;
        unawaited(AppActivityService.instance.watchStarted(widget.movieId));
      }
    } else {
      _analyticsPlaybackAt = null;
    }
    if (isPlaying != _pipPlaying) {
      _pipPlaying = isPlaying;
      unawaited(PictureInPictureService.setPlaying(isPlaying));
    }
    final position = _controller.value.position;
    final duration = _controller.value.metaData.duration;

    if (mounted) {
      setState(() {
        _isPlaying = isPlaying;
        _position = position;
        if (duration > Duration.zero) {
          _duration = duration;
        }
        _playerReady = true;
      });
    }

    if (isPlaying) {
      _scheduleHideControls();
    } else {
      _cancelHideControls();
      _showControlsTemporarily();
    }
  }

  void _scheduleHideControls() {
    _cancelHideControls();
    if (_isPlaying) {
      _hideControlsTimer = Timer(const Duration(seconds: 4), () {
        if (mounted && _isPlaying) _hideControls();
      });
    }
  }

  void _cancelHideControls() => _hideControlsTimer?.cancel();

  void _hideControls() {
    _controlsFadeController.reverse();
    setState(() {
      _showControls = false;
      _showBrightnessSlider = false;
      _showVolumeSlider = false;
    });
  }

  void _showControlsTemporarily() {
    _controlsFadeController.forward();
    setState(() => _showControls = true);
    _scheduleHideControls();
  }

  void _onTapScreen() {
    if (_showControls) {
      _hideControls();
    } else {
      _showControlsTemporarily();
    }
  }

  void _togglePlay() {
    if (_isPlaying) {
      _controller.pause();
    } else {
      _controller.play();
    }
    _showControlsTemporarily();
  }

  void _skipForward() => _skip(10);
  void _skipBackward() => _skip(-10);

  void _skip(int seconds) {
    final newPos = (_position.inSeconds + seconds)
        .clamp(0, _duration.inSeconds > 0 ? _duration.inSeconds : 999999);
    _controller.seekTo(Duration(seconds: newPos));
    _showSkipAnimation(seconds > 0 ? '+${seconds}s' : '${seconds}s');
    _showControlsTemporarily();
  }

  void _showSkipAnimation(String text) {
    setState(() {
      _skipText = text;
      _showSkipOverlay = true;
    });
    _skipAnimController
      ..stop()
      ..reset()
      ..forward().then((_) {
        if (mounted) setState(() => _showSkipOverlay = false);
      });
  }

  Future<void> _setBrightness(double value) async {
    final clamped = value.clamp(0.0, 1.0);
    setState(() => _brightness = clamped);
    try {
      await ScreenBrightness().setScreenBrightness(clamped);
    } catch (_) {}
  }

  void _setVolume(double value) {
    final clamped = value.clamp(0.0, 1.0);
    setState(() => _volume = clamped);
    VolumeController().setVolume(clamped);
  }

  void _onVerticalDragStart(DragStartDetails d) {
    final isLeftSide =
        d.globalPosition.dx < MediaQuery.of(context).size.width / 2;
    _activeDrag = isLeftSide ? _DragType.brightness : _DragType.volume;
    _dragStartY = d.globalPosition.dy;
    _dragStartValue =
        _activeDrag == _DragType.brightness ? _brightness : _volume;
    setState(() {
      _showBrightnessSlider = _activeDrag == _DragType.brightness;
      _showVolumeSlider = _activeDrag == _DragType.volume;
    });
    _cancelHideControls();
  }

  void _onVerticalDragUpdate(DragUpdateDetails d) {
    final screenH = MediaQuery.of(context).size.height;
    final delta = (_dragStartY - d.globalPosition.dy) / screenH;
    final newValue = (_dragStartValue + delta * 1.5).clamp(0.0, 1.0);

    if (_activeDrag == _DragType.brightness) {
      _setBrightness(newValue);
    } else {
      _setVolume(newValue);
    }
  }

  void _onVerticalDragEnd(DragEndDetails _) {
    _activeDrag = _DragType.none;
    _scheduleHideControls();
    Future.delayed(const Duration(seconds: 2), () {
      if (mounted) {
        setState(() {
          _showBrightnessSlider = false;
          _showVolumeSlider = false;
        });
      }
    });
  }

  void _cycleFitMode() {
    setState(() {
      _fitMode = _fitMode == _FitMode.fit ? _FitMode.fill : _FitMode.fit;
    });
    _showControlsTemporarily();
  }

  void _enterFullscreenMode() async {
    await SystemChrome.setPreferredOrientations([
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);
    if (mounted) await PictureInPictureService.setFullscreen(true);
  }

  void _exitFullscreenMode() {
    unawaited(PictureInPictureService.setFullscreen(false));
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
    ]);
    try {
      ScreenBrightness().resetScreenBrightness();
    } catch (_) {}
    VolumeController().removeListener();
  }

  void _handleBack() {
    _controller.pause();
    final pos = _controller.value.position;
    Navigator.pop(context, {'position': pos, 'isPlaying': _isPlaying});
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused && !_inPip) _controller.pause();
  }

  @override
  void dispose() {
    PictureInPictureService.active.removeListener(_onPipChanged);
    PictureInPictureService.onTogglePlayback = null;
    unawaited(PictureInPictureService.setPlaying(false));
    _cancelHideControls();
    _skipAnimController.dispose();
    _controlsFadeController.dispose();
    _controller.removeListener(_onPlayerStateChange);
    _controller.dispose();
    WidgetsBinding.instance.removeObserver(this);
    _exitFullscreenMode();
    super.dispose();
  }

  String _formatDuration(Duration d) {
    final h = d.inHours;
    final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return h > 0 ? '$h:$m:$s' : '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;
    final progressColor =
        isDarkMode ? AppColors.darkPrimary : AppColors.lightPrimary;
    final progressHandleColor =
        isDarkMode ? AppColors.darkSecondary : AppColors.lightSecondary;
    final totalSecs = _duration.inSeconds.toDouble();
    final currentSecs = _position.inSeconds.toDouble().clamp(0.0, totalSecs);

    return WillPopScope(
      onWillPop: () async {
        _handleBack();
        return false;
      },
      child: Scaffold(
        backgroundColor: Colors.black,
        body: AnnotatedRegion<SystemUiOverlayStyle>(
          value: const SystemUiOverlayStyle(
            statusBarIconBrightness: Brightness.light,
            systemNavigationBarIconBrightness: Brightness.light,
          ),
          child: GestureDetector(
            onTap: _onTapScreen,
            onDoubleTapDown: (d) {
              final isRight = d.localPosition.dx > size.width / 2;
              isRight ? _skipForward() : _skipBackward();
            },
            onDoubleTap: () {},
            onVerticalDragStart: _onVerticalDragStart,
            onVerticalDragUpdate: _onVerticalDragUpdate,
            onVerticalDragEnd: _onVerticalDragEnd,
            behavior: HitTestBehavior.opaque,
            child: Stack(
              children: [
                // YouTube Player
                Positioned.fill(
                  child: _fitMode == _FitMode.fill
                      ? SizedBox.expand(
                          child: FittedBox(
                            fit: BoxFit.cover,
                            child: SizedBox(
                              width: size.width,
                              height: size.width * 9 / 16,
                              child: YoutubePlayer(
                                controller: _controller,
                                showVideoProgressIndicator: false,
                                progressColors: ProgressBarColors(
                                  playedColor: progressColor,
                                  handleColor: progressHandleColor,
                                  bufferedColor: const Color(0xFF81C784),
                                ),
                                bottomActions: const [],
                              ),
                            ),
                          ),
                        )
                      : Center(
                          child: AspectRatio(
                            aspectRatio: 16 / 9,
                            child: YoutubePlayer(
                              controller: _controller,
                              showVideoProgressIndicator: false,
                              progressColors: ProgressBarColors(
                                playedColor: progressColor,
                                handleColor: progressHandleColor,
                                bufferedColor: const Color(0xFF81C784),
                              ),
                              bottomActions: const [],
                            ),
                          ),
                        ),
                ),

                // Loading indicator
                if (!_playerReady)
                  const Center(
                    child: CircularProgressIndicator(color: Colors.white),
                  ),

                // Skip overlay
                if (_showSkipOverlay && !_inPip)
                  IgnorePointer(
                    child: AnimatedBuilder(
                      animation: _skipFadeAnim,
                      builder: (_, child) =>
                          Opacity(opacity: _skipFadeAnim.value, child: child),
                      child: Center(
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 28, vertical: 14),
                          decoration: BoxDecoration(
                            color: Colors.black.withOpacity(0.65),
                            borderRadius: BorderRadius.circular(40),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                _skipText.startsWith('+')
                                    ? Icons.fast_forward_rounded
                                    : Icons.fast_rewind_rounded,
                                color: Colors.white,
                                size: 28,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                _skipText,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 22,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),

                // Brightness slider
                if (_showBrightnessSlider && !_inPip)
                  Positioned(
                    left: 16,
                    top: 0,
                    bottom: 0,
                    child: IgnorePointer(
                      child: Center(
                        child: _VerticalSlider(
                          value: _brightness,
                          icon: _brightness > 0.5
                              ? Icons.brightness_high
                              : Icons.brightness_low,
                          color: Colors.yellow.shade300,
                          label: '${(_brightness * 100).toInt()}%',
                        ),
                      ),
                    ),
                  ),

                // Volume slider
                if (_showVolumeSlider && !_inPip)
                  Positioned(
                    right: 16,
                    top: 0,
                    bottom: 0,
                    child: IgnorePointer(
                      child: Center(
                        child: _VerticalSlider(
                          value: _volume,
                          icon: _volume == 0
                              ? Icons.volume_off
                              : _volume < 0.5
                                  ? Icons.volume_down
                                  : Icons.volume_up,
                          color: Colors.lightBlueAccent,
                          label: '${(_volume * 100).toInt()}%',
                        ),
                      ),
                    ),
                  ),

                // Controls overlay
                if (!_inPip)
                  FadeTransition(
                    opacity: _controlsFadeAnim,
                    child: IgnorePointer(
                      ignoring: !_showControls,
                      child: Stack(
                        children: [
                          // Top bar
                          Positioned(
                            top: 0,
                            left: 0,
                            right: 0,
                            child: Container(
                              decoration: const BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: [
                                    Color(0xCC000000),
                                    Colors.transparent,
                                  ],
                                ),
                              ),
                              child: SafeArea(
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 4, vertical: 4),
                                  child: Row(
                                    children: [
                                      IconButton(
                                        onPressed: _handleBack,
                                        icon: const Icon(
                                            Icons.arrow_back_ios_new_rounded,
                                            color: Colors.white,
                                            size: 22),
                                      ),
                                      Expanded(
                                        child: Text(
                                          widget.movieTitle,
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 15,
                                            fontWeight: FontWeight.w600,
                                            shadows: [
                                              Shadow(
                                                  color: Colors.black54,
                                                  blurRadius: 6),
                                            ],
                                          ),
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                      if (_pipSupported)
                                        IconButton(
                                          tooltip: 'Picture-in-picture',
                                          onPressed: _playerReady
                                              ? () async {
                                                  final entered =
                                                      await PictureInPictureService
                                                          .enter();
                                                  if (!entered &&
                                                      context.mounted) {
                                                    ScaffoldMessenger.of(
                                                            context)
                                                        .showSnackBar(
                                                            const SnackBar(
                                                      content: Text(
                                                          'Enable picture-in-picture for Movie Hub in Android settings.'),
                                                    ));
                                                  }
                                                }
                                              : null,
                                          icon: const Icon(
                                              Icons
                                                  .picture_in_picture_alt_rounded,
                                              color: Colors.white),
                                        ),
                                      GestureDetector(
                                        onTap: _cycleFitMode,
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 10, vertical: 5),
                                          margin:
                                              const EdgeInsets.only(right: 8),
                                          decoration: BoxDecoration(
                                            color:
                                                Colors.white.withOpacity(0.18),
                                            borderRadius:
                                                BorderRadius.circular(20),
                                            border: Border.all(
                                                color: Colors.white30,
                                                width: 1),
                                          ),
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Icon(
                                                _fitMode == _FitMode.fit
                                                    ? Icons.fit_screen_rounded
                                                    : Icons.fullscreen_rounded,
                                                color: Colors.white,
                                                size: 16,
                                              ),
                                              const SizedBox(width: 4),
                                              Text(
                                                _fitMode == _FitMode.fit
                                                    ? 'Fit'
                                                    : 'Fill',
                                                style: const TextStyle(
                                                  color: Colors.white,
                                                  fontSize: 12,
                                                  fontWeight: FontWeight.w600,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),

                          // Center controls
                          Center(
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                _ControlButton(
                                  onTap: _skipBackward,
                                  icon: Icons.replay_10_rounded,
                                  size: 38,
                                ),
                                const SizedBox(width: 36),
                                _ControlButton(
                                  onTap: _togglePlay,
                                  icon: _isPlaying
                                      ? Icons.pause_circle_filled_rounded
                                      : Icons.play_circle_filled_rounded,
                                  size: 64,
                                ),
                                const SizedBox(width: 36),
                                _ControlButton(
                                  onTap: _skipForward,
                                  icon: Icons.forward_10_rounded,
                                  size: 38,
                                ),
                              ],
                            ),
                          ),

                          // Bottom bar
                          Positioned(
                            bottom: 0,
                            left: 0,
                            right: 0,
                            child: Container(
                              decoration: const BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.bottomCenter,
                                  end: Alignment.topCenter,
                                  colors: [
                                    Color(0xCC000000),
                                    Colors.transparent,
                                  ],
                                ),
                              ),
                              child: SafeArea(
                                top: false,
                                child: Padding(
                                  padding:
                                      const EdgeInsets.fromLTRB(12, 0, 12, 4),
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      // Timeline
                                      SliderTheme(
                                        data: SliderTheme.of(context).copyWith(
                                          trackHeight: 3,
                                          thumbShape:
                                              const RoundSliderThumbShape(
                                                  enabledThumbRadius: 7),
                                          overlayShape:
                                              const RoundSliderOverlayShape(
                                                  overlayRadius: 14),
                                          activeTrackColor: progressColor,
                                          inactiveTrackColor:
                                              Colors.white.withOpacity(0.3),
                                          thumbColor: progressHandleColor,
                                          overlayColor: progressHandleColor
                                              .withOpacity(0.2),
                                        ),
                                        child: Slider(
                                          value:
                                              totalSecs > 0 ? currentSecs : 0.0,
                                          min: 0,
                                          max: totalSecs > 0 ? totalSecs : 1,
                                          onChanged: (value) {
                                            // Required onChanged callback for slider
                                            // This handles real-time dragging
                                            _controller.pause();
                                            _controller.seekTo(Duration(
                                                seconds: value.toInt()));
                                          },
                                          onChangeStart: (_) =>
                                              _controller.pause(),
                                          onChangeEnd: (value) {
                                            _controller.seekTo(Duration(
                                                seconds: value.toInt()));
                                            if (_isPlaying) {
                                              Future.delayed(
                                                  const Duration(
                                                      milliseconds: 300),
                                                  _controller.play);
                                            }
                                          },
                                        ),
                                      ),
                                      // Time row
                                      Padding(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 4),
                                        child: Row(
                                          children: [
                                            Text(
                                              _formatDuration(_position),
                                              style: const TextStyle(
                                                color: Colors.white,
                                                fontSize: 12,
                                                fontWeight: FontWeight.w500,
                                              ),
                                            ),
                                            const SizedBox(width: 4),
                                            Text(
                                              '/ ${_formatDuration(_duration)}',
                                              style: TextStyle(
                                                color: Colors.white
                                                    .withOpacity(0.6),
                                                fontSize: 12,
                                              ),
                                            ),
                                            const Spacer(),
                                            _IconToggleButton(
                                              icon: Icons.brightness_6_rounded,
                                              label: 'Brightness',
                                              active: _showBrightnessSlider,
                                              onTap: () {
                                                setState(() {
                                                  _showBrightnessSlider =
                                                      !_showBrightnessSlider;
                                                  _showVolumeSlider = false;
                                                });
                                                _showControlsTemporarily();
                                              },
                                            ),
                                            const SizedBox(width: 4),
                                            _IconToggleButton(
                                              icon: _volume == 0
                                                  ? Icons.volume_off_rounded
                                                  : Icons.volume_up_rounded,
                                              label: 'Volume',
                                              active: _showVolumeSlider,
                                              onTap: () {
                                                setState(() {
                                                  _showVolumeSlider =
                                                      !_showVolumeSlider;
                                                  _showBrightnessSlider = false;
                                                });
                                                _showControlsTemporarily();
                                              },
                                            ),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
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

enum _FitMode { fit, fill }

enum _DragType { none, brightness, volume }

class _ControlButton extends StatelessWidget {
  final VoidCallback onTap;
  final IconData icon;
  final double size;

  const _ControlButton({
    required this.onTap,
    required this.icon,
    required this.size,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: Colors.black.withOpacity(0.35),
          shape: BoxShape.circle,
        ),
        padding: const EdgeInsets.all(8),
        child: Icon(icon, color: Colors.white, size: size),
      ),
    );
  }
}

class _IconToggleButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool active;
  final VoidCallback onTap;

  const _IconToggleButton({
    required this.icon,
    required this.label,
    required this.active,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: active ? Colors.white.withOpacity(0.25) : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
          border: active ? Border.all(color: Colors.white38, width: 1) : null,
        ),
        child: Icon(icon, color: Colors.white, size: 20),
      ),
    );
  }
}

class _VerticalSlider extends StatelessWidget {
  final double value;
  final IconData icon;
  final Color color;
  final String label;

  const _VerticalSlider({
    required this.value,
    required this.icon,
    required this.color,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.6),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 22),
          const SizedBox(height: 8),
          SizedBox(
            height: 120,
            child: RotatedBox(
              quarterTurns: -1,
              child: SliderTheme(
                data: SliderTheme.of(context).copyWith(
                  trackHeight: 3,
                  thumbShape:
                      const RoundSliderThumbShape(enabledThumbRadius: 6),
                  overlayShape:
                      const RoundSliderOverlayShape(overlayRadius: 12),
                  activeTrackColor: color,
                  inactiveTrackColor: Colors.white24,
                  thumbColor: Colors.white,
                ),
                child: Slider(
                  value: value,
                  onChanged: (_) {},
                ),
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            label,
            style: TextStyle(
                color: color, fontSize: 11, fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }
}
