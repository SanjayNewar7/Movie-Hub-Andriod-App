import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:movie_hub/core/constants/app_colors.dart';
import 'package:movie_hub/core/utils/poster_url.dart';
import 'package:movie_hub/data/models/movie_model.dart';
import 'package:movie_hub/presentation/screens/movie_detail_screen.dart';

class SimilarMoviesScreen extends StatelessWidget {
  final String movieId;
  final List<MovieModel> allSimilarMovies; // full ranked list

  const SimilarMoviesScreen({
    super.key,
    required this.movieId,
    required this.allSimilarMovies,
  });

  @override
  Widget build(BuildContext context) {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text('Similar Movies (${allSimilarMovies.length})'),
        elevation: 0,
      ),
      body: allSimilarMovies.isEmpty
          ? Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.movie_outlined, size: 64,
                color: isDarkMode ? Colors.grey[600] : Colors.grey[400]),
            const SizedBox(height: 16),
            Text('No similar movies found',
                style: TextStyle(
                    fontSize: 16,
                    color: isDarkMode ? Colors.grey[500] : Colors.grey[600])),
          ],
        ),
      )
          : GridView.builder(
        padding: const EdgeInsets.all(16),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          childAspectRatio: 0.7,
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
        ),
        itemCount: allSimilarMovies.length,
        itemBuilder: (context, index) {
          final movie = allSimilarMovies[index];
          return GestureDetector(
            onTap: () => Navigator.push(
              context,
              PageRouteBuilder(
                pageBuilder: (context, animation, _) =>
                    MovieDetailScreen(movie: movie),
                transitionsBuilder: (context, animation, _, child) =>
                    FadeTransition(
                      opacity: animation.drive(
                        Tween(begin: 0.0, end: 1.0)
                            .chain(CurveTween(curve: Curves.easeInOut)),
                      ),
                      child: child,
                    ),
              ),
            ),
            child: RepaintBoundary(
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black
                          .withOpacity(isDarkMode ? 0.3 : 0.1),
                      blurRadius: 8,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Stack(
                    children: [
                      CachedNetworkImage(
                        imageUrl: posterUrl(movie.thumbnail, width: 400),
                        fit: BoxFit.cover,
                        width: double.infinity,
                        height: double.infinity,
                        placeholder: (context, url) => Container(
                          color: isDarkMode
                              ? Colors.grey[800]
                              : Colors.grey[300],
                          child: const Center(
                              child: CircularProgressIndicator()),
                        ),
                        errorWidget: (context, url, error) => Container(
                          color: isDarkMode
                              ? Colors.grey[800]
                              : Colors.grey[300],
                          child: const Icon(Icons.error),
                        ),
                      ),
                      Positioned(
                        bottom: 0,
                        left: 0,
                        right: 0,
                        child: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                Colors.transparent,
                                Colors.black.withOpacity(0.75),
                              ],
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                movie.title,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 14,
                                  fontWeight: FontWeight.bold,
                                ),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '${movie.year} • ${movie.genre}',
                                style: const TextStyle(
                                  color: Colors.white70,
                                  fontSize: 10,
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
        },
      ),
    );
  }
}
