import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:movie_hub/presentation/providers/rating_provider.dart';
import 'package:movie_hub/data/models/rating_model.dart';
import 'package:movie_hub/core/constants/app_colors.dart';

class RatingDisplay extends StatelessWidget {
  final String movieId;
  final RatingModel? rating;
  final bool showCount;
  final double starSize;
  final Color? starColor;
  final MainAxisAlignment alignment;
  final bool interactive;
  final VoidCallback? onRated;

  const RatingDisplay({
    super.key,
    required this.movieId,
    this.rating,
    this.showCount = true,
    this.starSize = 16,
    this.starColor,
    this.alignment = MainAxisAlignment.start,
    this.interactive = false,
    this.onRated,
  });

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<RatingModel>(
      future: context.read<RatingProvider>().fetchRating(movieId),
      initialData: rating,
      builder: (context, snapshot) {
        final displayRating = snapshot.data ?? rating;
        final avgRating = displayRating?.averageRating ?? 0.0;
        final totalRatings = displayRating?.totalRatings ?? 0;

        return Row(
          mainAxisAlignment: alignment,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (interactive)
              _InteractiveStars(
                movieId: movieId,
                rating: displayRating,
                starSize: starSize,
                starColor: starColor,
                onRated: onRated,
              )
            else
              _buildStars(avgRating, context),
            if (showCount && totalRatings > 0) ...[
              const SizedBox(width: 6),
              Text(
                '${avgRating.toStringAsFixed(1)} (${_formatCount(totalRatings)})',
                style: TextStyle(
                  fontSize: starSize - 2,
                  color: Colors.grey[600],
                  fontWeight: FontWeight.w500,
                ),
              ),
            ] else if (showCount && totalRatings == 0) ...[
              const SizedBox(width: 6),
              Text(
                'No ratings',
                style: TextStyle(
                  fontSize: starSize - 2,
                  color: Colors.grey[500],
                  fontStyle: FontStyle.italic,
                ),
              ),
            ],
          ],
        );
      },
    );
  }

  Widget _buildStars(double rating, BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(5, (index) {
        final starValue = index + 1;
        final double fillAmount = (rating - index).clamp(0.0, 1.0);

        return Stack(
          children: [
            Icon(
              Icons.star_border,
              size: starSize,
              color: starColor ?? Colors.grey[400],
            ),
            ClipRect(
              child: Align(
                alignment: Alignment.centerLeft,
                widthFactor: fillAmount,
                child: Icon(
                  Icons.star,
                  size: starSize,
                  color: starColor ?? Colors.amber,
                ),
              ),
            ),
          ],
        );
      }),
    );
  }

  String _formatCount(int count) {
    if (count >= 1000000) {
      return '${(count / 1000000).toStringAsFixed(1)}M';
    } else if (count >= 1000) {
      return '${(count / 1000).toStringAsFixed(1)}K';
    }
    return count.toString();
  }
}

class _InteractiveStars extends StatefulWidget {
  final String movieId;
  final RatingModel? rating;
  final double starSize;
  final Color? starColor;
  final VoidCallback? onRated;

  const _InteractiveStars({
    required this.movieId,
    this.rating,
    required this.starSize,
    this.starColor,
    this.onRated,
  });

  @override
  State<_InteractiveStars> createState() => _InteractiveStarsState();
}

class _InteractiveStarsState extends State<_InteractiveStars> {
  int _hoverRating = 0;
  bool _isSubmitting = false;

  @override
  Widget build(BuildContext context) {
    return Consumer<RatingProvider>(
      builder: (context, provider, child) {
        final userRating = provider.getUserRating(widget.movieId);
        final displayRating = _hoverRating > 0 ? _hoverRating : (userRating ?? 0);

        return Row(
          mainAxisSize: MainAxisSize.min,
          children: List.generate(5, (index) {
            final starValue = index + 1;
            final isFilled = starValue <= displayRating;

            return GestureDetector(
              onTap: _isSubmitting ? null : () => _submitRating(provider, starValue),
              child: MouseRegion(
                onEnter: (_) => setState(() => _hoverRating = starValue),
                onExit: (_) => setState(() => _hoverRating = 0),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2),
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 200),
                    transitionBuilder: (child, animation) {
                      return ScaleTransition(
                        scale: animation,
                        child: child,
                      );
                    },
                    child: Icon(
                      isFilled ? Icons.star : Icons.star_border,
                      key: ValueKey(isFilled),
                      size: widget.starSize,
                      color: isFilled ? (widget.starColor ?? Colors.amber) : Colors.grey[400],
                    ),
                  ),
                ),
              ),
            );
          }),
        );
      },
    );
  }

  Future<void> _submitRating(RatingProvider provider, int rating) async {
    if (_isSubmitting) return;

    setState(() => _isSubmitting = true);

    final success = await provider.submitRating(
      movieId: widget.movieId,
      rating: rating,
    );

    setState(() => _isSubmitting = false);

    if (success && mounted) {
      widget.onRated?.call();

      // Show subtle confirmation
      ScaffoldMessenger.of(context).clearSnackBars();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.check_circle,
                color: Colors.white,
                size: 18,
              ),
              const SizedBox(width: 10),
              Text(
                'Rated $rating ★',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,),
              ),
            ],
          ),
          duration: const Duration(seconds: 1),
          backgroundColor: AppColors.lightPrimary,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          margin: const EdgeInsets.all(20),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        ),
      );
    }
  }
}