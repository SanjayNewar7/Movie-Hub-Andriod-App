import 'dart:async';
import 'package:flutter/material.dart';
import 'package:movie_hub/data/models/movie_model.dart';
import 'package:movie_hub/presentation/screens/movie_detail_screen.dart';
import 'package:movie_hub/presentation/widgets/optimized_network_image.dart';
import 'package:movie_hub/core/constants/app_colors.dart';

class HeroSlideshow extends StatefulWidget {
  final List<MovieModel> movies;
  final String title;
  final VoidCallback? onViewAll;

  const HeroSlideshow({
    super.key,
    required this.movies,
    required this.title,
    this.onViewAll,
  });

  @override
  State<HeroSlideshow> createState() => _HeroSlideshowState();
}

class _HeroSlideshowState extends State<HeroSlideshow> {
  late final PageController _pageController;
  int _currentIndex = 0;
  Timer? _autoPlayTimer;

  List<MovieModel> get _movies =>
      widget.movies.length > 8 ? widget.movies.sublist(0, 8) : widget.movies;

  @override
  void initState() {
    super.initState();
    _pageController = PageController(viewportFraction: 1.0);
    _startAutoPlay();
    _preloadImages();
  }

  void _startAutoPlay() {
    _autoPlayTimer = Timer.periodic(const Duration(seconds: 4), (_) {
      if (!mounted || _movies.isEmpty) return;
      final next = (_currentIndex + 1) % _movies.length;
      _pageController.animateToPage(
        next,
        duration: const Duration(milliseconds: 600),
        curve: Curves.easeInOut,
      );
    });
  }

  void _preloadImages() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      for (int i = 0; i < _movies.length && i < 3; i++) {
        if (_movies.isNotEmpty) {
          precacheImage(NetworkImage(_movies[i].thumbnail), context);
        }
      }
    });
  }

  void _preloadAdjacentImages(int currentIndex) {
    final indicesToPreload = [
      currentIndex - 1,
      currentIndex + 1,
      currentIndex + 2,
    ].where((i) => i >= 0 && i < _movies.length);

    for (final index in indicesToPreload) {
      precacheImage(NetworkImage(_movies[index].thumbnail), context);
    }
  }

  @override
  void dispose() {
    _autoPlayTimer?.cancel();
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_movies.isEmpty) return const SizedBox.shrink();

    final isDarkMode = Theme.of(context).brightness == Brightness.dark;
    final primaryColor = isDarkMode ? AppColors.darkPrimary : AppColors.lightPrimary;

    // Calculate optimal cache size for hero images (larger display = larger cache)
    final screenWidth = MediaQuery.of(context).size.width;
    final cacheWidth = (screenWidth * 0.9).round(); // 90% of screen width
    final cacheHeight = (cacheWidth * 1.5).round(); // 2:3 aspect ratio

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 10),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                widget.title,
                style: TextStyle(
                  fontFamily: 'DarkGrotesque',
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Theme.of(context).textTheme.titleLarge?.color,
                ),
              ),
              if (widget.onViewAll != null)
                GestureDetector(
                  onTap: widget.onViewAll,
                  child: Text(
                    'See All',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: primaryColor,
                    ),
                  ),
                ),
            ],
          ),
        ),
        SizedBox(
          height: 260,
          child: PageView.builder(
            controller: _pageController,
            itemCount: _movies.length,
            onPageChanged: (i) {
              setState(() => _currentIndex = i);
              _preloadAdjacentImages(i);
            },
            itemBuilder: (context, index) {
              final movie = _movies[index];
              return GestureDetector(
                onTap: () => Navigator.push(
                  context,
                  PageRouteBuilder(
                    pageBuilder: (context, animation, secondaryAnimation) =>
                        MovieDetailScreen(movie: movie),
                    transitionsBuilder:
                        (context, animation, secondaryAnimation, child) {
                      const begin = 0.0;
                      const end = 1.0;
                      const curve = Curves.easeInOut;
                      var tween = Tween(begin: begin, end: end)
                          .chain(CurveTween(curve: curve));
                      return FadeTransition(
                        opacity: animation.drive(tween),
                        child: child,
                      );
                    },
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(18),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        // Optimized image with larger cache for hero
                        OptimizedNetworkImage(
                          imageUrl: movie.thumbnail,
                          memCacheWidth: cacheWidth,
                          memCacheHeight: cacheHeight,
                          useShimmer: true,
                          fit: BoxFit.cover,
                          alignment: Alignment.topCenter,
                        ),
                        // Gradient overlay
                        Positioned(
                          left: 0,
                          right: 0,
                          bottom: 0,
                          height: 200,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [
                                  Colors.transparent,
                                  Colors.black.withOpacity(0.5),
                                  Colors.black.withOpacity(0.88),
                                ],
                                stops: const [0.0, 0.4, 1.0],
                              ),
                            ),
                          ),
                        ),
                        // Content
                        Positioned(
                          left: 16,
                          right: 16,
                          bottom: 14,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(
                                  color: primaryColor.withOpacity(0.85),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  movie.genre.toUpperCase(),
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 9,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 0.8,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                movie.title,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 20,
                                  fontWeight: FontWeight.w800,
                                  height: 1.2,
                                  shadows: [
                                    Shadow(
                                      color: Colors.black54,
                                      blurRadius: 6,
                                      offset: Offset(0, 2),
                                    ),
                                  ],
                                ),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '${movie.year}  ·  ${movie.distributor}',
                                style: TextStyle(
                                  color: Colors.white.withOpacity(0.7),
                                  fontSize: 11,
                                  fontWeight: FontWeight.w400,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 10),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(_movies.length, (i) {
            final isActive = i == _currentIndex;
            return AnimatedContainer(
              duration: const Duration(milliseconds: 280),
              curve: Curves.easeInOut,
              margin: const EdgeInsets.symmetric(horizontal: 3),
              width: isActive ? 20 : 6,
              height: 6,
              decoration: BoxDecoration(
                color: isActive
                    ? primaryColor
                    : (isDarkMode ? Colors.grey[600] : Colors.grey[400]),
                borderRadius: BorderRadius.circular(3),
              ),
            );
          }),
        ),
        const SizedBox(height: 16),
      ],
    );
  }
}