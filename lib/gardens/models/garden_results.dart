import 'garden.dart';
import 'planting.dart';

class GardenResults {
  const GardenResults({
    required this.count,
    required this.results,
    required this.locations,
    this.methods = const [],
    this.visibilityCounts = const {},
  });

  factory GardenResults.fromJson(Map<String, dynamic> json) {
    return GardenResults(
      count: json['count'] as int,
      results: List.unmodifiable(
        (json['results'] as List<dynamic>)
            .cast<Map<String, dynamic>>()
            .map(Garden.fromJson),
      ),
      locations: List.unmodifiable((json['locations'] as List).cast<String>()),
      methods: List.unmodifiable(
        (json['methods'] as List?)?.cast<String>() ?? const [],
      ),
      visibilityCounts: Map.unmodifiable(
        (json['visibility_counts'] as Map?)?.cast<String, int>() ?? const {},
      ),
    );
  }

  final int count;
  final List<Garden> results;
  final List<String> locations;
  final List<String> methods;
  final Map<String, int> visibilityCounts;
}

class PlantingResults {
  const PlantingResults({
    required this.count,
    required this.results,
    required this.methods,
  });

  factory PlantingResults.fromJson(Map<String, dynamic> json) {
    return PlantingResults(
      count: json['count'] as int,
      results: _parsePlantings(json['results'] as List<dynamic>),
      methods: List.unmodifiable((json['methods'] as List).cast<String>()),
    );
  }

  final int count;
  final List<Planting> results;
  final List<String> methods;
}

class GardenDetail {
  const GardenDetail({required this.garden, required this.plantings});

  factory GardenDetail.fromExploreJson(Map<String, dynamic> json) {
    return GardenDetail(
      garden: Garden.fromJson(json),
      plantings: PlantingResults(
        count: json['filtered_planting_count'] as int,
        results: _parsePlantings(json['plantings'] as List<dynamic>),
        methods: List.unmodifiable(
          (json['planting_methods'] as List).cast<String>(),
        ),
      ),
    );
  }

  final Garden garden;
  final PlantingResults plantings;
}

List<Planting> _parsePlantings(List<dynamic> rows) {
  return List.unmodifiable(
      rows.cast<Map<String, dynamic>>().map(Planting.fromJson));
}
