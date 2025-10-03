import 'dart:io';
import 'dart:typed_data';

/// Simplified GRIB parser for POC
/// Note: This is a minimal implementation for demonstration.
/// Production use should use a proper GRIB library.
class GribParser {
  /// Parse GRIB file and extract basic metadata
  Future<GribData?> parseFile(File file) async {
    try {
      final bytes = await file.readAsBytes();

      // Basic GRIB validation - check for GRIB header
      if (bytes.length < 4) return null;

      final header = String.fromCharCodes(bytes.sublist(0, 4));
      if (header != 'GRIB') {
        return null;
      }

      // For POC, return mock data structure
      // In production, use proper GRIB decoding library
      return GribData(
        isValid: true,
        version: bytes[7] == 1 ? 1 : 2,
        parameters: ['wind_u', 'wind_v'], // Mock parameters
        validTime: DateTime.now(),
        dataPoints: _generateMockDataPoints(),
      );
    } catch (e) {
      return null;
    }
  }

  /// Generate mock weather data points for demonstration
  List<WeatherDataPoint> _generateMockDataPoints() {
    final points = <WeatherDataPoint>[];

    // Generate a small grid of mock wind data
    // Real implementation would parse actual GRIB data
    for (double lat = 43.0; lat <= 43.5; lat += 0.1) {
      for (double lon = 5.0; lon <= 5.5; lon += 0.1) {
        points.add(
          WeatherDataPoint(
            latitude: lat,
            longitude: lon,
            windU: 5.0 + (lat - 43.0) * 2, // Mock wind U component
            windV: 3.0 + (lon - 5.0) * 2, // Mock wind V component
            pressure: 1013.0, // Mock pressure
          ),
        );
      }
    }

    return points;
  }
}

/// GRIB data model
class GribData {
  final bool isValid;
  final int version;
  final List<String> parameters;
  final DateTime? validTime;
  final List<WeatherDataPoint> dataPoints;

  GribData({
    required this.isValid,
    required this.version,
    required this.parameters,
    this.validTime,
    required this.dataPoints,
  });
}

/// Individual weather data point
class WeatherDataPoint {
  final double latitude;
  final double longitude;
  final double windU; // Wind U component (m/s)
  final double windV; // Wind V component (m/s)
  final double? pressure; // Pressure (hPa)

  WeatherDataPoint({
    required this.latitude,
    required this.longitude,
    required this.windU,
    required this.windV,
    this.pressure,
  });

  /// Calculate wind speed in m/s
  double get windSpeed => (windU * windU + windV * windV).abs();

  /// Calculate wind direction in degrees
  double get windDirection {
    var dir = (270 - (57.2958 * dart_math.atan2(windV, windU))) % 360;
    return dir;
  }

  /// Convert wind speed to knots
  double get windSpeedKnots => windSpeed * 1.94384;
}

// Import math for calculations
import 'dart:math' as dart_math;
