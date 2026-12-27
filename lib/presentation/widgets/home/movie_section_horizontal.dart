import 'package:flutter/material.dart';
import 'package:movie_hub/data/models/movie_model.dart';
import 'package:movie_hub/presentation/widgets/section_header.dart';
import 'package:movie_hub/presentation/widgets/movie_card.dart';

class MovieSectionHorizontal extends StatelessWidget {
  final String title;
  final List<MovieModel> movies;
  final VoidCallback? onViewAll;
  final bool showGenre;

  const MovieSectionHorizontal({
    super.key,
    required this.title,
    required this.movies,
    this.onViewAll,
    this.showGenre = true,
  });

  @override
  Widget build(BuildContext context) {
    if (movies.isEmpty) {
      return const SizedBox.shrink();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeader(
          title: title,
          onSeeMore: onViewAll,
        ),
        SizedBox(
          height: 220,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: movies.length,
            addAutomaticKeepAlives: true,
            addRepaintBoundaries: true,
            cacheExtent: 150,
            itemBuilder: (context, index) {
              return Padding(
                padding: const EdgeInsets.only(right: 12),
                child: MovieCard(
                  movie: movies[index],
                  showGenre: showGenre,
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 8),
      ],
    );
  }
}
