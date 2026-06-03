import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:movie_hub/presentation/providers/movie_provider.dart';
import 'package:movie_hub/presentation/providers/favorite_provider.dart';
import 'package:movie_hub/presentation/widgets/movie_card.dart';
import 'package:movie_hub/presentation/widgets/search_bar_widget.dart';
import 'package:movie_hub/core/constants/app_colors.dart';

import '../../data/models/movie_model.dart';

class FavoritesScreen extends StatefulWidget {
  const FavoritesScreen({super.key});

  @override
  State<FavoritesScreen> createState() => _FavoritesScreenState();
}

class _FavoritesScreenState extends State<FavoritesScreen> {
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();
  List<MovieModel> _filteredMovies = [];

  @override
  void initState() {
    super.initState();
    _searchController.addListener(_filterMovies);
  }

  @override
  void dispose() {
    _searchController.dispose();
    _searchFocusNode.dispose();
    super.dispose();
  }

  void _filterMovies() {
    final provider = context.read<FavoriteProvider>();
    final movieProvider = context.read<MovieProvider>();
    final query = _searchController.text.toLowerCase().trim();

    final favoriteMovies = movieProvider.allMovies
        .where((movie) => provider.isFavorite(movie.id))
        .toList();

    if (query.isEmpty) {
      _filteredMovies = favoriteMovies;
    } else {
      _filteredMovies = favoriteMovies
          .where((movie) => movie.title.toLowerCase().contains(query))
          .toList();
    }
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text('Favorites'),
        elevation: 0,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(60),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: SearchBarWidget(
              controller: _searchController,
              focusNode: _searchFocusNode,
              onChanged: (query) {
                _filterMovies();
              },
              onSearch: (query) {
                _filterMovies();
              },
            ),
          ),
        ),
      ),
      body: Consumer2<FavoriteProvider, MovieProvider>(
        builder: (context, favoriteProvider, movieProvider, child) {
          final favoriteIds = favoriteProvider.favorites;
          final favoriteMovies = movieProvider.allMovies
              .where((movie) => favoriteIds.contains(movie.id))
              .toList();

          if (favoriteMovies.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.favorite_border,
                    size: 80,
                    color: Colors.red[300],
                  ),
                  const SizedBox(height: 20),
                  Text(
                    'Your favorites list is empty',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: isDarkMode ? Colors.grey[400] : Colors.grey[600],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Movies you add to favorites will appear here',
                    style: TextStyle(
                      fontSize: 14,
                      color: isDarkMode ? Colors.grey[500] : Colors.grey[600],
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 24),
                  ElevatedButton.icon(
                    onPressed: () {
                      Navigator.of(context).popUntil((route) => route.isFirst);
                    },
                    icon: const Icon(Icons.home_outlined),
                    label: const Text('Browse Movies'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: isDarkMode ? AppColors.darkPrimary : AppColors.lightPrimary,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 12,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ],
              ),
            );
          }

          final displayMovies = _searchController.text.isEmpty
              ? favoriteMovies
              : _filteredMovies;

          if (displayMovies.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.search_off,
                    size: 64,
                    color: isDarkMode ? Colors.grey[600] : Colors.grey[400],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'No movies found',
                    style: TextStyle(
                      fontSize: 18,
                      color: isDarkMode ? Colors.grey[400] : Colors.grey[600],
                    ),
                  ),
                ],
              ),
            );
          }

          return GridView.builder(
            padding: const EdgeInsets.all(16),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              childAspectRatio: 0.7,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
            ),
            itemCount: displayMovies.length,
            addAutomaticKeepAlives: true,
            addRepaintBoundaries: true,
            cacheExtent: 1000,
            itemBuilder: (context, index) {
              // NO Hero wrapper here - Hero only in detail screen
              return MovieCard(
                movie: displayMovies[index],
                width: double.infinity,
                showGenre: true,
              );
            },
          );
        },
      ),
    );
  }
}