import 'forum.dart';

/// Response of GET /api/forum/
class PagedForums {
  final int count;
  final int page;
  final int numPages;
  final List<Forum> results;

  const PagedForums({
    required this.count,
    required this.page,
    required this.numPages,
    required this.results,
  });

  bool get hasNext => page < numPages;

  factory PagedForums.fromJson(Map<String, dynamic> json) => PagedForums(
        count: (json['count'] as int?) ?? 0,
        page: (json['page'] as int?) ?? 1,
        numPages: (json['num_pages'] as int?) ?? 1,
        results: (json['results'] as List<dynamic>)
            .map((f) => Forum.fromJson(f as Map<String, dynamic>))
            .toList(),
      );
}
