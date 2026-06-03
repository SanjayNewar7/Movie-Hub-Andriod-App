import 'package:flutter/material.dart';
import 'package:movie_hub/data/models/movie_model.dart';
import 'package:movie_hub/presentation/widgets/movie_card.dart';
import 'package:movie_hub/presentation/screens/similar_movies_screen.dart';
import 'package:movie_hub/core/constants/app_colors.dart';

class SimilarMoviesSection extends StatelessWidget {
  final List<MovieModel> movies;
  final bool isLoading;
  final String currentMovieId;

  const SimilarMoviesSection({
    super.key,
    required this.movies,
    required this.isLoading,
    required this.currentMovieId,
  });

  @override
  Widget build(BuildContext context) {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;

    // Cap at 12 movies (2 rows × 6)
    final displayMovies = movies.take(12).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Similar Movies',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Theme.of(context).textTheme.titleLarge?.color,
                ),
              ),
              if (movies.isNotEmpty)
                TextButton(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => SimilarMoviesScreen(
                          movieId: currentMovieId,
                          allSimilarMovies: movies,
                        ),
                      ),
                    );
                  },
                  child: Row(
                    children: [
                      Text(
                        'See More',
                        style: TextStyle(
                          color: isDarkMode
                              ? AppColors.darkPrimary
                              : AppColors.lightPrimary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Icon(
                        Icons.arrow_forward,
                        size: 16,
                        color: isDarkMode
                            ? AppColors.darkPrimary
                            : AppColors.lightPrimary,
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        if (isLoading)
          const SizedBox(
            height: 200,
            child: Center(child: CircularProgressIndicator()),
          )
        else if (movies.isEmpty)
          SizedBox(
            height: 150,
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.movie_outlined,
                    size: 48,
                    color: isDarkMode ? Colors.grey[600] : Colors.grey[400],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'No similar movies found',
                    style: TextStyle(
                      color: isDarkMode ? Colors.grey[500] : Colors.grey[600],
                    ),
                  ),
                ],
              ),
            ),
          )
        else
        // Two horizontal rows, each scrolling independently
          Column(
            children: [
              _buildRow(context, displayMovies.take(6).toList()),
              const SizedBox(height: 12),
              if (displayMovies.length > 6)
                _buildRow(context, displayMovies.skip(6).toList()),
            ],
          ),
        const SizedBox(height: 20),
      ],
    );
  }

  Widget _buildRow(BuildContext context, List<MovieModel> rowMovies) {
    return SizedBox(
      height: 220,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: rowMovies.length,
        itemBuilder: (context, index) {
          return Padding(
            padding: const EdgeInsets.only(right: 12),
            child: MovieCard(movie: rowMovies[index]),
          );
        },
      ),
    );
  }
}