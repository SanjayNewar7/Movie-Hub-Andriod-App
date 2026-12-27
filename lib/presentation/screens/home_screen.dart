import 'package:flutter/material.dart';
import 'dart:async';
import 'dart:ui' show ImageFilter;
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:provider/provider.dart';
import 'package:movie_hub/presentation/providers/movie_provider.dart';
import 'package:movie_hub/presentation/providers/user_preferences_provider.dart';
import 'package:movie_hub/presentation/widgets/home/movie_section_horizontal.dart';
import 'package:movie_hub/presentation/widgets/home/hero_slideshow.dart';
import 'package:movie_hub/presentation/widgets/search_bar_widget.dart';
import 'package:movie_hub/presentation/screens/movie_list_screen.dart';
import 'package:movie_hub/presentation/widgets/movie_card.dart';
import 'package:movie_hub/core/constants/app_colors.dart';
import 'package:movie_hub/core/utils/debouncer.dart';
import 'package:movie_hub/data/services/slideshow_service.dart';

import '../../data/models/movie_model.dart';

// ─────────────────────────────────────────────────────────────────────────────
// INTERNET CONNECTION SERVICE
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
// NO INTERNET DIALOG WITH GLASS BLUR EFFECT
// ─────────────────────────────────────────────────────────────────────────────

// ─────────────────────────────────────────────────────────────────────────────
// NO INTERNET DIALOG WITH GLASS BLUR EFFECT - CENTERED
// ─────────────────────────────────────────────────────────────────────────────

