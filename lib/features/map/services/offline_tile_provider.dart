import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;

/// Custom tile provider that checks local cache before fetching from network
class OfflineTileProvider extends TileProvider {
  final String urlTemplate;
  final String source; // 'osm' or 'seamark'

  OfflineTileProvider({
    required this.urlTemplate,
    required this.source,
  });

  @override
  ImageProvider getImage(TileCoordinates coordinates, TileLayer options) {
    return OfflineTileImageProvider(
      coordinates: coordinates,
      urlTemplate: urlTemplate,
      source: source,
    );
  }
}

class OfflineTileImageProvider extends ImageProvider<OfflineTileImageProvider> {
  final TileCoordinates coordinates;
  final String urlTemplate;
  final String source;

  const OfflineTileImageProvider({
    required this.coordinates,
    required this.urlTemplate,
    required this.source,
  });

  @override
  Future<OfflineTileImageProvider> obtainKey(ImageConfiguration configuration) {
    return SynchronousFuture<OfflineTileImageProvider>(this);
  }

  @override
  ImageStreamCompleter loadImage(OfflineTileImageProvider key, ImageDecoderCallback decode) {
    return MultiFrameImageStreamCompleter(
      codec: _loadAsync(key, decode),
      scale: 1.0,
      debugLabel: 'OfflineTile(${coordinates.z}/${coordinates.x}/${coordinates.y})',
      informationCollector: () => <DiagnosticsNode>[
        DiagnosticsProperty<ImageProvider>('Image provider', this),
        DiagnosticsProperty<OfflineTileImageProvider>('Image key', key),
      ],
    );
  }

  Future<Codec> _loadAsync(OfflineTileImageProvider key, ImageDecoderCallback decode) async {
    try {
      // Try to load from local cache first
      final localFile = await _getLocalTileFile();
      if (localFile != null && await localFile.exists()) {
        final bytes = await localFile.readAsBytes();
        final buffer = await ImmutableBuffer.fromUint8List(bytes);
        return decode(buffer);
      }

      // Fallback to network
      final url = _getTileUrl();
      final response = await http.get(Uri.parse(url)).timeout(
        const Duration(seconds: 5),
      );

      if (response.statusCode == 200) {
        final bytes = response.bodyBytes;

        // Save to cache asynchronously
        _saveTileToCache(bytes);

        final buffer = await ImmutableBuffer.fromUint8List(bytes);
        return decode(buffer);
      }

      throw Exception('Failed to load tile: ${response.statusCode}');
    } catch (e) {
      // Return a placeholder or throw
      throw Exception('Failed to load tile: $e');
    }
  }

  String _getTileUrl() {
    return urlTemplate
        .replaceAll('{z}', coordinates.z.toString())
        .replaceAll('{x}', coordinates.x.toString())
        .replaceAll('{y}', coordinates.y.toString());
  }

  Future<File?> _getLocalTileFile() async {
    try {
      final dir = await getApplicationDocumentsDirectory();
      final tilePath = p.join(
        dir.path,
        'tiles',
        source,
        coordinates.z.toString(),
        coordinates.x.toString(),
        '${coordinates.y}.png',
      );
      return File(tilePath);
    } catch (e) {
      return null;
    }
  }

  Future<void> _saveTileToCache(Uint8List bytes) async {
    try {
      final file = await _getLocalTileFile();
      if (file != null) {
        await file.create(recursive: true);
        await file.writeAsBytes(bytes);
      }
    } catch (e) {
      // Silently fail - caching is optional
    }
  }

  @override
  bool operator ==(Object other) {
    if (other.runtimeType != runtimeType) return false;
    return other is OfflineTileImageProvider &&
        other.coordinates == coordinates &&
        other.urlTemplate == urlTemplate &&
        other.source == source;
  }

  @override
  int get hashCode => Object.hash(coordinates, urlTemplate, source);
}
