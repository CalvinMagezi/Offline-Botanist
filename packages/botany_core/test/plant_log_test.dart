import 'package:botany_core/botany_core.dart';
import 'package:test/test.dart';

void main() {
  Plant mint() =>
      Plant(id: 'mint', commonName: 'Mint', scientificName: 'Mentha');

  test('a plant needs an id and a common name', () {
    expect(() => Plant(id: ' ', commonName: 'Mint'), throwsArgumentError);
    expect(() => Plant(id: 'mint', commonName: '  '), throwsArgumentError);
    expect(Plant(id: 'mint', commonName: ' Mint ').commonName, 'Mint');
  });

  test('the same plant id cannot be logged twice', () {
    final log = PlantLog()..addPlant(mint());
    expect(() => log.addPlant(mint()), throwsStateError);
  });

  test('a sighting of an unlogged plant is refused', () {
    final log = PlantLog();
    final sighting = Sighting(
      plantId: 'mint',
      observedAt: DateTime(2026, 11, 1),
    );
    expect(() => log.recordSighting(sighting), throwsStateError);
  });

  test('sightings come back newest first', () {
    final log = PlantLog()..addPlant(mint());
    log
      ..recordSighting(
        Sighting(plantId: 'mint', observedAt: DateTime(2026, 1, 1)),
      )
      ..recordSighting(
        Sighting(plantId: 'mint', observedAt: DateTime(2026, 6, 1)),
      );
    expect(log.sightingsOf('mint').map((s) => s.observedAt.month), [6, 1]);
  });

  test('recentSightings returns sightings across all plants newest first', () {
    expect(PlantLog().recentSightings(), isEmpty);

    final log = PlantLog()
      ..addPlant(mint())
      ..addPlant(Plant(id: 'ginger', commonName: 'Ginger'));
    log
      ..recordSighting(
        Sighting(plantId: 'mint', observedAt: DateTime(2026, 1, 1)),
      )
      ..recordSighting(
        Sighting(plantId: 'ginger', observedAt: DateTime(2026, 6, 1)),
      )
      ..recordSighting(
        Sighting(plantId: 'mint', observedAt: DateTime(2026, 3, 1)),
      );

    final recent = log.recentSightings();
    expect(recent.map((s) => s.plantId), ['ginger', 'mint', 'mint']);
    expect(recent.map((s) => s.observedAt.month), [6, 3, 1]);
  });

  test('recentSightings respects limit and rejects negative values', () {
    final log = PlantLog()
      ..addPlant(mint())
      ..addPlant(Plant(id: 'ginger', commonName: 'Ginger'));
    log
      ..recordSighting(
        Sighting(plantId: 'mint', observedAt: DateTime(2026, 1, 1)),
      )
      ..recordSighting(
        Sighting(plantId: 'ginger', observedAt: DateTime(2026, 6, 1)),
      )
      ..recordSighting(
        Sighting(plantId: 'mint', observedAt: DateTime(2026, 3, 1)),
      );

    final topTwo = log.recentSightings(limit: 2);
    expect(topTwo.map((s) => s.observedAt.month), [6, 3]);
    expect(log.recentSightings(limit: 0), isEmpty);
    expect(log.recentSightings(limit: 10).length, 3);
    expect(() => log.recentSightings(limit: -1), throwsArgumentError);
  });

  test('a preparation needs at least one step', () {
    expect(
      () => Preparation(
        plantId: 'mint',
        method: PreparationMethod.tea,
        steps: const [],
      ),
      throwsArgumentError,
    );
    expect(
      () => Preparation(
        plantId: 'mint',
        method: PreparationMethod.tea,
        steps: const ['  '],
      ),
      throwsArgumentError,
    );
  });

  test('a preparation keeps its method, steps and cautions', () {
    final prep = Preparation(
      plantId: 'mint',
      method: PreparationMethod.infusion,
      steps: const ['Steep leaves', 'Strain'],
      cautions: const ['Avoid in pregnancy'],
    );
    expect(prep.method, PreparationMethod.infusion);
    expect(prep.steps, ['Steep leaves', 'Strain']);
    expect(prep.cautions, ['Avoid in pregnancy']);
  });

  test('a preparation of an unlogged plant is refused', () {
    final log = PlantLog();
    final prep = Preparation(
      plantId: 'mint',
      method: PreparationMethod.tea,
      steps: const ['Boil water'],
    );
    expect(() => log.recordPreparation(prep), throwsStateError);
  });

  test('preparations are stored per logged plant', () {
    final log = PlantLog()
      ..addPlant(mint())
      ..addPlant(Plant(id: 'ginger', commonName: 'Ginger'));
    log
      ..recordPreparation(
        Preparation(
          plantId: 'mint',
          method: PreparationMethod.tea,
          steps: const ['Boil water', 'Add leaves'],
        ),
      )
      ..recordPreparation(
        Preparation(
          plantId: 'ginger',
          method: PreparationMethod.decoction,
          steps: const ['Simmer root'],
        ),
      );
    final mintPreps = log.preparationsOf('mint');
    expect(mintPreps.map((p) => p.method), [PreparationMethod.tea]);
    expect(
      log.preparationsOf('ginger').single.method,
      PreparationMethod.decoction,
    );
    expect(log.preparationsOf('nettle'), isEmpty);
  });

  test('searchPlants matches common and scientific names', () {
    final log = PlantLog()
      ..addPlant(mint())
      ..addPlant(
        Plant(
          id: 'basil',
          commonName: 'Sweet Basil',
          scientificName: 'Ocimum basilicum',
        ),
      )
      ..addPlant(Plant(id: 'ginger', commonName: 'Ginger'));

    expect(log.searchPlants('basil').map((p) => p.id), ['basil']);
    expect(log.searchPlants('OCIMUM').map((p) => p.id), ['basil']);
    expect(log.searchPlants('mEnTh').map((p) => p.id), ['mint']);
    expect(log.searchPlants('ging').map((p) => p.id), ['ginger']);
    expect(log.searchPlants('nettle'), isEmpty);
  });

  test('searchPlants trims queries and returns all on empty query', () {
    final log = PlantLog()
      ..addPlant(mint())
      ..addPlant(Plant(id: 'ginger', commonName: 'Ginger'));

    expect(log.searchPlants('  mentha \t ').map((p) => p.id), ['mint']);
    expect(log.searchPlants('').map((p) => p.id), ['ginger', 'mint']);
    expect(log.searchPlants('   ').map((p) => p.id), ['ginger', 'mint']);
    expect(PlantLog().searchPlants(''), isEmpty);
  });

  test('searchPlants sorts by commonName then id', () {
    final log = PlantLog()
      ..addPlant(Plant(id: 'mint-b', commonName: 'Mint'))
      ..addPlant(Plant(id: 'aloe', commonName: 'aloe'))
      ..addPlant(Plant(id: 'mint-a', commonName: 'mint'))
      ..addPlant(Plant(id: 'basil', commonName: 'Basil'));

    final ids = log.searchPlants('').map((p) => p.id);
    expect(ids, ['aloe', 'basil', 'mint-a', 'mint-b']);
    expect(log.searchPlants('mint').map((p) => p.id), ['mint-a', 'mint-b']);
  });
}
