// lib/data/models/pagination_model.dart
// Mirrors the pagination envelope returned by the Netlify function.

class PaginationModel {
  final int? page;
  final int limit;
  final int total;
  final int? totalPages;
  final bool hasNext;
  final bool hasPrev;
  final String? nextCursor; // pass as ?cursor= on the next request
  final int currentCount;

  const PaginationModel({
    this.page,
    required this.limit,
    required this.total,
    this.totalPages,
    required this.hasNext,
    required this.hasPrev,
    this.nextCursor,
    required this.currentCount,
  });

  factory PaginationModel.fromJson(Map<String, dynamic> json) {
    return PaginationModel(
      page:         json['page'] as int?,
      limit:        (json['limit'] as num?)?.toInt() ?? 20,
      total:        (json['total'] as num?)?.toInt() ?? 0,
      totalPages:   json['totalPages'] as int?,
      hasNext:      json['hasNext'] as bool? ?? false,
      hasPrev:      json['hasPrev'] as bool? ?? false,
      nextCursor:   json['nextCursor'] as String?,
      currentCount: (json['currentCount'] as num?)?.toInt() ?? 0,
    );
  }

  /// Convenience: first page with no data yet
  factory PaginationModel.empty() => const PaginationModel(
    limit: 20,
    total: 0,
    hasNext: false,
    hasPrev: false,
    currentCount: 0,
  );

  @override
  String toString() =>
      'PaginationModel(page: $page, total: $total, hasNext: $hasNext, nextCursor: $nextCursor)';
}