import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:shimmer/shimmer.dart';
import 'package:movie_hub/core/utils/poster_url.dart';

class OptimizedNetworkImage extends StatelessWidget {
  final String imageUrl;
  final double? width;
  final double? height;
  final BoxFit fit;
  final int? memCacheWidth;
  final int? memCacheHeight;
  final bool useShimmer;
  final Widget? customPlaceholder;
  final Widget? customErrorWidget;
  final Alignment alignment;

  const OptimizedNetworkImage({
    super.key,
    required this.imageUrl,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.memCacheWidth,
    this.memCacheHeight,
    this.useShimmer = true,
    this.customPlaceholder,
    this.customErrorWidget,
    this.alignment = Alignment.center,
  });

  @override
  Widget build(BuildContext context) {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;

    // SAFELY calculate cache dimensions
    int? safeCacheWidth;
    int? safeCacheHeight;

    if (memCacheWidth != null && memCacheHeight != null) {
      // Ensure values are finite and valid
      if (memCacheWidth!.isFinite && memCacheHeight!.isFinite) {
        safeCacheWidth = memCacheWidth!.round().clamp(1, 4096);
        safeCacheHeight = memCacheHeight!.round().clamp(1, 4096);
      }
    } else {
      // Fallback to reasonable defaults based on available dimensions
      if (width != null && width!.isFinite && width! > 0) {
        safeCacheWidth = (width! * 2).round().clamp(100, 2048);
      }
      if (height != null && height!.isFinite && height! > 0) {
        safeCacheHeight = (height! * 2).round().clamp(150, 3072);
      }
    }

    // Shared size buckets let a poster reused in the hero and a row hit the
    // same disk cache entry instead of downloading two close variants.
    final deliveryWidth = (safeCacheWidth ?? 400) <= 500 ? 400 : 800;

    return CachedNetworkImage(
      imageUrl: posterUrl(imageUrl, width: deliveryWidth),
      width: width,
      height: height,
      fit: fit,
      alignment: alignment,
      memCacheWidth: safeCacheWidth,
      memCacheHeight: safeCacheHeight,
      maxWidthDiskCache: safeCacheWidth,
      maxHeightDiskCache: safeCacheHeight,
      fadeInDuration: const Duration(milliseconds: 200),
      fadeOutDuration: const Duration(milliseconds: 100),
      placeholderFadeInDuration: const Duration(milliseconds: 150),
      placeholder: (context, url) =>
          customPlaceholder ??
          (useShimmer
              ? _buildShimmerPlaceholder(isDarkMode)
              : _buildSimplePlaceholder(isDarkMode)),
      errorWidget: (context, url, error) =>
          customErrorWidget ?? _buildErrorWidget(isDarkMode),
      // Add these for better performance
      useOldImageOnUrlChange: true,
      filterQuality: FilterQuality.medium,
    );
  }

  Widget _buildShimmerPlaceholder(bool isDarkMode) {
    return Shimmer.fromColors(
      baseColor: isDarkMode ? const Color(0xFF2A2A2A) : const Color(0xFFE0E0E0),
      highlightColor:
          isDarkMode ? const Color(0xFF3D3D3D) : const Color(0xFFF5F5F5),
      period: const Duration(milliseconds: 1000),
      child: Container(
        width: width?.isFinite == true ? width : double.infinity,
        height: height?.isFinite == true ? height : double.infinity,
        decoration: BoxDecoration(
          color: isDarkMode ? const Color(0xFF1A1A1A) : Colors.white,
          borderRadius: BorderRadius.circular(12),
        ),
      ),
    );
  }

  Widget _buildSimplePlaceholder(bool isDarkMode) {
    return Container(
      width: width?.isFinite == true ? width : double.infinity,
      height: height?.isFinite == true ? height : double.infinity,
      decoration: BoxDecoration(
        color: isDarkMode ? const Color(0xFF2A2A2A) : const Color(0xFFE0E0E0),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Center(
        child: SizedBox(
          width: 24,
          height: 24,
          child: CircularProgressIndicator(
            strokeWidth: 2,
            valueColor: AlwaysStoppedAnimation<Color>(
              isDarkMode ? Colors.grey[400]! : Colors.grey[600]!,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildErrorWidget(bool isDarkMode) {
    return Container(
      width: width?.isFinite == true ? width : double.infinity,
      height: height?.isFinite == true ? height : double.infinity,
      decoration: BoxDecoration(
        color: isDarkMode ? const Color(0xFF2A2A2A) : const Color(0xFFE0E0E0),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.broken_image,
            color: isDarkMode ? Colors.grey[600] : Colors.grey[500],
            size: 32,
          ),
          const SizedBox(height: 4),
          Text(
            'Failed to load',
            style: TextStyle(
              fontSize: 10,
              color: isDarkMode ? Colors.grey[500] : Colors.grey[600],
            ),
          ),
        ],
      ),
    );
  }
}
