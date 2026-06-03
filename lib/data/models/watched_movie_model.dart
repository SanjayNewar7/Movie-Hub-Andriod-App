class WatchedMovieModel {
  final String movieId;
  final DateTime watchedAt;
  final Duration watchDuration;
  final double completionPercentage; // 0.0 to 1.0

  WatchedMovieModel({
    required this.movieId,
    required this.watchedAt,
    required this.watchDuration,
    required this.completionPercentage,
  });

  Map<String, dynamic> toJson() => {
    'movieId': movieId,
    'watchedAt': watchedAt.toIso8601String(),
    'watchDuration': watchDuration.inSeconds,
    'completionPercentage': completionPercentage,
  };

  factory WatchedMovieModel.fromJson(Map<String, dynamic> json) {
    return WatchedMovieModel(
      movieId: json['movieId'] as String,
      watchedAt: DateTime.parse(json['watchedAt'] as String),
      watchDuration: Duration(seconds: json['watchDuration'] as int),
      completionPercentage: (json['completionPercentage'] as num).toDouble(),
    );
  }

  @override
  String toString() {
    return 'WatchedMovieModel(movieId: $movieId, watchDuration: ${watchDuration.inMinutes} min, completion: ${(completionPercentage * 100).toStringAsFixed(1)}%)';
  }
}