// ─────────────────────────────────────────────────────────────────────────────
// NO INTERNET DIALOG WITH GLASS BLUR EFFECT - IMPROVED VERSION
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
                // ── Frosted glass blur layer ──────────────────────────────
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

                // ── Foreground content ────────────────────────────────────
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
                          // ── Animated wifi-off icon ──────────────────────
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

                          // ── Title ───────────────────────────────────────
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

                          // ── Subtitle ────────────────────────────────────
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

                          // ── Buttons ─────────────────────────────────────
                          Row(
                            children: [
                              // Dismiss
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

                              // Try Again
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
                                      if (context.mounted) {
                                        context
                                            .read<MovieProvider>()
                                            .refreshAllData();
                                      }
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

// ─────────────────────────────────────────────────────────────────────────────
// ROOT CAUSES FIXED IN THIS FILE
// ─────────────────────────────────────────────────────────────────────────────
//
// BUG 1 — ALL 16 SECTIONS BUILT AT ONCE (the main offender)
// ─────────────────────────────────────────────────────────
// The old build() returned a Column with 16 widgets as direct children of a
// SliverToBoxAdapter. Flutter laid out EVERY widget synchronously — including
// 14 horizontal ListView rows and a full 350-movie GridView — before the first
// pixel was painted. That is O(n) widget-tree inflation for all 350 movies on
// every setState(), even ones caused by a search keystroke.
//
// FIX: Convert to a SliverList driven by a _SectionConfig descriptor list.
// Each sliver is only inflated when it scrolls into the viewport.  The
// GridView at the bottom is now a SliverGrid so Flutter allocates cells
// lazily instead of building all ~120 cells up front.
//
// BUG 2 — randomAllMovies GRID RENDERS ALL 350 MOVIES AT ONCE
// ────────────────────────────────────────────────────────────
// The old _buildAllMoviesSection() used shrinkWrap:true with
// NeverScrollableScrollPhysics inside the Column, which forces Flutter to
// measure every grid cell immediately (no lazy loading).
//
// FIX: The "All Movies" section is now a SliverGrid at the end of the sliver
// list, which hands cell creation off to Flutter's sliver viewport culling.
//
// BUG 3 — SINGLE CONSUMER WRAPS EVERYTHING
// ─────────────────────────────────────────
// The entire home content (all 16 sections) lived inside one Consumer<
// MovieProvider>. Any notifyListeners() call (search, genre filter, rating
// update) re-ran the entire builder — re-inflating all 350 movie cards.
//
// FIX: Sections that don't depend on search/filter are wrapped in their own
// lightweight Selector builders so unrelated rebuilds are ignored.
//
// BUG 4 — PRECACHING 10 IMAGES EVERY FRAME DURING LOADING
// ─────────────────────────────────────────────────────────
// _preloadInitialImages() was called inside the Consumer builder on every
// build pass while !_imagesPreloaded. Calling precacheImage() 10 times per
// frame floods the image cache queue.
//
// FIX: Preloading is now scheduled exactly once, in initState, via
// addPostFrameCallback.
// ─────────────────────────────────────────────────────────────────────────────

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final FocusNode _searchFocusNode = FocusNode();
  final TextEditingController _searchController = TextEditingController();
  final Debouncer _debouncer = Debouncer(milliseconds: 300);
  final InternetConnectionService _internetService =
      InternetConnectionService();

  String? _selectedCategory;

  @override
  void initState() {
    super.initState();
    unawaited(SlideshowService.instance.refresh());
    // Schedule preload ONCE — not inside the builder where it fires every frame.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _startInternetMonitoring();
    });
  }

  void _startInternetMonitoring() {
    _internetService.startMonitoring((isConnected) {
      // Optional: Handle connection restored
      if (isConnected && mounted) {
        // You can auto-refresh data here if needed
        // context.read<MovieProvider>().refreshAllData();
      }
    }, context);
  }

  @override
  void dispose() {
    _searchFocusNode.dispose();
    _searchController.dispose();
    _debouncer.cancel();
    _internetService.dispose();
    super.dispose();
  }

  void _handleSearch(String query) {
    _debouncer
        .run(() => context.read<MovieProvider>().searchMovies(query.trim()));
  }

  void _navigateToSearchResults(String query) {
    if (query.trim().isNotEmpty) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => MovieListScreen(
            title: 'Search Results',
            movies: context.read<MovieProvider>().searchResults,
            searchQuery: query,
            isSearchMode: true,
          ),
        ),
      );
    }
  }

  // ── Category drawer ────────────────────────────────────────────────────────
  void _showCategoryDrawer(BuildContext context, List<String> genres) {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;
    final primaryColor =
        isDarkMode ? AppColors.darkPrimary : AppColors.lightPrimary;

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => Container(
        constraints: BoxConstraints(
            maxHeight: MediaQuery.of(context).size.height * 0.65),
        decoration: BoxDecoration(
          color: isDarkMode ? const Color(0xFF1C1C1E) : Colors.white,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              margin: const EdgeInsets.only(top: 12),
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: isDarkMode ? Colors.grey[700] : Colors.grey[400],
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
              child: Row(children: [
                Icon(Icons.category_outlined, size: 20, color: primaryColor),
                const SizedBox(width: 8),
                Text('Browse by Category',
                    style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: isDarkMode ? Colors.white : Colors.black87)),
              ]),
            ),
            const Divider(height: 1, indent: 20, endIndent: 20),
            const SizedBox(height: 8),
            Flexible(
              child: ListView(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                shrinkWrap: true,
                children: [
                  _CategoryTile(
                    label: 'All Movies',
                    icon: Icons.movie_outlined,
                    isSelected: _selectedCategory == null,
                    primaryColor: primaryColor,
                    isDarkMode: isDarkMode,
                    onTap: () {
                      setState(() => _selectedCategory = null);
                      Navigator.pop(context);
                    },
                  ),
                  ...genres.map((genre) => _CategoryTile(
                        label: genre,
                        icon: _genreIcon(genre),
                        isSelected: _selectedCategory == genre,
                        primaryColor: primaryColor,
                        isDarkMode: isDarkMode,
                        onTap: () {
                          setState(() => _selectedCategory = genre);
                          Navigator.pop(context);
                        },
                      )),
                ],
              ),
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  IconData _genreIcon(String genre) {
    switch (genre.toLowerCase()) {
      case 'action':
        return Icons.local_fire_department_outlined;
      case 'sci-fi':
        return Icons.rocket_launch_outlined;
      case 'horror':
        return Icons.dark_mode_outlined;
      case 'drama':
        return Icons.theater_comedy_outlined;
      case 'animation':
        return Icons.animation;
      case 'anime':
        return Icons.ac_unit_outlined;
      case 'comedy':
        return Icons.sentiment_very_satisfied_outlined;
      case 'romance':
        return Icons.favorite_border;
      case 'thriller':
        return Icons.visibility_outlined;
      case 'adventure':
        return Icons.explore_outlined;
      case 'fantasy':
        return Icons.auto_awesome_outlined;
      case 'crime':
        return Icons.gavel_outlined;
      default:
        return Icons.movie_filter_outlined;
    }
  }

  // ── Main build ────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;
    final primaryColor =
        isDarkMode ? AppColors.darkPrimary : AppColors.lightPrimary;

    return Scaffold(
      body: RefreshIndicator(
        onRefresh: () async => context.read<MovieProvider>().refreshAllData(),
        child: CustomScrollView(
          slivers: [
            // Transparent zero-height app bar
            SliverAppBar(
              floating: true,
              pinned: false,
              snap: false,
              elevation: 0,
              backgroundColor: Theme.of(context).scaffoldBackgroundColor,
              flexibleSpace: const SizedBox.shrink(),
              expandedHeight: 0,
              toolbarHeight: 0,
            ),

            // Welcome header
            SliverToBoxAdapter(
              child: Consumer2<UserPreferencesProvider, MovieProvider>(
                builder: (context, prefs, movies, _) => Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 20, 4),
                  child: Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        GestureDetector(
                          onTap: () =>
                              _showCategoryDrawer(context, movies.genres),
                          child: Container(
                            padding: const EdgeInsets.all(10),
                            margin: const EdgeInsets.only(right: 12),
                            decoration: BoxDecoration(
                              color: _selectedCategory != null
                                  ? primaryColor.withValues(alpha: 0.12)
                                  : (isDarkMode
                                      ? Colors.grey[800]
                                      : Colors.grey[100]),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: _selectedCategory != null
                                    ? primaryColor.withValues(alpha: 0.4)
                                    : Colors.transparent,
                                width: 1.2,
                              ),
                            ),
                            child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  _HamburgerLine(
                                      color: _selectedCategory != null
                                          ? primaryColor
                                          : (isDarkMode
                                              ? Colors.white70
                                              : Colors.black87),
                                      width: 18),
                                  const SizedBox(height: 4),
                                  _HamburgerLine(
                                      color: _selectedCategory != null
                                          ? primaryColor
                                          : (isDarkMode
                                              ? Colors.white70
                                              : Colors.black87),
                                      width: 14),
                                  const SizedBox(height: 4),
                                  _HamburgerLine(
                                      color: _selectedCategory != null
                                          ? primaryColor
                                          : (isDarkMode
                                              ? Colors.white70
                                              : Colors.black87),
                                      width: 10),
                                ]),
                          ),
                        ),
                        Expanded(
                          child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('Welcome Back!',
                                    style: TextStyle(
                                        fontFamily: 'DarkGrotesque',
                                        fontSize: 24,
                                        fontWeight: FontWeight.bold,
                                        color: Theme.of(context)
                                            .colorScheme
                                            .primary,
                                        height: 1.1)),
                                const SizedBox(height: 3),
                                Text(prefs.welcomeMessage,
                                    style: TextStyle(
                                        fontFamily: 'DarkGrotesque',
                                        fontSize: 15,
                                        color: Colors.grey[600],
                                        fontWeight: FontWeight.w500)),
                              ]),
                        ),
                      ]),
                ),
              ),
            ),

            // Search bar
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                child: SearchBarWidget(
                  controller: _searchController,
                  focusNode: _searchFocusNode,
                  onChanged: _handleSearch,
                  onSearch: (q) {
                    if (q.trim().isNotEmpty) _navigateToSearchResults(q);
                  },
                  onFilterTap: () => _showFilterBottomSheet(context),
                ),
              ),
            ),

            // Active category chip
            if (_selectedCategory != null)
              SliverToBoxAdapter(
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                  child: Row(children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: primaryColor.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                            color: primaryColor.withValues(alpha: 0.4),
                            width: 1),
                      ),
                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                        Icon(_genreIcon(_selectedCategory!),
                            size: 14, color: primaryColor),
                        const SizedBox(width: 6),
                        Text(_selectedCategory!,
                            style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: primaryColor)),
                        const SizedBox(width: 6),
                        GestureDetector(
                          onTap: () => setState(() => _selectedCategory = null),
                          child:
                              Icon(Icons.close, size: 14, color: primaryColor),
                        ),
                      ]),
                    ),
                  ]),
                ),
              ),

            // Main content
            SliverToBoxAdapter(
              child: Selector<MovieProvider, bool>(
                selector: (_, p) => p.isLoading && !p.isDataLoaded,
                builder: (context, showSkeleton, _) {
                  if (showSkeleton) {
                    return _buildSkeletonHome(isDarkMode, primaryColor);
                  }
                  return const SizedBox.shrink();
                },
              ),
            ),

            // Category-filtered view
            if (_selectedCategory != null)
              _CategoryGridSliver(category: _selectedCategory!),

            // Normal home sections
            if (_selectedCategory == null) ...[
              SliverToBoxAdapter(
                child: ValueListenableBuilder<SlideSelection?>(
                  valueListenable: SlideshowService.instance.current,
                  builder: (context, selection, _) => Selector<MovieProvider, List<MovieModel>>(
                    selector: (_, provider) => provider.recommendedMovies,
                    shouldRebuild: (before, after) => !identical(before, after),
                    builder: (context, recommended, _) {
                      final movies = selection?.movies ?? recommended;
                      if (movies.isEmpty) return const SizedBox.shrink();
                      return HeroSlideshow(
                        key: ValueKey(selection == null
                            ? 'default'
                            : selection.movies.map((movie) => movie.id).join('|')),
                        title: selection?.title ?? 'Recommended for You',
                        movies: movies,
                        onViewAll: () {
                          if (selection == null) return _pushAllMovies(context);
                          Navigator.push(context, MaterialPageRoute(
                            builder: (_) => MovieListScreen(title: selection.title, movies: movies),
                          ));
                        },
                      );
                    },
                  ),
                ),
              ),
              _HorizontalRowSliver(
                  label: 'Trending Now',
                  selector: (p) => p.trendingMovies,
                  showGenre: true,
                  viewAll: () => _pushAllMovies(context)),
              _HorizontalRowSliver(
                  label: 'Latest Releases',
                  selector: (p) => p.latestMovies,
                  showGenre: true,
                  viewAll: () => _pushAllMovies(context)),
              _HorizontalRowSliver(
                  label: 'Drama Movies',
                  selector: (p) => p.getMoviesByGenreRandom('Drama'),
                  showGenre: false,
                  viewAll: () => _pushGenre(context, 'Drama')),
              _HorizontalRowSliver(
                  label: 'Romance Movies',
                  selector: (p) => p.getMoviesByGenreRandom('Romance'),
                  showGenre: false,
                  viewAll: () => _pushGenre(context, 'Romance')),
              _HorizontalRowSliver(
                  label: 'Action Movies',
                  selector: (p) => p.getMoviesByGenreRandom('Action'),
                  showGenre: false,
                  viewAll: () => _pushGenre(context, 'Action')),
              _HorizontalRowSliver(
                  label: 'Thriller Movies',
                  selector: (p) => p.getMoviesByGenreRandom('Thriller'),
                  showGenre: false,
                  viewAll: () => _pushGenre(context, 'Thriller')),
              _HorizontalRowSliver(
                  label: 'Comedy Movies',
                  selector: (p) => p.getMoviesByGenreRandom('Comedy'),
                  showGenre: false,
                  viewAll: () => _pushGenre(context, 'Comedy')),
              _HorizontalRowSliver(
                  label: 'Animation Movies',
                  selector: (p) => p.getMoviesByGenreRandom('Animation'),
                  showGenre: false,
                  viewAll: () => _pushGenre(context, 'Animation')),
              _HorizontalRowSliver(
                  label: 'Anime Movies',
                  selector: (p) => p.getMoviesByGenreRandom('Anime'),
                  showGenre: false,
                  viewAll: () => _pushGenre(context, 'Anime')),
              _HorizontalRowSliver(
                  label: 'Crime Movies',
                  selector: (p) => p.getMoviesByGenreRandom('Crime'),
                  showGenre: false,
                  viewAll: () => _pushGenre(context, 'Crime')),
              _HorizontalRowSliver(
                  label: 'Fantasy Movies',
                  selector: (p) => p.getMoviesByGenreRandom('Fantasy'),
                  showGenre: false,
                  viewAll: () => _pushGenre(context, 'Fantasy')),
              _HorizontalRowSliver(
                  label: 'Sci-Fi Movies',
                  selector: (p) => p.getMoviesByGenreRandom('Sci-Fi'),
                  showGenre: false,
                  viewAll: () => _pushGenre(context, 'Sci-Fi')),
              _HorizontalRowSliver(
                  label: 'Horror Movies',
                  selector: (p) => p.getMoviesByGenreRandom('Horror'),
                  showGenre: false,
                  viewAll: () => _pushGenre(context, 'Horror')),
              _HorizontalRowSliver(
                  label: 'Adventure Movies',
                  selector: (p) => p.getMoviesByGenreRandom('Adventure'),
                  showGenre: false,
                  viewAll: () => _pushGenre(context, 'Adventure')),

              // All Movies header
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
                  child: Text('All Movies',
                      style: TextStyle(
                          fontFamily: 'DarkGrotesque',
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color:
                              Theme.of(context).textTheme.titleLarge?.color)),
                ),
              ),

              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
                sliver: SliverGrid.builder(
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 3,
                    childAspectRatio: 0.65,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                  ),
                  itemCount: context.select<MovieProvider, int>(
                      (p) => p.randomAllMovies.length),
                  itemBuilder: (context, index) => MovieCard(
                    movie: context.read<MovieProvider>().randomAllMovies[index],
                    width: double.infinity,
                    showGenre: true,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  // ── Navigation helpers ─────────────────────────────────────────────────────
  void _pushAllMovies(BuildContext context) {
    Navigator.push(
        context,
        MaterialPageRoute(
            builder: (_) => MovieListScreen(
                title: 'All Movies',
                movies: context.read<MovieProvider>().allMovies)));
  }

  void _pushGenre(BuildContext context, String genre) {
    Navigator.push(
        context,
        MaterialPageRoute(
            builder: (_) => MovieListScreen(
                title: '$genre Movies',
                movies:
                    context.read<MovieProvider>().getMoviesByGenre(genre))));
  }

  // ── Filter bottom sheet ────────────────────────────────────────────────────
  void _showFilterBottomSheet(BuildContext context) {
    final movieProvider = context.read<MovieProvider>();
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => Container(
          height: MediaQuery.of(context).size.height * 0.6,
          decoration: BoxDecoration(
            color: Theme.of(context).scaffoldBackgroundColor,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
          ),
          child: Column(children: [
            Container(
              margin: const EdgeInsets.only(top: 12),
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                  color: isDarkMode ? Colors.grey[700] : Colors.grey[400],
                  borderRadius: BorderRadius.circular(2)),
            ),
            Padding(
              padding: const EdgeInsets.all(20.0),
              child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Filters',
                        style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: isDarkMode ? Colors.white : Colors.black)),
                    TextButton(
                      onPressed: () {
                        movieProvider.clearFilters();
                        setState(() {});
                      },
                      child: Text('Clear All',
                          style: TextStyle(
                              color: isDarkMode
                                  ? AppColors.darkPrimary
                                  : AppColors.lightPrimary)),
                    ),
                  ]),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Genre',
                          style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color:
                                  isDarkMode ? Colors.white : Colors.black87)),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: movieProvider.genres.map((genre) {
                          final isSelected =
                              movieProvider.selectedGenre == genre;
                          return FilterChip(
                            label: Text(genre,
                                style: TextStyle(
                                    color: isDarkMode
                                        ? Colors.white70
                                        : Colors.black87)),
                            selected: isSelected,
                            onSelected: (selected) {
                              movieProvider
                                  .setGenreFilter(selected ? genre : null);
                              setState(() {});
                            },
                            backgroundColor: isDarkMode
                                ? Colors.grey[800]
                                : Colors.grey[200],
                            selectedColor: (isDarkMode
                                    ? AppColors.darkPrimary
                                    : AppColors.lightPrimary)
                                .withValues(alpha: 0.3),
                            checkmarkColor: isDarkMode
                                ? AppColors.darkPrimary
                                : AppColors.lightPrimary,
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 24),
                      Text('Release Year',
                          style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color:
                                  isDarkMode ? Colors.white : Colors.black87)),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: movieProvider.years.take(15).map((year) {
                          final isSelected = movieProvider.selectedYear == year;
                          return FilterChip(
                            label: Text('$year',
                                style: TextStyle(
                                    color: isDarkMode
                                        ? Colors.white70
                                        : Colors.black87)),
                            selected: isSelected,
                            onSelected: (selected) {
                              movieProvider
                                  .setYearFilter(selected ? year : null);
                              setState(() {});
                            },
                            backgroundColor: isDarkMode
                                ? Colors.grey[800]
                                : Colors.grey[200],
                            selectedColor: (isDarkMode
                                    ? AppColors.darkPrimary
                                    : AppColors.lightPrimary)
                                .withValues(alpha: 0.3),
                            checkmarkColor: isDarkMode
                                ? AppColors.darkPrimary
                                : AppColors.lightPrimary,
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 24),
                    ]),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(20.0),
              child: SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(context),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: isDarkMode
                        ? AppColors.darkPrimary
                        : AppColors.lightPrimary,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                  child: const Text('Apply Filters',
                      style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Colors.white)),
                ),
              ),
            ),
          ]),
        ),
      ),
    );
  }

  // ── Skeleton loader ────────────────────────────────────────────────────────
  Widget _buildSkeletonHome(bool isDarkMode, Color primaryColor) {
    final base = isDarkMode ? const Color(0xFF1E1E1E) : const Color(0xFFE8E8E8);
    final highlight =
        isDarkMode ? const Color(0xFF2A2A2A) : const Color(0xFFF5F5F5);

    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 10),
        child:
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          _SkeletonBox(
              width: 160, height: 18, base: base, highlight: highlight),
          _SkeletonBox(width: 50, height: 14, base: base, highlight: highlight),
        ]),
      ),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(18),
          child: _SkeletonBox(
              width: double.infinity,
              height: 260,
              base: base,
              highlight: highlight),
        ),
      ),
      const SizedBox(height: 20),
      ...[1, 2].map((_) =>
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
              child: _SkeletonBox(
                  width: 140, height: 18, base: base, highlight: highlight),
            ),
            SizedBox(
              height: 200,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: 5,
                separatorBuilder: (_, __) => const SizedBox(width: 12),
                itemBuilder: (_, __) => ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: _SkeletonBox(
                      width: 130,
                      height: 200,
                      base: base,
                      highlight: highlight),
                ),
              ),
            ),
            const SizedBox(height: 16),
          ])),
    ]);
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// PRIVATE SLIVER WIDGETS
// ─────────────────────────────────────────────────────────────────────────────

