import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:movie_hub/presentation/providers/movie_provider.dart';
import 'package:movie_hub/presentation/providers/onboarding_provider.dart';
import 'package:movie_hub/presentation/screens/onboarding_screen.dart';
import 'package:movie_hub/presentation/screens/main_navigation_screen.dart';
import 'package:movie_hub/core/constants/app_colors.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {
  late AnimationController _entryController;
  late AnimationController _progressController;

  late Animation<double> _fadeIn;
  late Animation<double> _progressValue;

  final List<String> _loadingLines = [
    'Finding great movies...',
    'Getting things ready...',
    'Almost there...',
    'Enjoy the show!',
  ];

  final List<bool> _lineVisible = [false, false, false, false];
  int _currentLineIndex = 0;
  bool _isInitialized = false;

  @override
  void initState() {
    super.initState();
    _setupAnimations();
    _startSequence();
  }

  void _setupAnimations() {
    _entryController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );

    _fadeIn = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _entryController, curve: Curves.easeOut),
    );

    _progressController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2500),
    );

    _progressValue = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _progressController, curve: Curves.easeInOut),
    );
  }

  Future<void> _startSequence() async {
    await Future.delayed(const Duration(milliseconds: 100));
    _entryController.forward();
    _progressController.forward();
    _tickLines();
    _initializeDataInBackground();
  }

  Future<void> _initializeDataInBackground() async {
    if (_isInitialized) return;
    _isInitialized = true;

    final movieProvider = context.read<MovieProvider>();

    if (movieProvider.isDataLoaded) {
      debugPrint('📦 Splash: Using cached data, navigating quickly');
      await Future.delayed(const Duration(milliseconds: 300));
      _navigateToNextScreen();
      return;
    }

    debugPrint('🌐 Splash: Loading fresh data...');

    // ✅ FIX: await initialize() in parallel with a minimum 1s splash so that
    // _recommendedMovies is fully built BEFORE HomeScreen opens.
    // Previously this was fire-and-forget (.then()) which caused the hero
    // slideshow to render empty and fill in ~800ms after navigation.
    await Future.wait([
      movieProvider.initialize(forceRefresh: false).catchError((e) {
        debugPrint('❌ Splash: Error loading data: $e');
      }),
      Future.delayed(const Duration(milliseconds: 1000)),
    ]);

    debugPrint('✅ Splash: Data + recommendations ready — navigating');

    if (_progressController.value < 1.0) {
      _progressController.forward(from: _progressController.value);
      await Future.delayed(const Duration(milliseconds: 200));
    }

    _navigateToNextScreen();
  }

  void _navigateToNextScreen() {
    if (!mounted) return;

    final onboardingProvider = context.read<OnboardingProvider>();

    Navigator.pushReplacement(
      context,
      PageRouteBuilder(
        pageBuilder: (_, __, ___) => onboardingProvider.hasCompletedOnboarding
            ? const MainNavigationScreen()
            : const OnboardingScreen(),
        transitionDuration: const Duration(milliseconds: 400),
        transitionsBuilder: (_, anim, __, child) => FadeTransition(
          opacity: CurvedAnimation(parent: anim, curve: Curves.easeOut),
          child: child,
        ),
      ),
    );
  }

  Future<void> _tickLines() async {
    for (int i = 0; i < _loadingLines.length; i++) {
      if (!mounted) return;
      await Future.delayed(const Duration(milliseconds: 500));
      if (!mounted) return;
      setState(() {
        _lineVisible[i] = true;
        _currentLineIndex = i;
      });
    }
  }

  @override
  void dispose() {
    _entryController.dispose();
    _progressController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      resizeToAvoidBottomInset: false,
      backgroundColor: AppColors.lightPrimary,
      body: SafeArea(
        child: FadeTransition(
          opacity: _fadeIn,
          child: LayoutBuilder(
            builder: (context, constraints) {
              return SingleChildScrollView(
                physics: const NeverScrollableScrollPhysics(),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    minHeight: constraints.maxHeight,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 32),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        SizedBox(height: constraints.maxHeight * 0.12),
                        // Brand Section
                        _buildBrand(),
                        SizedBox(height: constraints.maxHeight * 0.08),
                        // Loading Lines
                        _buildLoadingLines(),
                        const SizedBox(height: 32),
                        // Progress Bar with Percentage
                        _buildProgressBar(),
                        SizedBox(height: constraints.maxHeight * 0.06),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildBrand() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      mainAxisSize: MainAxisSize.min,
      children: [
        // App Logo with REDUCED subtle shadow
        Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.08), // Reduced from 0.2 to 0.08
                blurRadius: 12, // Reduced from 20 to 12
                offset: const Offset(0, 4), // Reduced from 8 to 4
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(24),
            child: Image.asset(
              'assets/icons/app_icon_white_color.png',
              width: 100,
              height: 100,
              errorBuilder: (context, error, stackTrace) {
                return Container(
                  width: 100,
                  height: 100,
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: Icon(
                    Icons.movie_filter_outlined,
                    size: 50,
                    color: Colors.white.withOpacity(0.9),
                  ),
                );
              },
            ),
          ),
        ),
        const SizedBox(height: 28),
        // App Name
        const Text(
          'MOVIE HUB',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontFamily: 'DarkGrotesque',
            fontSize: 30,
            fontWeight: FontWeight.w700,
            color: Colors.white,
            letterSpacing: 8.0,
            height: 1.1,
          ),
        ),
        const SizedBox(height: 14),
        // Divider
        Container(
          width: 40,
          height: 2,
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.3),
            borderRadius: BorderRadius.circular(1),
          ),
        ),
        const SizedBox(height: 14),
        // Tagline
        Text(
          'Your cinematic universe',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontFamily: 'DarkGrotesque',
            fontSize: 14,
            fontWeight: FontWeight.w400,
            color: Colors.white.withOpacity(0.55),
            letterSpacing: 1.6,
          ),
        ),
      ],
    );
  }

  Widget _buildLoadingLines() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      mainAxisSize: MainAxisSize.min,
      children: List.generate(_loadingLines.length, (i) {
        final isActive = i == _currentLineIndex && _lineVisible[i];
        final isDone = _lineVisible[i] && i < _currentLineIndex;
        final isHidden = !_lineVisible[i];

        return AnimatedOpacity(
          opacity: isHidden ? 0.0 : (isActive ? 1.0 : 0.35),
          duration: const Duration(milliseconds: 400),
          curve: Curves.easeOut,
          child: Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                // Animated dot indicator
                AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  width: isActive ? 6 : 4,
                  height: isActive ? 6 : 4,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: isDone
                        ? Colors.white.withOpacity(0.3)
                        : isActive
                        ? Colors.white
                        : Colors.transparent,
                    boxShadow: isActive
                        ? [
                      BoxShadow(
                        color: Colors.white.withOpacity(0.4),
                        blurRadius: 6,
                        spreadRadius: 1,
                      ),
                    ]
                        : null,
                  ),
                ),
                const SizedBox(width: 14),
                // Loading text
                Text(
                  _loadingLines[i],
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: 'DarkGrotesque',
                    fontSize: 14,
                    fontWeight: isActive ? FontWeight.w600 : FontWeight.w400,
                    color: Colors.white,
                    letterSpacing: 0.3,
                  ),
                ),
                // Check icon for completed lines
                if (isDone) ...[
                  const SizedBox(width: 10),
                  Icon(
                    Icons.check_circle_rounded,
                    size: 16,
                    color: Colors.white.withOpacity(0.5),
                  ),
                ],
              ],
            ),
          ),
        );
      }),
    );
  }

  Widget _buildProgressBar() {
    return AnimatedBuilder(
      animation: _progressValue,
      builder: (_, __) {
        final percentage = (_progressValue.value * 100).toInt().clamp(0, 100);

        return Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            // Progress Bar
            ClipRRect(
              borderRadius: BorderRadius.circular(3),
              child: Stack(
                children: [
                  // Background track
                  Container(
                    height: 3,
                    width: 220,
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                  // Progress fill with gradient
                  Container(
                    height: 3,
                    width: 220 * _progressValue.value.clamp(0.0, 1.0),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          Colors.white.withOpacity(0.6),
                          Colors.white.withOpacity(0.95),
                        ],
                      ),
                      borderRadius: BorderRadius.circular(3),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.white.withOpacity(0.2), // Reduced from 0.3
                          blurRadius: 3, // Reduced from 4
                          offset: const Offset(0, 1),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            // Percentage Text
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  '$percentage',
                  style: TextStyle(
                    fontFamily: 'DarkGrotesque',
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: Colors.white.withOpacity(0.9),
                    letterSpacing: 1.0,
                  ),
                ),
                Text(
                  '%',
                  style: TextStyle(
                    fontFamily: 'DarkGrotesque',
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: Colors.white.withOpacity(0.5),
                  ),
                ),
              ],
            ),
          ],
        );
      },
    );
  }
}