import 'package:movie_hub/data/models/movie_model.dart';
import 'package:movie_hub/data/models/pagination_model.dart';

class ApiResponse {
  final bool success;
  final int count;
  final List<MovieModel> movies;
  final PaginationModel? pagination;
  final Map<String, dynamic>? filters;

  const ApiResponse({
    required this.success,
    required this.count,
    required this.movies,
    this.pagination,
    this.filters,
  });

  factory ApiResponse.fromJson(Map<String, dynamic> json) {
    final rawMovies = json['movies'] as List<dynamic>? ?? [];
    return ApiResponse(
      success: json['success'] as bool? ?? false,
      count:   (json['count']   as num?)?.toInt() ?? rawMovies.length,
      movies:  rawMovies
          .map((m) => MovieModel.fromJson(m as Map<String, dynamic>))
          .toList(),
      pagination: json['pagination'] != null
          ? PaginationModel.fromJson(
          json['pagination'] as Map<String, dynamic>)
          : null,
      filters: json['filters'] as Map<String, dynamic>?,
    );
  }
}