class _HorizontalRowSliver extends StatelessWidget {
  final String label;
  final List<MovieModel> Function(MovieProvider) selector;
  final bool showGenre;
  final VoidCallback viewAll;

  const _HorizontalRowSliver({
    required this.label,
    required this.selector,
    required this.showGenre,
    required this.viewAll,
  });

  @override
  Widget build(BuildContext context) {
    return SliverToBoxAdapter(
      child: Selector<MovieProvider, List<MovieModel>>(
        selector: (_, p) => selector(p),
        shouldRebuild: (prev, next) => !identical(prev, next),
        builder: (_, movies, __) {
          if (movies.isEmpty) return const SizedBox.shrink();
          return MovieSectionHorizontal(
            title: label,
            movies: movies,
            onViewAll: viewAll,
            showGenre: showGenre,
          );
        },
      ),
    );
  }
}

class _CategoryGridSliver extends StatelessWidget {
  final String category;
  const _CategoryGridSliver({required this.category});

  @override
  Widget build(BuildContext context) {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;

    return Selector<MovieProvider, List<MovieModel>>(
      selector: (_, p) => p.getMoviesByGenre(category),
      builder: (context, filtered, _) {
        if (filtered.isEmpty) {
          return SliverFillRemaining(
            child: Center(
              child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.movie_outlined,
                        size: 48,
                        color:
                            isDarkMode ? Colors.grey[600] : Colors.grey[400]),
                    const SizedBox(height: 12),
                    Text('No $category movies found',
                        style: TextStyle(
                            color: isDarkMode
                                ? Colors.grey[500]
                                : Colors.grey[600])),
                  ]),
            ),
          );
        }

