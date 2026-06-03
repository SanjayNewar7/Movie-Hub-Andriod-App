import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:movie_hub/data/models/movie_model.dart';
import 'package:movie_hub/presentation/providers/favorite_provider.dart';
import 'package:movie_hub/core/constants/app_colors.dart';

class ActionButtons extends StatelessWidget {
  final MovieModel movie;

  const ActionButtons({
    super.key,
    required this.movie,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Row(
        children: [
          Expanded(
            child: Consumer<FavoriteProvider>(
              builder: (context, provider, child) {
                final isInWatchlist = provider.isInWatchlist(movie.id);
                return ElevatedButton.icon(
                  onPressed: () {
                    provider.toggleWatchlist(movie.id);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          isInWatchlist
                              ? 'Removed from watchlist'
                              : 'Added to watchlist',
                        ),
                        duration: const Duration(seconds: 2),
                      ),
                    );
                  },
                  icon: Icon(
                    isInWatchlist ? Icons.bookmark : Icons.bookmark_border,
                  ),
                  label: Text(
                    isInWatchlist ? 'Saved' : 'Watch Later',
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: isInWatchlist
                        ? AppColors.lightPrimary
                        : Colors.grey[200],
                    foregroundColor: isInWatchlist
                        ? Colors.white
                        : Colors.black87,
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
                final isFavorite = provider.isFavorite(movie.id);
                return OutlinedButton.icon(
                  onPressed: () {
                    provider.toggleFavorite(movie.id);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          isFavorite
                              ? 'Removed from favorites'
                              : 'Added to favorites',
                        ),
                        duration: const Duration(seconds: 2),
                      ),
                    );
                  },
                  icon: Icon(
                    isFavorite ? Icons.favorite : Icons.favorite_border,
                    color: isFavorite ? Colors.red : null,
                  ),
                  label: Text(
                    isFavorite ? 'Favorited' : 'Favorite',
                  ),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    side: BorderSide(
                      color: isFavorite ? Colors.red : Colors.grey[400]!,
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}