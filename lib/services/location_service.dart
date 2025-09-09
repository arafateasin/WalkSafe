import 'package:geolocator/geolocator.dart';
import 'package:permission_handler/permission_handler.dart';
import 'dart:async';

class LocationService {
  StreamSubscription<Position>? _locationSubscription;
  StreamController<Position>? _locationStreamController;
  // Get current location
  Future<Position?> getCurrentLocation() async {
    try {
      // Check and request location permissions
      bool hasPermission = await _handleLocationPermission();
      if (!hasPermission) {
        throw Exception('Location permission denied');
      }

      // Get current position with modern API
      Position position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 10),
        ),
      );

      return position;
    } catch (e) {
      throw Exception('Failed to get location: $e');
    }
  }

  // Get location with address
  Future<Map<String, dynamic>> getCurrentLocationWithAddress() async {
    try {
      Position? position = await getCurrentLocation();
      if (position == null) {
        throw Exception('Unable to get location');
      }

      // You can integrate with a geocoding service here to get the address
      // For now, we'll return coordinates
      String address =
          'Lat: ${position.latitude.toStringAsFixed(6)}, '
          'Lng: ${position.longitude.toStringAsFixed(6)}';

      return {
        'latitude': position.latitude,
        'longitude': position.longitude,
        'address': address,
        'accuracy': position.accuracy,
        'timestamp': position.timestamp,
      };
    } catch (e) {
      throw Exception('Failed to get location with address: $e');
    }
  }

  // Check if location services are enabled
  Future<bool> isLocationServiceEnabled() async {
    return await Geolocator.isLocationServiceEnabled();
  }

  // Get location permission status
  Future<LocationPermission> getLocationPermission() async {
    return await Geolocator.checkPermission();
  }

  // Request location permission
  Future<LocationPermission> requestLocationPermission() async {
    return await Geolocator.requestPermission();
  }

  // Handle location permission using both Geolocator and permission_handler
  Future<bool> _handleLocationPermission() async {
    // First check system location services
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      throw Exception(
        'Location services are disabled. Please enable location services.',
      );
    }

    // Check permission using permission_handler for more detailed control
    PermissionStatus permissionStatus = await Permission.location.status;

    if (permissionStatus.isDenied) {
      // Request permission using permission_handler
      permissionStatus = await Permission.location.request();

      if (permissionStatus.isDenied) {
        throw Exception('Location permission denied');
      }
    }

    if (permissionStatus.isPermanentlyDenied) {
      throw Exception(
        'Location permissions are permanently denied. Please enable them in app settings.',
      );
    }

    // Double-check with Geolocator as well
    LocationPermission geoPermission = await Geolocator.checkPermission();
    if (geoPermission == LocationPermission.denied) {
      geoPermission = await Geolocator.requestPermission();
      if (geoPermission == LocationPermission.denied) {
        throw Exception('Location permission denied by Geolocator');
      }
    }

    if (geoPermission == LocationPermission.deniedForever) {
      throw Exception(
        'Location permissions are permanently denied. Please enable them in app settings.',
      );
    }

    return true;
  }

  // Request location permission with detailed status
  Future<PermissionStatus> requestDetailedLocationPermission() async {
    return await Permission.location.request();
  }

  // Check detailed permission status
  Future<PermissionStatus> getDetailedPermissionStatus() async {
    return await Permission.location.status;
  }

  // Request always location permission (for background tracking)
  Future<PermissionStatus> requestAlwaysLocationPermission() async {
    return await Permission.locationAlways.request();
  }

  // Open app settings using permission_handler
  Future<bool> openAppSettingsViaPermissionHandler() async {
    try {
      await openAppSettings();
      return true;
    } catch (e) {
      return false;
    }
  }

  // Open location settings
  Future<void> openLocationSettings() async {
    await Geolocator.openLocationSettings();
  }

  // Open app settings
  Future<void> openAppSettings() async {
    await Geolocator.openAppSettings();
  }

  // Get distance between two points
  double getDistanceBetween({
    required double startLatitude,
    required double startLongitude,
    required double endLatitude,
    required double endLongitude,
  }) {
    return Geolocator.distanceBetween(
      startLatitude,
      startLongitude,
      endLatitude,
      endLongitude,
    );
  }

  // Listen to location changes (for real-time tracking)
  Stream<Position> getLocationStream() {
    const LocationSettings locationSettings = LocationSettings(
      accuracy: LocationAccuracy.high,
      distanceFilter: 10, // Update every 10 meters
    );

    return Geolocator.getPositionStream(locationSettings: locationSettings);
  }

  // Get readable address from coordinates (requires geocoding API)
  Future<String> getAddressFromCoordinates(
    double latitude,
    double longitude,
  ) async {
    try {
      // This would typically use a geocoding service like Google Maps API
      // For now, return a formatted coordinate string
      return 'Latitude: ${latitude.toStringAsFixed(6)}, '
          'Longitude: ${longitude.toStringAsFixed(6)}';
    } catch (e) {
      return 'Location: ${latitude.toStringAsFixed(6)}, '
          '${longitude.toStringAsFixed(6)}';
    }
  }

  // Format location for sharing
  String formatLocationForSharing({
    required double latitude,
    required double longitude,
    String? address,
  }) {
    String coordinates =
        'Location: ${latitude.toStringAsFixed(6)}, '
        '${longitude.toStringAsFixed(6)}';

    String googleMapsLink = 'https://maps.google.com/?q=$latitude,$longitude';

    if (address != null && address.isNotEmpty) {
      return 'Address: $address\n$coordinates\nView on map: $googleMapsLink';
    } else {
      return '$coordinates\nView on map: $googleMapsLink';
    }
  }

  // Check if high accuracy location is available
  Future<bool> isHighAccuracyAvailable() async {
    try {
      Position position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 5),
        ),
      );
      return position.accuracy <= 10; // Consider accurate if within 10 meters
    } catch (e) {
      return false;
    }
  }

  // 🔥 REAL-TIME LOCATION TRACKING METHODS

  // Start real-time location tracking
  Stream<Position> startLocationTracking({
    LocationAccuracy accuracy = LocationAccuracy.high,
    int distanceFilter = 5, // Update every 5 meters
    Duration interval = const Duration(seconds: 10), // Update every 10 seconds
  }) {
    if (_locationStreamController == null) {
      _locationStreamController = StreamController<Position>.broadcast();
    }

    // Get location permission first
    _handleLocationPermission().then((hasPermission) {
      if (hasPermission) {
        _locationSubscription =
            Geolocator.getPositionStream(
              locationSettings: LocationSettings(
                accuracy: accuracy,
                distanceFilter: distanceFilter,
                timeLimit: const Duration(minutes: 5),
              ),
            ).listen(
              (Position position) {
                _locationStreamController?.add(position);
              },
              onError: (error) {
                print('Location tracking error: $error');
                _locationStreamController?.addError(error);
              },
            );
      } else {
        _locationStreamController?.addError('Location permission denied');
      }
    });

    return _locationStreamController!.stream;
  }

  // Stop real-time location tracking
  Future<void> stopLocationTracking() async {
    await _locationSubscription?.cancel();
    _locationSubscription = null;
    await _locationStreamController?.close();
    _locationStreamController = null;
  }

  // Check if location tracking is active
  bool get isTrackingActive => _locationSubscription != null;

  // Get location stream for specific duration
  Stream<Position> getTimedLocationStream({
    Duration duration = const Duration(hours: 1),
    LocationAccuracy accuracy = LocationAccuracy.high,
    int distanceFilter = 5,
  }) async* {
    final stream = startLocationTracking(
      accuracy: accuracy,
      distanceFilter: distanceFilter,
    );

    final timer = Timer(duration, () {
      stopLocationTracking();
    });

    await for (final position in stream) {
      yield position;
    }

    timer.cancel();
  }

  // Dispose resources
  void dispose() {
    stopLocationTracking();
  }
}
