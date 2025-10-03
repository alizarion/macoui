import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';
import 'package:drift/drift.dart' as drift;
import 'package:maritime_nav_poc/core/database/database.dart';
import 'package:maritime_nav_poc/core/providers/providers.dart';
import 'package:maritime_nav_poc/core/utils/tile_utils.dart';
import 'package:maritime_nav_poc/core/config/app_config.dart';
import 'package:maritime_nav_poc/features/offline/domain/tile_downloader.dart';

/// Provider for downloaded regions
final downloadedRegionsProvider = FutureProvider<List<DownloadedRegion>>((ref) async {
  final database = ref.watch(databaseProvider);
  return database.getAllRegions();
});

class OfflineManagerScreen extends ConsumerStatefulWidget {
  const OfflineManagerScreen({super.key});

  @override
  ConsumerState<OfflineManagerScreen> createState() => _OfflineManagerScreenState();
}

class _OfflineManagerScreenState extends ConsumerState<OfflineManagerScreen> {
  final TileDownloader _downloader = TileDownloader();
  bool _isDownloading = false;
  double _downloadProgress = 0.0;
  int _downloadedTiles = 0;
  int _totalTiles = 0;

  @override
  Widget build(BuildContext context) {
    final regionsAsync = ref.watch(downloadedRegionsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Offline Maps'),
      ),
      body: regionsAsync.when(
        data: (regions) => _buildRegionsList(regions),
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stack) => Center(child: Text('Error: $error')),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _isDownloading ? null : _showDownloadDialog,
        child: const Icon(Icons.add),
      ),
    );
  }

  Widget _buildRegionsList(List<DownloadedRegion> regions) {
    if (regions.isEmpty) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.cloud_download, size: 64, color: Colors.grey),
            SizedBox(height: 16),
            Text(
              'No offline regions downloaded',
              style: TextStyle(fontSize: 18, color: Colors.grey),
            ),
            SizedBox(height: 8),
            Text(
              'Tap + to download a new region',
              style: TextStyle(color: Colors.grey),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      itemCount: regions.length,
      itemBuilder: (context, index) {
        final region = regions[index];
        return Card(
          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: ListTile(
            leading: const Icon(Icons.map, size: 40),
            title: Text(region.name),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Zoom: ${region.minZoom}-${region.maxZoom}'),
                Text('Size: ${TileUtils.formatStorageSize(region.sizeMb)}'),
                Text('Tiles: ${region.tileCount}'),
              ],
            ),
            trailing: IconButton(
              icon: const Icon(Icons.delete, color: Colors.red),
              onPressed: () => _confirmDelete(region),
            ),
          ),
        );
      },
    );
  }

  void _showDownloadDialog() {
    // For POC, use predefined test region (Mediterranean Sea)
    final TextEditingController nameController = TextEditingController(
      text: 'Test Region ${DateTime.now().millisecondsSinceEpoch}',
    );

    // Example bounds: Small area near Marseille, France
    final LatLng northEast = LatLng(43.35, 5.45);
    final LatLng southWest = LatLng(43.20, 5.30);

    int minZoom = AppConfig.defaultDownloadMinZoom;
    int maxZoom = AppConfig.defaultDownloadMaxZoom;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) {
          final tileCount = TileUtils.calculateTileCount(
            northEast: northEast,
            southWest: southWest,
            minZoom: minZoom,
            maxZoom: maxZoom,
          );
          final estimatedSize = TileUtils.estimateStorageSize(tileCount);

          return AlertDialog(
            title: const Text('Download Offline Region'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(
                    controller: nameController,
                    decoration: const InputDecoration(
                      labelText: 'Region Name',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Test Region: Marseille, France',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  Text('NE: ${northEast.latitude.toStringAsFixed(2)}, ${northEast.longitude.toStringAsFixed(2)}'),
                  Text('SW: ${southWest.latitude.toStringAsFixed(2)}, ${southWest.longitude.toStringAsFixed(2)}'),
                  const SizedBox(height: 16),
                  Text('Min Zoom: $minZoom'),
                  Slider(
                    value: minZoom.toDouble(),
                    min: AppConfig.minDownloadZoom.toDouble(),
                    max: AppConfig.maxDownloadZoom.toDouble(),
                    divisions: AppConfig.maxDownloadZoom - AppConfig.minDownloadZoom,
                    label: minZoom.toString(),
                    onChanged: (value) {
                      setState(() => minZoom = value.toInt());
                    },
                  ),
                  Text('Max Zoom: $maxZoom'),
                  Slider(
                    value: maxZoom.toDouble(),
                    min: minZoom.toDouble(),
                    max: AppConfig.maxDownloadZoom.toDouble(),
                    divisions: AppConfig.maxDownloadZoom - minZoom,
                    label: maxZoom.toString(),
                    onChanged: (value) {
                      setState(() => maxZoom = value.toInt());
                    },
                  ),
                  const Divider(),
                  Text('Total tiles: ${tileCount * 2} (2 sources)'),
                  Text('Estimated size: ${TileUtils.formatStorageSize(estimatedSize)}'),
                  if (estimatedSize > AppConfig.warningStorageLimit)
                    const Text(
                      'Warning: Large download size!',
                      style: TextStyle(color: Colors.orange, fontWeight: FontWeight.bold),
                    ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: estimatedSize > AppConfig.maxStorageLimit
                    ? null
                    : () {
                        Navigator.pop(context);
                        _startDownload(
                          name: nameController.text,
                          northEast: northEast,
                          southWest: southWest,
                          minZoom: minZoom,
                          maxZoom: maxZoom,
                          tileCount: tileCount,
                          sizeMb: estimatedSize,
                        );
                      },
                child: const Text('Download'),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _startDownload({
    required String name,
    required LatLng northEast,
    required LatLng southWest,
    required int minZoom,
    required int maxZoom,
    required int tileCount,
    required double sizeMb,
  }) async {
    setState(() {
      _isDownloading = true;
      _downloadProgress = 0.0;
      _downloadedTiles = 0;
      _totalTiles = tileCount * 2;
    });

    // Show progress dialog
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) {
          return AlertDialog(
            title: const Text('Downloading...'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                LinearProgressIndicator(value: _downloadProgress),
                const SizedBox(height: 16),
                Text('$_downloadedTiles / $_totalTiles tiles'),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () {
                  _downloader.cancel();
                  Navigator.pop(context);
                  setState(() => _isDownloading = false);
                },
                child: const Text('Cancel'),
              ),
            ],
          );
        },
      ),
    );

    try {
      await _downloader.downloadRegion(
        northEast: northEast,
        southWest: southWest,
        minZoom: minZoom,
        maxZoom: maxZoom,
        onProgress: (downloaded, total) {
          if (mounted) {
            setState(() {
              _downloadedTiles = downloaded;
              _downloadProgress = downloaded / total;
            });
          }
        },
      );

      // Save region to database
      final database = ref.read(databaseProvider);
      await database.insertRegion(
        DownloadedRegionsCompanion(
          name: drift.Value(name),
          northLatitude: drift.Value(northEast.latitude),
          southLatitude: drift.Value(southWest.latitude),
          eastLongitude: drift.Value(northEast.longitude),
          westLongitude: drift.Value(southWest.longitude),
          minZoom: drift.Value(minZoom),
          maxZoom: drift.Value(maxZoom),
          createdAt: drift.Value(DateTime.now()),
          sizeMb: drift.Value(sizeMb),
          tileCount: drift.Value(tileCount * 2),
        ),
      );

      if (mounted) {
        Navigator.pop(context); // Close progress dialog
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Download completed successfully')),
        );
        ref.invalidate(downloadedRegionsProvider);
      }
    } catch (e) {
      if (mounted) {
        Navigator.pop(context); // Close progress dialog
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Download failed: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isDownloading = false);
      }
    }
  }

  void _confirmDelete(DownloadedRegion region) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Region'),
        content: Text('Are you sure you want to delete "${region.name}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(context);
              await _deleteRegion(region);
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  Future<void> _deleteRegion(DownloadedRegion region) async {
    try {
      // Delete tiles from filesystem
      await _downloader.deleteRegion(
        northEast: LatLng(region.northLatitude, region.eastLongitude),
        southWest: LatLng(region.southLatitude, region.westLongitude),
        minZoom: region.minZoom,
        maxZoom: region.maxZoom,
      );

      // Delete from database
      final database = ref.read(databaseProvider);
      await database.deleteRegion(region.id);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Region deleted successfully')),
        );
        ref.invalidate(downloadedRegionsProvider);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to delete region: $e')),
        );
      }
    }
  }

  @override
  void dispose() {
    _downloader.cancel();
    super.dispose();
  }
}
