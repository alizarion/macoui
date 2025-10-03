/// Application configuration constants
class AppConfig {
  // Tile Sources
  static const String osmTileUrl = 'https://tile.openstreetmap.org/{z}/{x}/{y}.png';
  static const String openSeaMapTileUrl = 'https://tiles.openseamap.org/seamark/{z}/{x}/{y}.png';

  // Map Configuration
  static const double minZoom = 2.0;
  static const double maxZoom = 18.0;
  static const double defaultZoom = 10.0;
  static const int targetFps = 30;

  // Performance
  static const int tileLoadTimeout = 2000; // milliseconds
  static const int maxConcurrentDownloads = 4;
  static const int memoryTileCacheSize = 200;

  // Storage
  static const String tilesDirectory = 'tiles';
  static const String osmSubDirectory = 'osm';
  static const String seamarkSubDirectory = 'seamark';
  static const String gribDirectory = 'grib';
  static const String downloadedFilesDirectory = 'downloaded_files';
  static const String databaseName = 'metadata.db';

  // Storage Limits (in MB)
  static const int warningStorageLimit = 1024; // 1GB
  static const int maxStorageLimit = 5120; // 5GB

  // Location
  static const double locationUpdateDistanceFilter = 10.0; // meters
  static const int locationUpdateInterval = 5000; // milliseconds

  // UI
  static const double markerSize = 20.0;
  static const double zoomButtonSize = 50.0;

  // Download
  static const int minDownloadZoom = 2;
  static const int maxDownloadZoom = 18;
  static const int defaultDownloadMinZoom = 8;
  static const int defaultDownloadMaxZoom = 14;

  // GRIB
  static const List<String> supportedGribExtensions = ['.grib', '.grib2', '.grb', '.grb2'];
  static const double gribOverlayOpacity = 0.6;
}
