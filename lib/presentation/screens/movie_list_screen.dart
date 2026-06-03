import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:movie_hub/data/models/movie_model.dart';
import 'package:movie_hub/presentation/providers/movie_provider.dart';
import 'package:movie_hub/presentation/widgets/movie_card.dart';
import 'package:movie_hub/presentation/widgets/search_bar_widget.dart';
import 'package:movie_hub/core/constants/app_colors.dart';
import 'package:movie_hub/core/utils/debouncer.dart';

class MovieListScreen extends StatefulWidget {
  final String title;
  final List<MovieModel> movies;
  final String? searchQuery;
  final bool isSearchMode;

  const MovieListScreen({
    super.key,
    required this.title,
    required this.movies,
    this.searchQuery,
    this.isSearchMode = false,
  });

  @override
  State<MovieListScreen> createState() => _MovieListScreenState();
}

class _MovieListScreenState extends State<MovieListScreen> {
  late List<MovieModel> _filteredMovies;
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();
  final Debouncer _debouncer = Debouncer(milliseconds: 300);
  String _selectedGenre = 'All';
  int? _selectedYear;

  @override
  void initState() {
    super.initState();
    _filteredMovies = List.from(widget.movies);
    _searchController.text = widget.searchQuery ?? '';
    if (widget.searchQuery != null && widget.searchQuery!.isNotEmpty) {
      _filterMovies();
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    _searchFocusNode.dispose();
    _debouncer.cancel();
    super.dispose();
  }

  void _filterMovies() {
    _debouncer.run(() {
      setState(() {
        final movieProvider = context.read<MovieProvider>();
        final lowerQuery = _searchController.text.toLowerCase().trim();

        final sourceList = widget.isSearchMode
            ? movieProvider.allMovies
            : widget.movies;

        _filteredMovies = sourceList.where((movie) {
          final searchMatch = _searchController.text.isEmpty ||
              movie.title.toLowerCase().contains(lowerQuery);

          final genreMatch = _selectedGenre == 'All' || movie.genre == _selectedGenre;
          final yearMatch = _selectedYear == null || movie.year == _selectedYear;

          return searchMatch && genreMatch && yearMatch;
        }).toList();

        if (_searchController.text.isNotEmpty) {
          _filteredMovies.sort((a, b) {
            final aStartsWith = a.title.toLowerCase().startsWith(lowerQuery);
            final bStartsWith = b.title.toLowerCase().startsWith(lowerQuery);

            if (aStartsWith && !bStartsWith) return -1;
            if (!aStartsWith && bStartsWith) return 1;
            return a.title.length.compareTo(b.title.length);
          });
        }
      });
    });
  }

  void _handleSearch(String query) {
    _filterMovies();
  }

  Future<bool> _onWillPop() async {
    Navigator.pop(context);
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final movieProvider = context.read<MovieProvider>();
    final allGenres = ['All', ...movieProvider.genres];
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;

    return WillPopScope(
      onWillPop: _onWillPop,
      child: Scaffold(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        appBar: AppBar(
          title: Text(widget.title),
          elevation: 0,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: () => Navigator.pop(context),
          ),
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(70),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                  child: SearchBarWidget(
                    controller: _searchController,
                    focusNode: _searchFocusNode,
                    onChanged: _handleSearch,
                    onSearch: (query) {
                      _filterMovies();
                    },
                    onFilterTap: () {
                      _showFilterBottomSheet(context, allGenres, movieProvider.years);
                    },
                  ),
                ),
                if (_selectedGenre != 'All' || _selectedYear != null)
                  Container(
                    height: 35,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    margin: const EdgeInsets.only(bottom: 8),
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      children: [
                        if (_selectedGenre != 'All')
                          Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: Chip(
                              label: Text(
                                _selectedGenre,
                                style: TextStyle(
                                  color: isDarkMode ? Colors.white : Colors.black87,
                                ),
                              ),
                              onDeleted: () {
                                setState(() {
                                  _selectedGenre = 'All';
                                  _filterMovies();
                                });
                              },
                              backgroundColor: isDarkMode
                                  ? AppColors.darkPrimary.withOpacity(0.2)
                                  : AppColors.lightPrimary.withOpacity(0.1),
                              deleteIconColor: isDarkMode ? AppColors.darkPrimary : AppColors.lightPrimary,
                            ),
                          ),
                        if (_selectedYear != null)
                          Chip(
                            label: Text(
                              '${_selectedYear}',
                              style: TextStyle(
                                color: isDarkMode ? Colors.white : Colors.black87,
                              ),
                            ),
                            onDeleted: () {
                              setState(() {
                                _selectedYear = null;
                                _filterMovies();
                              });
                            },
                            backgroundColor: isDarkMode
                                ? AppColors.darkPrimary.withOpacity(0.2)
                                : AppColors.lightPrimary.withOpacity(0.1),
                            deleteIconColor: isDarkMode ? AppColors.darkPrimary : AppColors.lightPrimary,
                          ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
        body: _filteredMovies.isEmpty
            ? Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.movie_outlined,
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
              const SizedBox(height: 8),
              Text(
                'Try adjusting your filters',
                style: TextStyle(
                  fontSize: 14,
                  color: isDarkMode ? Colors.grey[500] : Colors.grey[500],
                ),
              ),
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
          itemCount: _filteredMovies.length,
          addAutomaticKeepAlives: true,
          addRepaintBoundaries: true,
          cacheExtent: 1000,
          itemBuilder: (context, index) {
            // NO Hero wrapper here - Hero only in detail screen
            return MovieCard(
              movie: _filteredMovies[index],
              width: double.infinity,
              showGenre: true,
            );
          },
        ),
      ),
    );
  }

  void _showFilterBottomSheet(BuildContext context, List<String> genres, List<int> years) {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;
    String tempGenre = _selectedGenre;
    int? tempYear = _selectedYear;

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
                borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
              ),
              child: Column(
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
                            setState(() {
                              tempGenre = 'All';
                              tempYear = null;
                            });
                          },
                          child: Text(
                            'Clear All',
                            style: TextStyle(
                              color: isDarkMode ? AppColors.darkPrimary : AppColors.lightPrimary,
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
                              color: isDarkMode ? Colors.white : Colors.black87,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: genres.map((genre) {
                              final isSelected = tempGenre == genre;
                              return FilterChip(
                                label: Text(
                                  genre,
                                  style: TextStyle(
                                    color: isSelected
                                        ? (isDarkMode ? Colors.white : Colors.black87)
                                        : (isDarkMode ? Colors.white70 : Colors.black87),
                                  ),
                                ),
                                selected: isSelected,
                                onSelected: (selected) {
                                  setState(() {
                                    tempGenre = selected ? genre : 'All';
                                  });
                                },
                                backgroundColor: isDarkMode ? Colors.grey[800] : Colors.grey[200],
                                selectedColor: (isDarkMode ? AppColors.darkPrimary : AppColors.lightPrimary).withOpacity(0.3),
                                checkmarkColor: isDarkMode ? AppColors.darkPrimary : AppColors.lightPrimary,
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
                              color: isDarkMode ? Colors.white : Colors.black87,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: years.take(15).map((year) {
                              final isSelected = tempYear == year;
                              return FilterChip(
                                label: Text(
                                  '$year',
                                  style: TextStyle(
                                    color: isSelected
                                        ? (isDarkMode ? Colors.white : Colors.black87)
                                        : (isDarkMode ? Colors.white70 : Colors.black87),
                                  ),
                                ),
                                selected: isSelected,
                                onSelected: (selected) {
                                  setState(() {
                                    tempYear = selected ? year : null;
                                  });
                                },
                                backgroundColor: isDarkMode ? Colors.grey[800] : Colors.grey[200],
                                selectedColor: (isDarkMode ? AppColors.darkPrimary : AppColors.lightPrimary).withOpacity(0.3),
                                checkmarkColor: isDarkMode ? AppColors.darkPrimary : AppColors.lightPrimary,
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
                        onPressed: () {
                          this.setState(() {
                            _selectedGenre = tempGenre;
                            _selectedYear = tempYear;
                          });
                          _filterMovies();
                          Navigator.pop(context);
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: isDarkMode ? AppColors.darkPrimary : AppColors.lightPrimary,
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
}