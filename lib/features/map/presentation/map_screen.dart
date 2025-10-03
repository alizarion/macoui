import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';
import 'package:geolocator/geolocator.dart';
import 'package:maritime_nav_poc/core/config/app_config.dart';
import 'package:maritime_nav_poc/features/map/domain/location_service.dart';
import 'package:maritime_nav_poc/features/map/services/offline_tile_provider.dart';
import 'package:maritime_nav_poc/features/offline/presentation/offline_manager_screen.dart';
import 'package:maritime_nav_poc/features/grib/presentation/grib_import_screen.dart';

/// Map screen state provider
final mapControllerProvider = Provider<MapController>((ref) => MapController());

final currentLocationProvider = StateProvider<LatLng?>((ref) => null);

final currentPositionProvider = StateProvider<Position?>((ref) => null);

class MapScreen extends ConsumerStatefulWidget {
  const MapScreen({super.key});

  @override
  ConsumerState<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends ConsumerState<MapScreen> {
  final LocationService _locationService = LocationService();
  LatLng _centerPosition = LatLng(48.8566, 2.3522); // Default: Paris

  @override
  void initState() {
    super.initState();
    _initializeLocation();
  }

  Future<void> _initializeLocation() async {
    final location = await _locationService.getCurrentLocation();
    if (location != null && mounted) {
      setState(() {
        _centerPosition = location;
      });
      ref.read(currentLocationProvider.notifier).state = location;
      ref.read(mapControllerProvider).move(location, AppConfig.defaultZoom);
    }

    // Listen to position updates
    _locationService.getPositionStream().listen((position) {
      final latLng = LatLng(position.latitude, position.longitude);
      ref.read(currentLocationProvider.notifier).state = latLng;
      ref.read(currentPositionProvider.notifier).state = position;
    });
  }

  Future<void> _centerOnLocation() async {
    final location = await _locationService.getCurrentLocation();
    if (location != null) {
      ref.read(mapControllerProvider).move(location, AppConfig.defaultZoom);
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Unable to get current location')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentLocation = ref.watch(currentLocationProvider);
    final currentPosition = ref.watch(currentPositionProvider);
    final mapController = ref.watch(mapControllerProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Marine Nav POC'),
        actions: [
          IconButton(
            icon: const Icon(Icons.my_location),
            onPressed: _centerOnLocation,
            tooltip: 'Center on my location',
          ),
        ],
      ),
      drawer: _buildDrawer(context),
      body: Stack(
        children: [
          FlutterMap(
            mapController: mapController,
            options: MapOptions(
              initialCenter: _centerPosition,
              initialZoom: AppConfig.defaultZoom,
              minZoom: AppConfig.minZoom,
              maxZoom: AppConfig.maxZoom,
              interactionOptions: const InteractionOptions(
                flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
              ),
            ),
            children: [
              // Base OSM layer
              TileLayer(
                urlTemplate: AppConfig.osmTileUrl,
                tileProvider: OfflineTileProvider(
                  urlTemplate: AppConfig.osmTileUrl,
                  source: 'osm',
                ),
                maxZoom: AppConfig.maxZoom,
                userAgentPackageName: 'com.maritime.nav.poc',
              ),
              // OpenSeaMap overlay
              TileLayer(
                urlTemplate: AppConfig.openSeaMapTileUrl,
                tileProvider: OfflineTileProvider(
                  urlTemplate: AppConfig.openSeaMapTileUrl,
                  source: 'seamark',
                ),
                maxZoom: AppConfig.maxZoom,
                backgroundColor: Colors.transparent,
                userAgentPackageName: 'com.maritime.nav.poc',
              ),
              // Current position marker
              if (currentLocation != null)
                MarkerLayer(
                  markers: [
                    Marker(
                      point: currentLocation,
                      width: 40,
                      height: 40,
                      child: const Icon(
                        Icons.navigation,
                        color: Colors.blue,
                        size: 40,
                      ),
                    ),
                  ],
                ),
            ],
          ),
          // Coordinates display at top
          Positioned(
            top: 16,
            left: 16,
            right: 16,
            child: _buildCoordinatesCard(currentLocation),
          ),
          // Position info at bottom
          if (currentPosition != null)
            Positioned(
              bottom: 16,
              left: 16,
              right: 16,
              child: _buildPositionInfoCard(currentPosition),
            ),
        ],
      ),
    );
  }

  Widget _buildCoordinatesCard(LatLng? location) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Text(
          location != null
              ? LocationService.formatCoordinates(location)
              : 'Waiting for GPS...',
          style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                fontWeight: FontWeight.bold,
              ),
          textAlign: TextAlign.center,
        ),
      ),
    );
  }

  Widget _buildPositionInfoCard(Position position) {
    final speedKnots = LocationService.metersPerSecondToKnots(position.speed);
    final heading = position.heading;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _buildInfoItem('Speed', '${speedKnots.toStringAsFixed(1)} kn'),
            _buildInfoItem('Heading', '${heading.toStringAsFixed(0)}°'),
            _buildInfoItem('Altitude', '${position.altitude.toStringAsFixed(0)} m'),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoItem(String label, String value) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: Theme.of(context).textTheme.bodySmall,
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                fontWeight: FontWeight.bold,
              ),
        ),
      ],
    );
  }

  Widget _buildDrawer(BuildContext context) {
    return Drawer(
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          DrawerHeader(
            decoration: BoxDecoration(
              color: Theme.of(context).primaryColor,
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Icon(Icons.anchor, size: 48, color: Colors.white),
                SizedBox(height: 8),
                Text(
                  'Marine Nav POC',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
          ListTile(
            leading: const Icon(Icons.map),
            title: const Text('Map'),
            selected: true,
            onTap: () => Navigator.pop(context),
          ),
          ListTile(
            leading: const Icon(Icons.download),
            title: const Text('Offline Maps'),
            onTap: () {
              Navigator.pop(context);
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const OfflineManagerScreen(),
                ),
              );
            },
          ),
          ListTile(
            leading: const Icon(Icons.cloud),
            title: const Text('Import GRIB'),
            onTap: () {
              Navigator.pop(context);
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const GribImportScreen(),
                ),
              );
            },
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.settings),
            title: const Text('Settings'),
            onTap: () {
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Settings - Coming soon')),
              );
            },
          ),
          ListTile(
            leading: const Icon(Icons.info),
            title: const Text('About'),
            onTap: () {
              Navigator.pop(context);
              _showAboutDialog(context);
            },
          ),
        ],
      ),
    );
  }

  void _showAboutDialog(BuildContext context) {
    showAboutDialog(
      context: context,
      applicationName: 'Marine Nav POC',
      applicationVersion: '1.0.0',
      applicationIcon: const Icon(Icons.anchor, size: 48),
      children: const [
        Text('A proof of concept for a professional maritime navigation app.'),
        SizedBox(height: 8),
        Text('Features:'),
        Text('• Offline maps with OpenSeaMap'),
        Text('• GRIB weather visualization'),
        Text('• GPS tracking'),
      ],
    );
  }
}
