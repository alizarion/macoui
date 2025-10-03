import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

/// Service for handling device location
class LocationService {
  /// Check if location services are enabled and permissions granted
  Future<bool> checkPermissions() async {
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      return false;
    }

    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        return false;
      }
    }

    if (permission == LocationPermission.deniedForever) {
      return false;
    }

    return true;
  }

  /// Get current location as LatLng
  Future<LatLng?> getCurrentLocation() async {
    final hasPermission = await checkPermissions();
    if (!hasPermission) return null;

    try {
      final position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );
      return LatLng(position.latitude, position.longitude);
    } catch (e) {
      return null;
    }
  }

  /// Get current position with full details
  Future<Position?> getCurrentPosition() async {
    final hasPermission = await checkPermissions();
    if (!hasPermission) return null;

    try {
      return await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );
    } catch (e) {
      return null;
    }
  }

  /// Stream of position updates
  Stream<Position> getPositionStream() {
    return Geolocator.getPositionStream(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: 10, // Update every 10 meters
      ),
    );
  }

  /// Calculate speed in knots from m/s
  static double metersPerSecondToKnots(double metersPerSecond) {
    return metersPerSecond * 1.94384;
  }

  /// Format coordinates for display
  static String formatCoordinates(LatLng latLng) {
    final lat = latLng.latitude.toStringAsFixed(5);
    final latDir = latLng.latitude >= 0 ? 'N' : 'S';
    final lon = latLng.longitude.toStringAsFixed(5);
    final lonDir = latLng.longitude >= 0 ? 'E' : 'W';
    return '${lat.replaceFirst('-', '')}°$latDir, ${lon.replaceFirst('-', '')}°$lonDir';
  }
}
