import 'dart:io';
import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;

part 'database.g.dart';

/// Table for caching tile metadata
class TileCaches extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get z => integer()();
  IntColumn get x => integer()();
  IntColumn get y => integer()();
  TextColumn get source => text()(); // 'osm' or 'seamark'
  TextColumn get path => text()();
  DateTimeColumn get downloadedAt => dateTime()();

  @override
  List<Set<Column>> get uniqueKeys => [
        {z, x, y, source}
      ];
}

/// Table for downloaded map regions
class DownloadedRegions extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text()();
  RealColumn get northLatitude => real()();
  RealColumn get southLatitude => real()();
  RealColumn get eastLongitude => real()();
  RealColumn get westLongitude => real()();
  IntColumn get minZoom => integer()();
  IntColumn get maxZoom => integer()();
  DateTimeColumn get createdAt => dateTime()();
  RealColumn get sizeMb => real()();
  IntColumn get tileCount => integer()();
}

/// Table for GRIB files metadata
class GribFiles extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get filename => text()();
  TextColumn get path => text()();
  DateTimeColumn get importDate => dateTime()();
  DateTimeColumn get validTime => dateTime().nullable()();
  TextColumn get parameters => text().nullable()(); // JSON string of available parameters
}

@DriftDatabase(tables: [TileCaches, DownloadedRegions, GribFiles])
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(_openConnection());

  @override
  int get schemaVersion => 1;

  // Tile Cache operations
  Future<List<TileCache>> getTileCache(int z, int x, int y, String source) {
    return (select(tileCaches)
          ..where((t) =>
              t.z.equals(z) &
              t.x.equals(x) &
              t.y.equals(y) &
              t.source.equals(source)))
        .get();
  }

  Future<int> insertTileCache(TileCachesCompanion tile) {
    return into(tileCaches).insert(tile);
  }

  Future<void> deleteTileCacheByRegion(int regionId) async {
    // This would require joining with region bounds - simplified for POC
    await delete(tileCaches).go();
  }

  // Downloaded Regions operations
  Future<List<DownloadedRegion>> getAllRegions() {
    return select(downloadedRegions).get();
  }

  Future<int> insertRegion(DownloadedRegionsCompanion region) {
    return into(downloadedRegions).insert(region);
  }

  Future<void> deleteRegion(int id) {
    return (delete(downloadedRegions)..where((t) => t.id.equals(id))).go();
  }

  // GRIB Files operations
  Future<List<GribFile>> getAllGribFiles() {
    return select(gribFiles).get();
  }

  Future<int> insertGribFile(GribFilesCompanion file) {
    return into(gribFiles).insert(file);
  }

  Future<void> deleteGribFile(int id) {
    return (delete(gribFiles)..where((t) => t.id.equals(id))).go();
  }

  // Statistics
  Future<double> getTotalStorageSize() async {
    final result = await customSelect(
      'SELECT SUM(sizeMb) as total FROM downloaded_regions',
      readsFrom: {downloadedRegions},
    ).getSingle();

    return result.read<double?>('total') ?? 0.0;
  }
}

LazyDatabase _openConnection() {
  return LazyDatabase(() async {
    final dbFolder = await getApplicationDocumentsDirectory();
    final file = File(p.join(dbFolder.path, 'metadata.db'));
    return NativeDatabase(file);
  });
}
