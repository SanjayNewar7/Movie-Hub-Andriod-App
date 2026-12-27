import 'dart:async';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:movie_hub/presentation/providers/movie_provider.dart';
import 'package:movie_hub/presentation/screens/home_screen.dart';
import 'package:movie_hub/presentation/screens/watchlist_screen.dart';
import 'package:movie_hub/presentation/screens/favorites_screen.dart';
import 'package:movie_hub/presentation/screens/settings_screen.dart';
import 'package:movie_hub/core/constants/app_colors.dart';
import 'package:movie_hub/data/services/movie_reminder_service.dart';

class MainNavigationScreen extends StatefulWidget {
  const MainNavigationScreen({super.key});

  @override
  State<MainNavigationScreen> createState() => _MainNavigationScreenState();
}

class _MainNavigationScreenState extends State<MainNavigationScreen>
    with TickerProviderStateMixin, WidgetsBindingObserver {
  int _currentIndex = 0;
  int _previousIndex = 0;
  MovieProvider? _movieProvider;
  int _lastCatalogCount = 0;
  bool _notificationsReady = false;

  late final AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;

  final List<Widget> _screens = const [
    HomeScreen(),
    WatchlistScreen(),
    FavoritesScreen(),
    SettingsScreen(),
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    // ── Ensure movie data is loaded regardless of navigation path ──────────
    // SplashScreen calls initialize() normally, but when the user arrives here
    // directly from OnboardingScreen, SplashScreen is skipped and the provider
    // is empty. This single call is a no-op when data is already loaded
    // (isDataLoaded guard inside initialize()), so it's safe to always run.
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final movieProvider = context.read<MovieProvider>();
      _movieProvider = movieProvider;
      movieProvider.addListener(_onCatalogChanged);
      await movieProvider.initialize();
      if (!mounted) return;
      _lastCatalogCount = movieProvider.allMovies.length;
      MovieReminderService.instance.setNavigationReady(true);
      await MovieReminderService.instance.openPending();
      // The catalog refresh finishes shortly after the first screen paints.
      // Schedule from the complete list without competing with poster loading.
      await Future<void>.delayed(const Duration(seconds: 7));
      if (!mounted) return;
      _lastCatalogCount = movieProvider.allMovies.length;
      await MovieReminderService.instance.syncFromMovies(
        movieProvider.allMovies,
        requestPermission: true,
      );
      if (!mounted) return;
      _notificationsReady = true;
      _onCatalogChanged();
    });

    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 220),
    );
    _buildAnimations(forward: true);
    _animationController.forward();
  }

  void _buildAnimations({required bool forward}) {
    _fadeAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeOut,
    ));

    final isMovingRight = _currentIndex > _previousIndex;
    _slideAnimation = Tween<Offset>(
      begin: Offset(isMovingRight ? 0.06 : -0.06, 0),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeOutCubic,
    ));
  }

  void _onTabSelected(int index) {
    if (index == _currentIndex) return;
    setState(() {
      _previousIndex = _currentIndex;
      _currentIndex = index;
    });
    _buildAnimations(forward: true);
    _animationController.forward(from: 0);
  }

  @override
  void dispose() {
    MovieReminderService.instance.setNavigationReady(false);
    _movieProvider?.removeListener(_onCatalogChanged);
    WidgetsBinding.instance.removeObserver(this);
    _animationController.dispose();
    super.dispose();
  }

  void _onCatalogChanged() {
    final provider = _movieProvider;
    if (!_notificationsReady) return;
    if (provider == null || provider.allMovies.length == _lastCatalogCount)
      return;
    _lastCatalogCount = provider.allMovies.length;
    if (_lastCatalogCount > 0) {
      unawaited(
          MovieReminderService.instance.syncFromMovies(provider.allMovies));
      unawaited(MovieReminderService.instance.openPending());
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      context.read<MovieProvider>().initialize();
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;
    final primaryColor =
        isDarkMode ? AppColors.darkPrimary : AppColors.lightPrimary;

    return Scaffold(
      extendBody: true,
      backgroundColor: Colors.transparent,
      body: AnimatedBuilder(
        animation: _animationController,
        builder: (context, child) {
          return FadeTransition(
            opacity: _fadeAnimation,
            child: SlideTransition(
              position: _slideAnimation,
              child: IndexedStack(
                index: _currentIndex,
                children: _screens,
              ),
            ),
          );
        },
      ),
      bottomNavigationBar: _BlurBottomNav(
        currentIndex: _currentIndex,
        onTap: _onTabSelected,
        isDarkMode: isDarkMode,
        primaryColor: primaryColor,
      ),
    );
  }
}

// ── Blurred Bottom Navigation Bar ────────────────────────────────────────────

