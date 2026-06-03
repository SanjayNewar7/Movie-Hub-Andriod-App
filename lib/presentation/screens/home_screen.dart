import 'package:flutter/material.dart';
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

import '../../data/models/movie_model.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final FocusNode _searchFocusNode = FocusNode();
  final TextEditingController _searchController = TextEditingController();
  final Debouncer _debouncer = Debouncer(milliseconds: 300);

  // Currently selected category — null means "All / full home view"
  String? _selectedCategory;

  // Flag to prevent multiple preload calls
  bool _imagesPreloaded = false;

  @override
  void dispose() {
    _searchFocusNode.dispose();
    _searchController.dispose();
    _debouncer.cancel();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    _searchFocusNode.addListener(() {
      if (_searchFocusNode.hasFocus) {
        // Clear search when focusing
      }
    });
    // Add image preloading - only once
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _preloadInitialImages();
    });
  }

  void _preloadInitialImages() {
    // Don't preload if already done
    if (_imagesPreloaded) return;

    final provider = context.read<MovieProvider>();
    if (provider.recommendedMovies.isNotEmpty) {
      // Preload first 6 visible movie images
      final visibleMovies = provider.recommendedMovies.take(6).toList();
      for (final movie in visibleMovies) {
        precacheImage(NetworkImage(movie.thumbnail), context);
      }
    }

    // Preload trending movies first row
    if (provider.trendingMovies.isNotEmpty) {
      final trendingMovies = provider.trendingMovies.take(4).toList();
      for (final movie in trendingMovies) {
        precacheImage(NetworkImage(movie.thumbnail), context);
      }
    }

    _imagesPreloaded = true;
  }

  void _preloadSectionImages(List<MovieModel> movies, int count) {
    final toPreload = movies.take(count).toList();
    for (final movie in toPreload) {
      precacheImage(NetworkImage(movie.thumbnail), context);
    }
  }

  void _handleSearch(String query) {
    _debouncer.run(() {
      context.read<MovieProvider>().searchMovies(query.trim());
    });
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

  // ── Category drawer ─────────────────────────────────────────────────────────
  void _showCategoryDrawer(BuildContext context, List<String> genres) {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;
    final primaryColor =
    isDarkMode ? AppColors.darkPrimary : AppColors.lightPrimary;

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) {
        return Container(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(context).size.height * 0.65,
          ),
          decoration: BoxDecoration(
            color: isDarkMode ? const Color(0xFF1C1C1E) : Colors.white,
            borderRadius:
            const BorderRadius.vertical(top: Radius.circular(22)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Handle bar
              Container(
                margin: const EdgeInsets.only(top: 12),
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: isDarkMode ? Colors.grey[700] : Colors.grey[400],
                  borderRadius: BorderRadius.circular(2),
                ),
              ),

              // Header
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
                child: Row(
                  children: [
                    Icon(Icons.category_outlined,
                        size: 20, color: primaryColor),
                    const SizedBox(width: 8),
                    Text(
                      'Browse by Category',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: isDarkMode ? Colors.white : Colors.black87,
                      ),
                    ),
                  ],
                ),
              ),

              const Divider(height: 1, indent: 20, endIndent: 20),
              const SizedBox(height: 8),

              // "All" option + genre list
              Flexible(
                child: ListView(
                  padding:
                  const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  shrinkWrap: true,
                  children: [
                    // "All" tile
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
        );
      },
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

  @override
  Widget build(BuildContext context) {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;
    final primaryColor =
    isDarkMode ? AppColors.darkPrimary : AppColors.lightPrimary;

    return Scaffold(
      body: RefreshIndicator(
        onRefresh: () async {
          await context.read<MovieProvider>().refreshAllData();
        },
        child: CustomScrollView(
          slivers: [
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

            // ── Welcome header + category hamburger (MOVED TO LEFT) ───────────────────────
            SliverToBoxAdapter(
              child: Consumer2<UserPreferencesProvider, MovieProvider>(
                builder: (context, prefs, movies, _) {
                  return Padding(
                    padding: const EdgeInsets.fromLTRB(16, 16, 20, 4),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        // Left: category hamburger button (MOVED HERE)
                        GestureDetector(
                          onTap: () =>
                              _showCategoryDrawer(context, movies.genres),
                          child: Container(
                            padding: const EdgeInsets.all(10),
                            margin: const EdgeInsets.only(right: 12),
                            decoration: BoxDecoration(
                              color: _selectedCategory != null
                                  ? primaryColor.withOpacity(0.12)
                                  : (isDarkMode
                                  ? Colors.grey[800]
                                  : Colors.grey[100]),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: _selectedCategory != null
                                    ? primaryColor.withOpacity(0.4)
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
                              ],
                            ),
                          ),
                        ),

                        // Right: welcome text (takes all remaining space)
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Welcome Back!',
                                style: TextStyle(
                                  fontFamily: 'DarkGrotesque',
                                  fontSize: 24,
                                  fontWeight: FontWeight.bold,
                                  color: Theme.of(context).colorScheme.primary,
                                  height: 1.1,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                prefs.welcomeMessage,
                                style: TextStyle(
                                  fontFamily: 'DarkGrotesque',
                                  fontSize: 15,
                                  color: Colors.grey[600],
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),

            // ── Search bar ────────────────────────────────────────────────
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                child: SearchBarWidget(
                  controller: _searchController,
                  focusNode: _searchFocusNode,
                  onChanged: _handleSearch,
                  onSearch: (query) {
                    if (query.trim().isNotEmpty) {
                      _navigateToSearchResults(query);
                    }
                  },
                  onFilterTap: () {
                    _showFilterBottomSheet(context);
                  },
                ),
              ),
            ),

            // ── Active category chip (if one is selected) ─────────────────
            if (_selectedCategory != null)
              SliverToBoxAdapter(
                child: Padding(
                  padding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: primaryColor.withOpacity(0.12),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                              color: primaryColor.withOpacity(0.4), width: 1),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(_genreIcon(_selectedCategory!),
                                size: 14, color: primaryColor),
                            const SizedBox(width: 6),
                            Text(
                              _selectedCategory!,
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: primaryColor,
                              ),
                            ),
                            const SizedBox(width: 6),
                            GestureDetector(
                              onTap: () =>
                                  setState(() => _selectedCategory = null),
                              child: Icon(Icons.close,
                                  size: 14, color: primaryColor),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),

            // ── Main content ──────────────────────────────────────────────
            SliverToBoxAdapter(
              child: Consumer<MovieProvider>(
                builder: (context, provider, child) {
                  final bool showLoading =
                      provider.isLoading && !provider.isDataLoaded;

                  // ✅ FIX: skeleton instead of blank spinner
                  if (showLoading) {
                    return _buildSkeletonHome(isDarkMode, primaryColor);
                  }

                  // Preload images only once when data is available
                  if (!provider.isLoading &&
                      provider.recommendedMovies.isNotEmpty &&
                      !_imagesPreloaded) {
                    WidgetsBinding.instance.addPostFrameCallback((_) {
                      _preloadInitialImages();
                    });
                  }

                  // ── Category-filtered view ──────────────────────────────
                  if (_selectedCategory != null) {
                    final filtered =
                    provider.getMoviesByGenre(_selectedCategory!);
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 8),
                        if (filtered.isEmpty)
                          SizedBox(
                            height: 200,
                            child: Center(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(Icons.movie_outlined,
                                      size: 48,
                                      color: isDarkMode
                                          ? Colors.grey[600]
                                          : Colors.grey[400]),
                                  const SizedBox(height: 12),
                                  Text(
                                    'No $_selectedCategory movies found',
                                    style: TextStyle(
                                      color: isDarkMode
                                          ? Colors.grey[500]
                                          : Colors.grey[600],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          )
                        else
                          GridView.builder(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            padding: const EdgeInsets.all(16),
                            gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 3,
                              childAspectRatio: 0.65,
                              crossAxisSpacing: 12,
                              mainAxisSpacing: 12,
                            ),
                            itemCount: filtered.length,
                            addAutomaticKeepAlives: true,
                            addRepaintBoundaries: true,
                            itemBuilder: (context, index) => MovieCard(
                              movie: filtered[index],
                              width: double.infinity,
                            ),
                          ),
                        const SizedBox(height: 20),
                      ],
                    );
                  }

                  // ── Normal full home view ───────────────────────────────
                  // ── Normal full home view ───────────────────────────────
// SORTED ORDER AS REQUESTED
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // 1. Recommended for You (Hero Slideshow)
                      HeroSlideshow(
                        title: 'Recommended for You',
                        movies: provider.recommendedMovies,
                        onViewAll: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => MovieListScreen(
                              title: 'Recommended for You',
                              movies: provider.allMovies,
                            ),
                          ),
                        ),
                      ),

                      // 2. Trending Now
                      _buildGenreSection(
                        title: 'Trending Now',
                        movies: provider.trendingMovies,
                        showGenre: true,
                        onViewAll: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => MovieListScreen(
                              title: 'Trending Now',
                              movies: provider.allMovies,
                            ),
                          ),
                        ),
                      ),

                      // 3. Latest Releases
                      _buildGenreSection(
                        title: 'Latest Releases',
                        movies: provider.latestMovies,
                        showGenre: true,
                        onViewAll: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => MovieListScreen(
                              title: 'Latest Releases',
                              movies: provider.allMovies,
                            ),
                          ),
                        ),
                      ),

                      // 4. Drama Movies
                      _buildGenreSection(
                        title: 'Drama Movies',
                        movies: provider.getMoviesByGenreRandom('Drama'),
                        showGenre: false,
                        onViewAll: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => MovieListScreen(
                              title: 'Drama Movies',
                              movies: provider.getMoviesByGenre('Drama'),
                            ),
                          ),
                        ),
                      ),

                      // 5. Romance Movies
                      _buildGenreSection(
                        title: 'Romance Movies',
                        movies: provider.getMoviesByGenreRandom('Romance'),
                        showGenre: false,
                        onViewAll: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => MovieListScreen(
                              title: 'Romance Movies',
                              movies: provider.getMoviesByGenre('Romance'),
                            ),
                          ),
                        ),
                      ),

                      // 6. Action Movies
                      _buildGenreSection(
                        title: 'Action Movies',
                        movies: provider.getMoviesByGenreRandom('Action'),
                        showGenre: false,
                        onViewAll: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => MovieListScreen(
                              title: 'Action Movies',
                              movies: provider.getMoviesByGenre('Action'),
                            ),
                          ),
                        ),
                      ),

                      // 7. Thriller Movies
                      _buildGenreSection(
                        title: 'Thriller Movies',
                        movies: provider.getMoviesByGenreRandom('Thriller'),
                        showGenre: false,
                        onViewAll: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => MovieListScreen(
                              title: 'Thriller Movies',
                              movies: provider.getMoviesByGenre('Thriller'),
                            ),
                          ),
                        ),
                      ),

                      // 8. Comedy Movies
                      _buildGenreSection(
                        title: 'Comedy Movies',
                        movies: provider.getMoviesByGenreRandom('Comedy'),
                        showGenre: false,
                        onViewAll: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => MovieListScreen(
                              title: 'Comedy Movies',
                              movies: provider.getMoviesByGenre('Comedy'),
                            ),
                          ),
                        ),
                      ),

                      // 9. Animation Movies
                      _buildGenreSection(
                        title: 'Animation Movies',
                        movies: provider.getMoviesByGenreRandom('Animation'),
                        showGenre: false,
                        onViewAll: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => MovieListScreen(
                              title: 'Animation Movies',
                              movies: provider.getMoviesByGenre('Animation'),
                            ),
                          ),
                        ),
                      ),

                      // 10. Anime Movies
                      _buildGenreSection(
                        title: 'Anime Movies',
                        movies: provider.getMoviesByGenreRandom('Anime'),
                        showGenre: false,
                        onViewAll: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => MovieListScreen(
                              title: 'Anime Movies',
                              movies: provider.getMoviesByGenre('Anime'),
                            ),
                          ),
                        ),
                      ),

                      // 11. Crime Movies
                      _buildGenreSection(
                        title: 'Crime Movies',
                        movies: provider.getMoviesByGenreRandom('Crime'),
                        showGenre: false,
                        onViewAll: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => MovieListScreen(
                              title: 'Crime Movies',
                              movies: provider.getMoviesByGenre('Crime'),
                            ),
                          ),
                        ),
                      ),

                      // 12. Fantasy Movies
                      _buildGenreSection(
                        title: 'Fantasy Movies',
                        movies: provider.getMoviesByGenreRandom('Fantasy'),
                        showGenre: false,
                        onViewAll: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => MovieListScreen(
                              title: 'Fantasy Movies',
                              movies: provider.getMoviesByGenre('Fantasy'),
                            ),
                          ),
                        ),
                      ),

                      // 13. Sci-Fi Movies
                      _buildGenreSection(
                        title: 'Sci-Fi Movies',
                        movies: provider.getMoviesByGenreRandom('Sci-Fi'),
                        showGenre: false,
                        onViewAll: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => MovieListScreen(
                              title: 'Sci-Fi Movies',
                              movies: provider.getMoviesByGenre('Sci-Fi'),
                            ),
                          ),
                        ),
                      ),

                      // 14. Horror Movies
                      _buildGenreSection(
                        title: 'Horror Movies',
                        movies: provider.getMoviesByGenreRandom('Horror'),
                        showGenre: false,
                        onViewAll: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => MovieListScreen(
                              title: 'Horror Movies',
                              movies: provider.getMoviesByGenre('Horror'),
                            ),
                          ),
                        ),
                      ),

                      // 15. Adventure Movies
                      _buildGenreSection(
                        title: 'Adventure Movies',
                        movies: provider.getMoviesByGenreRandom('Adventure'),
                        showGenre: false,
                        onViewAll: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => MovieListScreen(
                              title: 'Adventure Movies',
                              movies: provider.getMoviesByGenre('Adventure'),
                            ),
                          ),
                        ),
                      ),

                      // 16. All Movies Grid
                      _buildAllMoviesSection(provider),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGenreSection({
    required String title,
    required List<dynamic> movies,
    required VoidCallback onViewAll,
    bool showGenre = false,
  }) {
    if (movies.isEmpty) return const SizedBox.shrink();
    return MovieSectionHorizontal(
      title: title,
      movies: movies.cast(),
      onViewAll: onViewAll,
      showGenre: showGenre,
    );
  }

  Widget _buildAllMoviesSection(MovieProvider provider) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
          child: Text(
            'All Movies',
            style: TextStyle(
              fontFamily: 'DarkGrotesque',
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Theme.of(context).textTheme.titleLarge?.color,
            ),
          ),
        ),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 3,
            childAspectRatio: 0.65,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
          ),
          itemCount: provider.randomAllMovies.length,
          addAutomaticKeepAlives: false,
          addRepaintBoundaries: true,
          cacheExtent: 300,
          itemBuilder: (context, index) {
            return MovieCard(
              movie: provider.randomAllMovies[index],
              width: double.infinity,
              showGenre: true,
            );
          },
        ),
        const SizedBox(height: 20),
      ],
    );
  }

  void _showFilterBottomSheet(BuildContext context) {
    final movieProvider = context.read<MovieProvider>();
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setState) {
            return Container(
              height: MediaQuery.of(context).size.height * 0.6,
              decoration: BoxDecoration(
                color: Theme.of(context).scaffoldBackgroundColor,
                borderRadius:
                const BorderRadius.vertical(top: Radius.circular(20)),
              ),
              child: Column(
                children: [
                  Container(
                    margin: const EdgeInsets.only(top: 12),
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color:
                      isDarkMode ? Colors.grey[700] : Colors.grey[400],
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(20.0),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Filters',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: isDarkMode ? Colors.white : Colors.black,
                          ),
                        ),
                        TextButton(
                          onPressed: () {
                            movieProvider.clearFilters();
                            setState(() {});
                          },
                          child: Text(
                            'Clear All',
                            style: TextStyle(
                              color: isDarkMode
                                  ? AppColors.darkPrimary
                                  : AppColors.lightPrimary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Genre',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color:
                              isDarkMode ? Colors.white : Colors.black87,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: movieProvider.genres.map((genre) {
                              final isSelected =
                                  movieProvider.selectedGenre == genre;
                              return FilterChip(
                                label: Text(
                                  genre,
                                  style: TextStyle(
                                    color: isSelected
                                        ? (isDarkMode
                                        ? Colors.white
                                        : Colors.black87)
                                        : (isDarkMode
                                        ? Colors.white70
                                        : Colors.black87),
                                  ),
                                ),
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
                                    .withOpacity(0.3),
                                checkmarkColor: isDarkMode
                                    ? AppColors.darkPrimary
                                    : AppColors.lightPrimary,
                                showCheckmark: true,
                              );
                            }).toList(),
                          ),
                          const SizedBox(height: 24),
                          Text(
                            'Release Year',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color:
                              isDarkMode ? Colors.white : Colors.black87,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: movieProvider.years.take(15).map((year) {
                              final isSelected =
                                  movieProvider.selectedYear == year;
                              return FilterChip(
                                label: Text(
                                  '$year',
                                  style: TextStyle(
                                    color: isSelected
                                        ? (isDarkMode
                                        ? Colors.white
                                        : Colors.black87)
                                        : (isDarkMode
                                        ? Colors.white70
                                        : Colors.black87),
                                  ),
                                ),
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
                                    .withOpacity(0.3),
                                checkmarkColor: isDarkMode
                                    ? AppColors.darkPrimary
                                    : AppColors.lightPrimary,
                                showCheckmark: true,
                              );
                            }).toList(),
                          ),
                          const SizedBox(height: 24),
                        ],
                      ),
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
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: const Text(
                          'Apply Filters',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  // ── Skeleton loader — shown while data is loading ─────────────────────────
  // Gives the page structure immediately so there's no blank white flash.
  Widget _buildSkeletonHome(bool isDarkMode, Color primaryColor) {
    final base = isDarkMode ? const Color(0xFF1E1E1E) : const Color(0xFFE8E8E8);
    final highlight = isDarkMode ? const Color(0xFF2A2A2A) : const Color(0xFFF5F5F5);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Hero slideshow skeleton
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 10),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _SkeletonBox(width: 160, height: 18, base: base, highlight: highlight),
              _SkeletonBox(width: 50, height: 14, base: base, highlight: highlight),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(18),
            child: _SkeletonBox(
              width: double.infinity,
              height: 260,
              base: base,
              highlight: highlight,
            ),
          ),
        ),
        const SizedBox(height: 20),

        // Section row skeleton × 2
        ...[1, 2].map((_) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
              child: _SkeletonBox(width: 140, height: 18, base: base, highlight: highlight),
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
                  child: _SkeletonBox(width: 130, height: 200, base: base, highlight: highlight),
                ),
              ),
            ),
            const SizedBox(height: 16),
          ],
        )),
      ],
    );
  }
}

// ── Skeleton shimmer box ───────────────────────────────────────────────────────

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
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    )..repeat(reverse: true);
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

class _HamburgerLine extends StatelessWidget {
  final Color color;
  final double width;
  const _HamburgerLine({required this.color, required this.width});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: 2,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(1),
      ),
    );
  }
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
          color:
          isSelected ? primaryColor.withOpacity(0.12) : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected
                ? primaryColor.withOpacity(0.35)
                : Colors.transparent,
            width: 1,
          ),
        ),
        child: Row(
          children: [
            Icon(
              icon,
              size: 20,
              color: isSelected
                  ? primaryColor
                  : (isDarkMode ? Colors.grey[400] : Colors.grey[600]),
            ),
            const SizedBox(width: 14),
            Text(
              label,
              style: TextStyle(
                fontSize: 15,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w400,
                color: isSelected
                    ? primaryColor
                    : (isDarkMode ? Colors.white : Colors.black87),
              ),
            ),
            const Spacer(),
            if (isSelected)
              Icon(Icons.check_circle_rounded, size: 18, color: primaryColor),
          ],
        ),
      ),
    );
  }
}