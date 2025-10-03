import 'dart:math';
import 'package:latlong2/latlong.dart';

/// Utility functions for tile calculations
class TileUtils {
  /// Calculate the number of tiles needed for a given bounds and zoom levels
  static int calculateTileCount({
    required LatLng northEast,
    required LatLng southWest,
    required int minZoom,
    required int maxZoom,
  }) {
    int totalTiles = 0;

    for (int zoom = minZoom; zoom <= maxZoom; zoom++) {
      final neTile = _latLngToTile(northEast, zoom);
      final swTile = _latLngToTile(southWest, zoom);

      final minX = min(neTile.x, swTile.x);
      final maxX = max(neTile.x, swTile.x);
      final minY = min(neTile.y, swTile.y);
      final maxY = max(neTile.y, swTile.y);

      final tilesInZoom = (maxX - minX + 1) * (maxY - minY + 1);
      totalTiles += tilesInZoom;
    }

    return totalTiles;
  }

  /// Estimate storage size in MB for a given tile count
  /// Average tile size is approximately 15-20KB
  static double estimateStorageSize(int tileCount, {int sourcesCount = 2}) {
    const double avgTileSizeKb = 17.5;
    final double totalSizeKb = tileCount * avgTileSizeKb * sourcesCount;
    return totalSizeKb / 1024; // Convert to MB
  }

  /// Convert LatLng to tile coordinates at a specific zoom level
  static TileCoordinate _latLngToTile(LatLng latLng, int zoom) {
    final n = pow(2, zoom);
    final x = ((latLng.longitude + 180) / 360 * n).floor();
    final latRad = latLng.latitude * pi / 180;
    final y = ((1 - log(tan(latRad) + 1 / cos(latRad)) / pi) / 2 * n).floor();
    return TileCoordinate(x: x, y: y, z: zoom);
  }

  /// Convert tile coordinates to LatLng (top-left corner of tile)
  static LatLng tileToLatLng(int x, int y, int zoom) {
    final n = pow(2, zoom);
    final lon = x / n * 360 - 180;
    final latRad = atan(sinh(pi * (1 - 2 * y / n)));
    final lat = latRad * 180 / pi;
    return LatLng(lat, lon);
  }

  /// Get all tile coordinates within bounds for a specific zoom level
  static List<TileCoordinate> getTilesInBounds({
    required LatLng northEast,
    required LatLng southWest,
    required int zoom,
  }) {
    final neTile = _latLngToTile(northEast, zoom);
    final swTile = _latLngToTile(southWest, zoom);

    final minX = min(neTile.x, swTile.x);
    final maxX = max(neTile.x, swTile.x);
    final minY = min(neTile.y, swTile.y);
    final maxY = max(neTile.y, swTile.y);

    final tiles = <TileCoordinate>[];
    for (int x = minX; x <= maxX; x++) {
      for (int y = minY; y <= maxY; y++) {
        tiles.add(TileCoordinate(x: x, y: y, z: zoom));
      }
    }

    return tiles;
  }

  /// Format storage size for display
  static String formatStorageSize(double sizeInMb) {
    if (sizeInMb < 1) {
      return '${(sizeInMb * 1024).toStringAsFixed(1)} KB';
    } else if (sizeInMb < 1024) {
      return '${sizeInMb.toStringAsFixed(1)} MB';
    } else {
      return '${(sizeInMb / 1024).toStringAsFixed(2)} GB';
    }
  }
}

/// Represents tile coordinates
class TileCoordinate {
  final int x;
  final int y;
  final int z;

  const TileCoordinate({
    required this.x,
    required this.y,
    required this.z,
  });

  @override
  String toString() => 'Tile($z/$x/$y)';

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is TileCoordinate &&
          runtimeType == other.runtimeType &&
          x == other.x &&
          y == other.y &&
          z == other.z;

  @override
  int get hashCode => x.hashCode ^ y.hashCode ^ z.hashCode;
}
