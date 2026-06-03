import 'package:equatable/equatable.dart';

class RatingModel extends Equatable {
  final String movieId;
  final double averageRating;
  final int totalRatings;
  final Map<int, int> breakdown;
  final DateTime? lastRatedAt;

  const RatingModel({
    required this.movieId,
    required this.averageRating,
    required this.totalRatings,
    required this.breakdown,
    this.lastRatedAt,
  });

  factory RatingModel.fromJson(Map<String, dynamic> json) {
    final breakdownJson = json['breakdown'] as Map<String, dynamic>? ?? {};
    final breakdown = <int, int>{};
    breakdownJson.forEach((key, value) {
      breakdown[int.parse(key)] = value as int;
    });

    return RatingModel(
      movieId: json['movieId'] as String? ?? '',
      averageRating: (json['averageRating'] as num?)?.toDouble() ?? 0.0,
      totalRatings: json['totalRatings'] as int? ?? 0,
      breakdown: breakdown,
      lastRatedAt: json['lastRatedAt'] != null
          ? DateTime.parse(json['lastRatedAt'] as String)
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    final breakdownJson = <String, dynamic>{};
    breakdown.forEach((key, value) {
      breakdownJson[key.toString()] = value;
    });

    return {
      'movieId': movieId,
      'averageRating': averageRating,
      'totalRatings': totalRatings,
      'breakdown': breakdownJson,
      'lastRatedAt': lastRatedAt?.toIso8601String(),
    };
  }

  RatingModel copyWith({
    String? movieId,
    double? averageRating,
    int? totalRatings,
    Map<int, int>? breakdown,
    DateTime? lastRatedAt,
  }) {
    return RatingModel(
      movieId: movieId ?? this.movieId,
      averageRating: averageRating ?? this.averageRating,
      totalRatings: totalRatings ?? this.totalRatings,
      breakdown: breakdown ?? this.breakdown,
      lastRatedAt: lastRatedAt ?? this.lastRatedAt,
    );
  }

  String get displayRating => averageRating.toStringAsFixed(1);

  String get ratingText {
    if (totalRatings == 0) return 'No ratings';
    return '$displayRating (${_formatCount(totalRatings)})';
  }

  String _formatCount(int count) {
    if (count >= 1000000) {
      return '${(count / 1000000).toStringAsFixed(1)}M';
    } else if (count >= 1000) {
      return '${(count / 1000).toStringAsFixed(1)}K';
    }
    return count.toString();
  }

  int get fiveStarCount => breakdown[5] ?? 0;
  int get fourStarCount => breakdown[4] ?? 0;
  int get threeStarCount => breakdown[3] ?? 0;
  int get twoStarCount => breakdown[2] ?? 0;
  int get oneStarCount => breakdown[1] ?? 0;

  double get fiveStarPercentage => totalRatings > 0 ? (fiveStarCount / totalRatings) * 100 : 0;
  double get fourStarPercentage => totalRatings > 0 ? (fourStarCount / totalRatings) * 100 : 0;
  double get threeStarPercentage => totalRatings > 0 ? (threeStarCount / totalRatings) * 100 : 0;
  double get twoStarPercentage => totalRatings > 0 ? (twoStarCount / totalRatings) * 100 : 0;
  double get oneStarPercentage => totalRatings > 0 ? (oneStarCount / totalRatings) * 100 : 0;

  @override
  List<Object?> get props => [movieId, averageRating, totalRatings, breakdown, lastRatedAt];
}

class RatingSubmissionResponse {
  final bool success;
  final RatingModel? rating;
  final String? message;

  const RatingSubmissionResponse({
    required this.success,
    this.rating,
    this.message,
  });

  factory RatingSubmissionResponse.fromJson(Map<String, dynamic> json) {
    return RatingSubmissionResponse(
      success: json['success'] as bool? ?? false,
      rating: json['rating'] != null
          ? RatingModel.fromJson(json['rating'] as Map<String, dynamic>)
          : null,
      message: json['message'] as String?,
    );
  }
}