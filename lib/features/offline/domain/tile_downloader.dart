import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;
import 'package:latlong2/latlong.dart';
import 'package:maritime_nav_poc/core/utils/tile_utils.dart';
import 'package:maritime_nav_poc/core/config/app_config.dart';

/// Download progress callback
typedef ProgressCallback = void Function(int downloaded, int total);

/// Service for downloading map tiles for offline use
class TileDownloader {
  bool _isCancelled = false;

  /// Download tiles for a specific region
  Future<void> downloadRegion({
    required LatLng northEast,
    required LatLng southWest,
    required int minZoom,
    required int maxZoom,
    required ProgressCallback onProgress,
  }) async {
    _isCancelled = false;
    int totalDownloaded = 0;

    // Calculate total tiles
    final totalTiles = TileUtils.calculateTileCount(
      northEast: northEast,
      southWest: southWest,
      minZoom: minZoom,
      maxZoom: maxZoom,
    );

    // Download for each zoom level
    for (int zoom = minZoom; zoom <= maxZoom; zoom++) {
      if (_isCancelled) break;

      final tiles = TileUtils.getTilesInBounds(
        northEast: northEast,
        southWest: southWest,
        zoom: zoom,
      );

      // Download tiles in batches
      for (var tile in tiles) {
        if (_isCancelled) break;

        await _downloadTile(tile, 'osm', AppConfig.osmTileUrl);
        await _downloadTile(tile, 'seamark', AppConfig.openSeaMapTileUrl);

        totalDownloaded += 2; // 2 sources per tile
        onProgress(totalDownloaded, totalTiles * 2);

        // Small delay to avoid overwhelming the server
        await Future.delayed(const Duration(milliseconds: 100));
      }
    }
  }

  /// Download a single tile
  Future<bool> _downloadTile(
    TileCoordinate tile,
    String source,
    String urlTemplate,
  ) async {
    try {
      final url = urlTemplate
          .replaceAll('{z}', tile.z.toString())
          .replaceAll('{x}', tile.x.toString())
          .replaceAll('{y}', tile.y.toString());

      final response = await http.get(Uri.parse(url)).timeout(
        const Duration(seconds: 10),
      );

      if (response.statusCode == 200) {
        await _saveTileToFile(tile, source, response.bodyBytes);
        return true;
      }

      return false;
    } catch (e) {
      // Silently fail individual tiles
      return false;
    }
  }

  /// Save tile data to file system
  Future<void> _saveTileToFile(
    TileCoordinate tile,
    String source,
    List<int> bytes,
  ) async {
    final dir = await getApplicationDocumentsDirectory();
    final tilePath = p.join(
      dir.path,
      'tiles',
      source,
      tile.z.toString(),
      tile.x.toString(),
      '${tile.y}.png',
    );

    final file = File(tilePath);
    await file.create(recursive: true);
    await file.writeAsBytes(bytes);
  }

  /// Cancel ongoing download
  void cancel() {
    _isCancelled = true;
  }

  /// Delete all tiles for a specific region
  Future<void> deleteRegion({
    required LatLng northEast,
    required LatLng southWest,
    required int minZoom,
    required int maxZoom,
  }) async {
    for (int zoom = minZoom; zoom <= maxZoom; zoom++) {
      final tiles = TileUtils.getTilesInBounds(
        northEast: northEast,
        southWest: southWest,
        zoom: zoom,
      );

      for (var tile in tiles) {
        await _deleteTile(tile, 'osm');
        await _deleteTile(tile, 'seamark');
      }
    }
  }

  /// Delete a single tile file
  Future<void> _deleteTile(TileCoordinate tile, String source) async {
    try {
      final dir = await getApplicationDocumentsDirectory();
      final tilePath = p.join(
        dir.path,
        'tiles',
        source,
        tile.z.toString(),
        tile.x.toString(),
        '${tile.y}.png',
      );

      final file = File(tilePath);
      if (await file.exists()) {
        await file.delete();
      }
    } catch (e) {
      // Silently fail
    }
  }
}
