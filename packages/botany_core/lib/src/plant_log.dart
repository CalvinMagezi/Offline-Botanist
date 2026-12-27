import 'plant.dart';

/// The user's plants and their sightings, held in memory.
class PlantLog {
  final Map<String, Plant> _plants = {};
  final List<Sighting> _sightings = [];
  final List<Preparation> _preparations = [];

  PlantLog();

  Iterable<Plant> get plants => _plants.values;

  void addPlant(Plant plant) {
    if (_plants.containsKey(plant.id)) {
      throw StateError('a plant with id ${plant.id} is already logged');
    }
    _plants[plant.id] = plant;
  }

  Plant? plant(String id) => _plants[id];

  /// Plants matching [query] in their common or scientific name, sorted by
  /// common name (case-insensitive) then id. An empty or blank query returns
  /// all logged plants.
  List<Plant> searchPlants(String query) {
    final needle = query.trim().toLowerCase();
    final matches = <Plant>[];
    for (final plant in _plants.values) {
      if (_matches(plant, needle)) {
        matches.add(plant);
      }
    }
    matches.sort(_comparePlants);
    return matches;
  }

  /// Records a sighting. A sighting of a plant that is not logged is refused,
  /// so the log never holds an orphan.
  void recordSighting(Sighting sighting) {
    if (!_plants.containsKey(sighting.plantId)) {
      throw StateError('no plant with id ${sighting.plantId} is logged');
    }
    _sightings.add(sighting);
  }

  /// Sightings of one plant, newest first.
  List<Sighting> sightingsOf(String plantId) =>
      _sightings.where((s) => s.plantId == plantId).toList()
        ..sort((a, b) => b.observedAt.compareTo(a.observedAt));

  /// Sightings across all plants, newest first.
  ///
  /// When [limit] is given, at most that many sightings are returned.
  List<Sighting> recentSightings({int? limit}) {
    if (limit != null && limit < 0) {
      throw ArgumentError.value(limit, 'limit', 'must not be negative');
    }
    final sorted = _sightings.toList()
      ..sort((a, b) => b.observedAt.compareTo(a.observedAt));
    if (limit == null || limit >= sorted.length) {
      return sorted;
    }
    return sorted.sublist(0, limit);
  }

  /// Records a preparation. A preparation of a plant that is not logged is
  /// refused, so the log never holds an orphan.
  void recordPreparation(Preparation preparation) {
    if (!_plants.containsKey(preparation.plantId)) {
      throw StateError('no plant with id ${preparation.plantId} is logged');
    }
    _preparations.add(preparation);
  }

  /// Preparations of one plant, in the order they were recorded.
  List<Preparation> preparationsOf(String plantId) =>
      _preparations.where((p) => p.plantId == plantId).toList();

  /// Plants and sightings only. Preparations have no JSON form yet.
  Map<String, dynamic> toJson() => {
    'plants': [for (final plant in _plants.values) plant.toJson()],
    'sightings': [for (final sighting in _sightings) sighting.toJson()],
  };

  /// Rebuilds a log through [addPlant] and [recordSighting], so duplicate
  /// plant ids and sightings of unknown plants are refused with the same
  /// errors as the live methods.
  factory PlantLog.fromJson(Map<String, dynamic> json) {
    final log = PlantLog();
    for (final plant in json['plants'] as List<dynamic>) {
      log.addPlant(Plant.fromJson(plant as Map<String, dynamic>));
    }
    for (final sighting in json['sightings'] as List<dynamic>) {
      log.recordSighting(Sighting.fromJson(sighting as Map<String, dynamic>));
    }
    return log;
  }

  static bool _matches(Plant plant, String needle) {
    if (needle.isEmpty) {
      return true;
    }
    if (plant.commonName.toLowerCase().contains(needle)) {
      return true;
    }
    final scientific = plant.scientificName;
    if (scientific == null) {
      return false;
    }
    return scientific.toLowerCase().contains(needle);
  }

  static int _comparePlants(Plant a, Plant b) {
    final aName = a.commonName.toLowerCase();
    final bName = b.commonName.toLowerCase();
    final byName = aName.compareTo(bName);
    if (byName != 0) {
      return byName;
    }
    return a.id.compareTo(b.id);
  }
}