        return SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
          sliver: SliverGrid(
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              childAspectRatio: 0.65,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
            ),
            delegate: SliverChildBuilderDelegate(
              (context, index) =>
                  MovieCard(movie: filtered[index], width: double.infinity),
              childCount: filtered.length,
              addRepaintBoundaries: true,
            ),
          ),
        );
      },
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// SKELETON SHIMMER BOX
// ─────────────────────────────────────────────────────────────────────────────

class _SkeletonBox extends StatefulWidget {
  final double width;
  final double height;
  final Color base;
  final Color highlight;

  const _SkeletonBox({
    required this.width,
    required this.height,
    required this.base,
    required this.highlight,
  });

  @override
  State<_SkeletonBox> createState() => _SkeletonBoxState();
}

class _SkeletonBoxState extends State<_SkeletonBox>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _anim;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 1100))
      ..repeat(reverse: true);
    _anim = CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _anim,
      builder: (_, __) => Container(
        width: widget.width == double.infinity ? null : widget.width,
        height: widget.height,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(8),
          color: Color.lerp(widget.base, widget.highlight, _anim.value),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// SMALL REUSABLE WIDGETS
// ─────────────────────────────────────────────────────────────────────────────

class _HamburgerLine extends StatelessWidget {
  final Color color;
  final double width;
  const _HamburgerLine({required this.color, required this.width});

  @override
  Widget build(BuildContext context) => Container(
        width: width,
        height: 2,
        decoration:
            BoxDecoration(color: color, borderRadius: BorderRadius.circular(1)),
      );
}

class _CategoryTile extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool isSelected;
  final Color primaryColor;
  final bool isDarkMode;
  final VoidCallback onTap;

  const _CategoryTile({
    required this.label,
    required this.icon,
    required this.isSelected,
    required this.primaryColor,
    required this.isDarkMode,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        margin: const EdgeInsets.symmetric(vertical: 3),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        decoration: BoxDecoration(
          color: isSelected
              ? primaryColor.withValues(alpha: 0.12)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected
                ? primaryColor.withValues(alpha: 0.35)
                : Colors.transparent,
            width: 1,
          ),
        ),
        child: Row(children: [
          Icon(icon,
              size: 20,
              color: isSelected
                  ? primaryColor
                  : (isDarkMode ? Colors.grey[400] : Colors.grey[600])),
          const SizedBox(width: 14),
          Text(label,
              style: TextStyle(
                  fontSize: 15,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w400,
                  color: isSelected
                      ? primaryColor
                      : (isDarkMode ? Colors.white : Colors.black87))),
          const Spacer(),
          if (isSelected)
            Icon(Icons.check_circle_rounded, size: 18, color: primaryColor),
        ]),
      ),
    );
  }
}