class _BlurBottomNav extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;
  final bool isDarkMode;
  final Color primaryColor;

  const _BlurBottomNav({
    required this.currentIndex,
    required this.onTap,
    required this.isDarkMode,
    required this.primaryColor,
  });

  static const _items = [
    _NavItem(
        icon: Icons.home_outlined,
        activeIcon: Icons.home_rounded,
        label: 'Home'),
    _NavItem(
        icon: Icons.watch_later_outlined,
        activeIcon: Icons.watch_later_rounded,
        label: 'Watch Later'),
    _NavItem(
        icon: Icons.favorite_border_rounded,
        activeIcon: Icons.favorite_rounded,
        label: 'Favourites'),
    _NavItem(
        icon: Icons.settings_outlined,
        activeIcon: Icons.settings_rounded,
        label: 'Settings'),
  ];

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
      child: BackdropFilter(
        filter: ImageFilter.blur(
          sigmaX: 30, // Increased blur
          sigmaY: 30, // Increased blur
        ),
        child: Container(
          decoration: BoxDecoration(
            // Reduced opacity for more visible blur
            color: isDarkMode
                ? const Color(0xFF1C1C1E).withOpacity(0.7) // 70% opacity
                : Colors.white.withOpacity(0.7), // 70% opacity
            borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
            border: Border(
              top: BorderSide(
                color: isDarkMode
                    ? Colors.white.withOpacity(0.08)
                    : Colors.black.withOpacity(0.08),
                width: 0.5,
              ),
            ),
          ),
          child: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: List.generate(_items.length, (index) {
                  return _NavTabItem(
                    item: _items[index],
                    isSelected: currentIndex == index,
                    onTap: () => onTap(index),
                    isDarkMode: isDarkMode,
                    primaryColor: primaryColor,
                  );
                }),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ── Navigation Item Model ─────────────────────────────────────────────────────

class _NavItem {
  final IconData icon;
  final IconData activeIcon;
  final String label;
  const _NavItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
  });
}

// ── Animated Navigation Tab Item ─────────────────────────────────────────────

class _NavTabItem extends StatefulWidget {
  final _NavItem item;
  final bool isSelected;
  final VoidCallback onTap;
  final bool isDarkMode;
  final Color primaryColor;

  const _NavTabItem({
    required this.item,
    required this.isSelected,
    required this.onTap,
    required this.isDarkMode,
    required this.primaryColor,
  });

  @override
  State<_NavTabItem> createState() => _NavTabItemState();
}

class _NavTabItemState extends State<_NavTabItem>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _scaleAnim;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 280),
    );
    _scaleAnim = Tween<double>(begin: 1.0, end: 1.12).animate(
      CurvedAnimation(parent: _ctrl, curve: Curves.easeOutBack),
    );

    if (widget.isSelected) _ctrl.forward();
  }

  @override
  void didUpdateWidget(_NavTabItem old) {
    super.didUpdateWidget(old);
    if (widget.isSelected && !old.isSelected) {
      _ctrl.forward(from: 0);
    } else if (!widget.isSelected && old.isSelected) {
      _ctrl.reverse();
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: widget.onTap,
      behavior: HitTestBehavior.opaque,
      child: AnimatedBuilder(
        animation: _ctrl,
        builder: (context, _) {
          final iconColor = widget.isSelected
              ? (widget.isDarkMode ? Colors.white : widget.primaryColor)
              : (widget.isDarkMode ? Colors.grey[500]! : Colors.grey[500]!);

          final labelColor = widget.isSelected
              ? (widget.isDarkMode ? Colors.white : widget.primaryColor)
              : (widget.isDarkMode ? Colors.grey[500]! : Colors.grey[500]!);

          return SizedBox(
            width: 80,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Animated pill indicator
                ScaleTransition(
                  scale: _scaleAnim,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 280),
                    curve: Curves.easeOutCubic,
                    height: 34,
                    width: widget.isSelected ? 58 : 34,
                    decoration: BoxDecoration(
                      color: widget.isSelected
                          ? widget.primaryColor
                              .withOpacity(widget.isDarkMode ? 0.25 : 0.12)
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(17),
                    ),
                    child: Center(
                      child: Icon(
                        widget.isSelected
                            ? widget.item.activeIcon
                            : widget.item.icon,
                        size: 22,
                        color: iconColor,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 3),
                // Label
                AnimatedDefaultTextStyle(
                  duration: const Duration(milliseconds: 200),
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight:
                        widget.isSelected ? FontWeight.w700 : FontWeight.w400,
                    color: labelColor,
                    letterSpacing: widget.isSelected ? 0.2 : 0,
                  ),
                  child: Text(widget.item.label),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
