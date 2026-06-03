import 'package:flutter/material.dart';
import 'package:movie_hub/core/constants/app_colors.dart';

class CastList extends StatelessWidget {
  final List<String> cast;

  const CastList({
    super.key,
    required this.cast,
  });

  @override
  Widget build(BuildContext context) {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;

    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Cast',
            style: TextStyle(
              fontFamily: 'DarkGrotesque',
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Theme.of(context).textTheme.titleLarge?.color,
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: cast.map((actor) => _buildCastChip(actor, isDarkMode)).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildCastChip(String actorName, bool isDarkMode) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: isDarkMode ? Colors.grey[800] : Colors.grey[200],
        borderRadius: BorderRadius.circular(6), // Minimal curve
      ),
      child: Text(
        actorName,
        style: TextStyle(
          fontFamily: 'DarkGrotesque',
          fontSize: 14,
          fontWeight: FontWeight.w500,
          color: isDarkMode ? Colors.white70 : Colors.black87,
        ),
      ),
    );
  }
}