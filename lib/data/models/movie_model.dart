import 'package:equatable/equatable.dart';
import 'package:movie_hub/data/models/rating_model.dart';

class MovieModel extends Equatable {
  final String id;
  final String title;
  final String genre;
  final int year;
  final String distributor;
  final List<String> cast;
  final String youtubeLink;
  final String thumbnail;
  final String description;
  final DateTime createdAt;
  final DateTime updatedAt;
  final RatingModel? rating;

  const MovieModel({
    required this.id,
    required this.title,
    required this.genre,
    required this.year,
    required this.distributor,
    required this.cast,
    required this.youtubeLink,
    required this.thumbnail,
    required this.description,
    required this.createdAt,
    required this.updatedAt,
    this.rating,
  });

  factory MovieModel.fromJson(Map<String, dynamic> json) {
    return MovieModel(
      id: json['id'] as String? ?? '',
      title: json['title'] as String? ?? '',
      genre: json['genre'] as String? ?? '',
      year: json['year'] as int? ?? 0,
      distributor: json['distributor'] as String? ?? '',
      cast: (json['cast'] as List<dynamic>?)?.map((e) => e.toString()).toList() ?? [],
      youtubeLink: json['youtubeLink'] as String? ?? '',
      thumbnail: json['thumbnail'] as String? ?? '',
      description: json['description'] as String? ?? '',
      createdAt: json['createdAt'] != null
          ? DateTime.parse(json['createdAt'] as String)
          : DateTime.now(),
      updatedAt: json['updatedAt'] != null
          ? DateTime.parse(json['updatedAt'] as String)
          : DateTime.now(),
      rating: json['rating'] != null
          ? RatingModel.fromJson(json['rating'] as Map<String, dynamic>)
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'genre': genre,
      'year': year,
      'distributor': distributor,
      'cast': cast,
      'youtubeLink': youtubeLink,
      'thumbnail': thumbnail,
      'description': description,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
      'rating': rating?.toJson(),
    };
  }

  // Get YouTube Video ID from link
  String get youtubeId {
    final uri = Uri.parse(youtubeLink);
    return uri.queryParameters['v'] ?? '';
  }

  @override
  List<Object?> get props => [id, title, year, rating];
}