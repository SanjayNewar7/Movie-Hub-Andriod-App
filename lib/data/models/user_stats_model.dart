class UserStatsModel {
  final int totalMoviesWatched;
  final Duration totalWatchTime;
  final int totalFavorites;
  final int totalWatchlist;
  final int totalRatingsGiven;
  final double averageRatingGiven;
  final int currentStreak;
  final int longestStreak;
  final DateTime lastWatchDate;
  final Map<String, int> genreBreakdown;
  final Map<int, int> ratingsBreakdown;
  final Map<String, int> watchTimeByDay;
  final Map<String, int> watchTimeByMonth;
  final List<Achievement> achievements;
  final int weeklyGoal;
  final int weeklyProgress;

  UserStatsModel({
    required this.totalMoviesWatched,
    required this.totalWatchTime,
    required this.totalFavorites,
    required this.totalWatchlist,
    required this.totalRatingsGiven,
    required this.averageRatingGiven,
    required this.currentStreak,
    required this.longestStreak,
    required this.lastWatchDate,
    required this.genreBreakdown,
    required this.ratingsBreakdown,
    required this.watchTimeByDay,
    required this.watchTimeByMonth,
    required this.achievements,
    required this.weeklyGoal,
    required this.weeklyProgress,
  });

  factory UserStatsModel.empty() {
    return UserStatsModel(
      totalMoviesWatched: 0,
      totalWatchTime: Duration.zero,
      totalFavorites: 0,
      totalWatchlist: 0,
      totalRatingsGiven: 0,
      averageRatingGiven: 0.0,
      currentStreak: 0,
      longestStreak: 0,
      lastWatchDate: DateTime.now(),
      genreBreakdown: {},
      ratingsBreakdown: {},
      watchTimeByDay: {},
      watchTimeByMonth: {},
      achievements: [],
      weeklyGoal: 5,
      weeklyProgress: 0,
    );
  }

  String get formattedWatchTime {
    final hours = totalWatchTime.inHours;
    final minutes = totalWatchTime.inMinutes.remainder(60);
    if (hours > 0) {
      return '$hours h ${minutes}m';
    }
    return '$minutes min';
  }

  String get formattedWatchTimeShort {
    final hours = totalWatchTime.inHours;
    if (hours > 0) {
      return '${hours}h';
    }
    return '${totalWatchTime.inMinutes}m';
  }

  double get completionRate {
    if (weeklyGoal == 0) return 0.0;
    return (weeklyProgress / weeklyGoal).clamp(0.0, 1.0);
  }

  String get topGenre {
    if (genreBreakdown.isEmpty) return 'None';
    return genreBreakdown.entries.reduce((a, b) => a.value > b.value ? a : b).key;
  }

  int get topGenreCount {
    if (genreBreakdown.isEmpty) return 0;
    return genreBreakdown.entries.reduce((a, b) => a.value > b.value ? a : b).value;
  }
}

class Achievement {
  final String id;
  final String title;
  final String description;
  final String icon;
  final bool isUnlocked;
  final DateTime? unlockedAt;
  final int progress;
  final int target;

  Achievement({
    required this.id,
    required this.title,
    required this.description,
    required this.icon,
    required this.isUnlocked,
    this.unlockedAt,
    required this.progress,
    required this.target,
  });

  double get progressPercentage {
    if (target == 0) return 0.0;
    return (progress / target).clamp(0.0, 1.0);
  }

  factory Achievement.fromJson(Map<String, dynamic> json) {
    return Achievement(
      id: json['id'] as String,
      title: json['title'] as String,
      description: json['description'] as String,
      icon: json['icon'] as String,
      isUnlocked: json['isUnlocked'] as bool,
      unlockedAt: json['unlockedAt'] != null
          ? DateTime.parse(json['unlockedAt'] as String)
          : null,
      progress: json['progress'] as int,
      target: json['target'] as int,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'description': description,
      'icon': icon,
      'isUnlocked': isUnlocked,
      'unlockedAt': unlockedAt?.toIso8601String(),
      'progress': progress,
      'target': target,
    };
  }
}