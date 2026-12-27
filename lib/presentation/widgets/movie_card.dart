import 'package:flutter/material.dart';
import 'package:movie_hub/data/models/movie_model.dart';
import 'package:movie_hub/presentation/screens/movie_detail_screen.dart';
import 'package:movie_hub/presentation/widgets/optimized_network_image.dart';

class MovieCard extends StatelessWidget {
  final MovieModel movie;
  final double? width;
  final double? height;
  final bool showGenre;

  const MovieCard({
    super.key,
    required this.movie,
    this.width,
    this.height,
    this.showGenre = true,
  });

  @override
  Widget build(BuildContext context) {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;

    // SAFE display dimensions with fallbacks
    final displayWidth = (width != null && width!.isFinite && width! > 0)
        ? width!
        : 130.0;
    final displayHeight = (height != null && height!.isFinite && height! > 0)
        ? height!
        : (displayWidth * 1.5);

    // SAFE cache dimensions - ensure they're valid integers
    int? cacheWidth;
    int? cacheHeight;

    if (displayWidth.isFinite && displayHeight.isFinite) {
      cacheWidth = (displayWidth * 2).round().clamp(100, 2048);
      cacheHeight = (displayHeight * 2).round().clamp(150, 3072);
    }

    return RepaintBoundary(
      child: GestureDetector(
        onTap: () => _navigateToDetail(context),
        child: Container(
          width: displayWidth,
          height: displayHeight,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(isDarkMode ? 0.3 : 0.1),
                blurRadius: 8,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Stack(
              fit: StackFit.expand,
              children: [
                // Optimized image with validated cache dimensions
                OptimizedNetworkImage(
                  imageUrl: movie.thumbnail,
                  width: displayWidth,
                  height: displayHeight,
                  memCacheWidth: cacheWidth,
                  memCacheHeight: cacheHeight,
                  useShimmer: true,
                  fit: BoxFit.cover,
                ),
                // ✅ Darker gradient overlay for better text contrast
                Positioned.fill(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.transparent,
                          Colors.black.withOpacity(0.5),
                          Colors.black.withOpacity(0.9), // Increased from 0.8 to 0.9
                        ],
                        stops: const [0.4, 0.7, 1.0], // Earlier start for darker bottom
                      ),
                    ),
                  ),
                ),
                // Content overlay
                Positioned(
                  left: 8,
                  right: 8,
                  bottom: 8,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        movie.title,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          height: 1.3,
                          shadows: [
                            Shadow(
                              color: Colors.black54,
                              blurRadius: 4,
                              offset: Offset(0, 1),
                            ),
                          ],
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 3),
                      Row(
                        children: [
                          if (showGenre) ...[
                            Flexible(
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                                decoration: BoxDecoration(
                                  color: Colors.white.withOpacity(0.18),
                                  borderRadius: BorderRadius.circular(4),
                                  border: Border.all(
                                    color: Colors.white.withOpacity(0.3),
                                    width: 0.5,
                                  ),
                                ),
                                child: Text(
                                  movie.genre,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 9,
                                    fontWeight: FontWeight.w500,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ),
                            const SizedBox(width: 4),
                          ],
                          Text(
                            '${movie.year}',
                            style: TextStyle(
                              color: Colors.white.withOpacity(0.85),
                              fontSize: 9,
                              fontWeight: FontWeight.w400,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _navigateToDetail(BuildContext context) {
    Navigator.push(
      context,
      PageRouteBuilder(
        pageBuilder: (context, animation, secondaryAnimation) =>
            MovieDetailScreen(movie: movie),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          const begin = 0.0;
          const end = 1.0;
          const curve = Curves.easeInOut;
          var tween = Tween(begin: begin, end: end).chain(CurveTween(curve: curve));
          return FadeTransition(
            opacity: animation.drive(tween),
            child: child,
          );
        },
        transitionDuration: const Duration(milliseconds: 300),
      ),
    );
  }
}
