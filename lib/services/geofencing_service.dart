import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import '../models/incident_model.dart';
import '../services/firestore_service.dart';
import '../services/notification_service.dart';

class GeofencingService {
  static final GeofencingService _instance = GeofencingService._internal();
  factory GeofencingService() => _instance;
  GeofencingService._internal();

  final FirestoreService _firestoreService = FirestoreService();
  final NotificationService _notificationService = NotificationService();

  List<GeofenceZone> _activeZones = [];
  StreamSubscription<Position>? _locationSubscription;
  Position? _lastPosition;
  bool _isMonitoring = false;

  List<GeofenceZone> get activeZones => _activeZones;
  bool get isMonitoring => _isMonitoring;

  // Initialize geofencing service
  Future<void> initialize() async {
    try {
      await _loadUserGeofences();
      await startMonitoring();
      debugPrint('Geofencing service initialized');
    } catch (e) {
      debugPrint('Error initializing geofencing service: $e');
    }
  }

  // Create a new geofence zone
  Future<bool> createGeofence({
    required String name,
    required String type,
    required double centerLat,
    required double centerLng,
    required double radius,
    bool notifyOnEnter = true,
    bool notifyOnExit = true,
    List<String> emergencyContactIds = const [],
  }) async {
    try {
      final currentUserId = _firestoreService.currentUserId ?? '';
      if (currentUserId.isEmpty) return false;

      final zoneId = DateTime.now().millisecondsSinceEpoch.toString();
      final geofence = GeofenceZone(
        id: zoneId,
        userId: currentUserId,
        name: name,
        type: type,
        centerLat: centerLat,
        centerLng: centerLng,
        radius: radius,
        notifyOnEnter: notifyOnEnter,
        notifyOnExit: notifyOnExit,
        emergencyContactIds: emergencyContactIds,
        createdAt: DateTime.now(),
      );

      await _firestoreService.addDocument(
        collection: 'geofence_zones',
        documentId: zoneId,
        data: geofence.toMap(),
      );

      _activeZones.add(geofence);
      debugPrint('Geofence created: $name');
      return true;
    } catch (e) {
      debugPrint('Error creating geofence: $e');
      return false;
    }
  }

  // Load user's geofences from Firestore
  Future<void> _loadUserGeofences() async {
    try {
      final currentUserId = _firestoreService.currentUserId ?? '';
      if (currentUserId.isEmpty) return;

      final documents = await _firestoreService.getCollectionDocuments(
        collection: 'geofence_zones',
        where: {'userId': currentUserId, 'isActive': true},
      );

      _activeZones = documents
          .map((doc) => GeofenceZone.fromMap(doc.data()))
          .toList();

      debugPrint('Loaded ${_activeZones.length} geofence zones');
    } catch (e) {
      debugPrint('Error loading geofences: $e');
    }
  }

  // Start monitoring geofences
  Future<void> startMonitoring() async {
    if (_isMonitoring) return;

    try {
      // Check location permission
      final permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        final requested = await Geolocator.requestPermission();
        if (requested == LocationPermission.denied) {
          throw Exception('Location permission denied');
        }
      }

      _isMonitoring = true;

      const locationSettings = LocationSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: 10, // Update every 10 meters
      );

      _locationSubscription =
          Geolocator.getPositionStream(
            locationSettings: locationSettings,
          ).listen(
            (Position position) {
              _handleLocationUpdate(position);
            },
            onError: (error) {
              debugPrint('Location stream error: $error');
            },
          );

      debugPrint('Geofence monitoring started');
    } catch (e) {
      debugPrint('Error starting geofence monitoring: $e');
      _isMonitoring = false;
    }
  }

  // Stop monitoring geofences
  Future<void> stopMonitoring() async {
    _isMonitoring = false;
    await _locationSubscription?.cancel();
    _locationSubscription = null;
    debugPrint('Geofence monitoring stopped');
  }

  // Handle location updates
  void _handleLocationUpdate(Position position) {
    for (final zone in _activeZones) {
      final distance = Geolocator.distanceBetween(
        position.latitude,
        position.longitude,
        zone.centerLat,
        zone.centerLng,
      );

      final isCurrentlyInside = distance <= zone.radius;
      final wasInside = _lastPosition != null
          ? _wasInsideZone(zone, _lastPosition!)
          : false;

      // Check for zone entry
      if (isCurrentlyInside && !wasInside && zone.notifyOnEnter) {
        _handleZoneEntry(zone, position);
      }

      // Check for zone exit
      if (!isCurrentlyInside && wasInside && zone.notifyOnExit) {
        _handleZoneExit(zone, position);
      }
    }

    _lastPosition = position;
  }

  // Check if position was inside zone
  bool _wasInsideZone(GeofenceZone zone, Position position) {
    final distance = Geolocator.distanceBetween(
      position.latitude,
      position.longitude,
      zone.centerLat,
      zone.centerLng,
    );
    return distance <= zone.radius;
  }

  // Handle zone entry
  Future<void> _handleZoneEntry(GeofenceZone zone, Position position) async {
    try {
      debugPrint('Entered geofence: ${zone.name}');

      // Log the event
      await _logGeofenceEvent(zone, position, 'entry');

      // Show local notification
      await _notificationService.showNotification(
        id: 300 + zone.id.hashCode % 100,
        title:
            'Entered ${zone.type == 'safe_zone' ? 'Safe' : zone.type.replaceAll('_', ' ').toUpperCase()} Zone',
        body: 'You have entered ${zone.name}',
      );

      // Notify emergency contacts if configured
      if (zone.emergencyContactIds.isNotEmpty) {
        await _notifyEmergencyContacts(zone, position, 'entered');
      }

      // Handle specific zone types
      if (zone.type == 'danger_zone') {
        await _handleDangerZoneEntry(zone, position);
      } else if (zone.type == 'safe_zone') {
        await _handleSafeZoneEntry(zone, position);
      }
    } catch (e) {
      debugPrint('Error handling zone entry: $e');
    }
  }

  // Handle zone exit
  Future<void> _handleZoneExit(GeofenceZone zone, Position position) async {
    try {
      debugPrint('Exited geofence: ${zone.name}');

      // Log the event
      await _logGeofenceEvent(zone, position, 'exit');

      // Show local notification
      await _notificationService.showNotification(
        id: 400 + zone.id.hashCode % 100,
        title:
            'Left ${zone.type == 'safe_zone' ? 'Safe' : zone.type.replaceAll('_', ' ').toUpperCase()} Zone',
        body: 'You have left ${zone.name}',
      );

      // Notify emergency contacts if configured
      if (zone.emergencyContactIds.isNotEmpty) {
        await _notifyEmergencyContacts(zone, position, 'left');
      }

      // Handle specific zone types
      if (zone.type == 'safe_zone') {
        await _handleSafeZoneExit(zone, position);
      }
    } catch (e) {
      debugPrint('Error handling zone exit: $e');
    }
  }

  // Handle entering a danger zone
  Future<void> _handleDangerZoneEntry(
    GeofenceZone zone,
    Position position,
  ) async {
    // Show urgent notification
    await _notificationService.showNotification(
      id: 500,
      title: '⚠️ DANGER ZONE ALERT',
      body:
          'You have entered a potentially unsafe area: ${zone.name}. Stay alert!',
    );

    // Could trigger additional safety measures here
    // Like starting location tracking, preparing quick SOS, etc.
  }

  // Handle entering a safe zone
  Future<void> _handleSafeZoneEntry(
    GeofenceZone zone,
    Position position,
  ) async {
    // Show comforting notification
    await _notificationService.showNotification(
      id: 501,
      title: '✅ Safe Zone',
      body: 'You are now in a safe area: ${zone.name}',
    );
  }

  // Handle leaving a safe zone
  Future<void> _handleSafeZoneExit(GeofenceZone zone, Position position) async {
    // Show reminder notification
    await _notificationService.showNotification(
      id: 502,
      title: 'Leaving Safe Zone',
      body: 'You have left ${zone.name}. Stay safe and alert!',
    );
  }

  // Log geofence event
  Future<void> _logGeofenceEvent(
    GeofenceZone zone,
    Position position,
    String eventType,
  ) async {
    try {
      final eventId = DateTime.now().millisecondsSinceEpoch.toString();
      await _firestoreService.addDocument(
        collection: 'geofence_events',
        documentId: eventId,
        data: {
          'id': eventId,
          'userId': _firestoreService.currentUserId,
          'zoneId': zone.id,
          'zoneName': zone.name,
          'zoneType': zone.type,
          'eventType': eventType, // 'entry' or 'exit'
          'latitude': position.latitude,
          'longitude': position.longitude,
          'timestamp': DateTime.now().toIso8601String(),
        },
      );
    } catch (e) {
      debugPrint('Error logging geofence event: $e');
    }
  }

  // Notify emergency contacts
  Future<void> _notifyEmergencyContacts(
    GeofenceZone zone,
    Position position,
    String action,
  ) async {
    try {
      final userData = await _firestoreService.getUserData(
        _firestoreService.currentUserId!,
      );
      final userName = userData?.name ?? 'Someone';

      final message =
          'Geofence Alert: $userName has $action ${zone.name} (${zone.type}) '
          'at ${DateTime.now().toString().substring(11, 16)}';

      for (final contactId in zone.emergencyContactIds) {
        final notificationId =
            '${zone.id}_${contactId}_${action}_${DateTime.now().millisecondsSinceEpoch}';
        await _firestoreService.addDocument(
          collection: 'notifications',
          documentId: notificationId,
          data: {
            'userId': contactId,
            'title': 'Geofence Alert',
            'body': message,
            'type': 'geofence_alert',
            'zoneId': zone.id,
            'latitude': position.latitude,
            'longitude': position.longitude,
            'createdAt': DateTime.now().toIso8601String(),
            'isRead': false,
          },
        );
      }
    } catch (e) {
      debugPrint('Error notifying emergency contacts: $e');
    }
  }

  // Update geofence zone
  Future<bool> updateGeofence(
    String zoneId,
    Map<String, dynamic> updates,
  ) async {
    try {
      await _firestoreService.updateDocument(
        collection: 'geofence_zones',
        documentId: zoneId,
        data: updates,
      );

      // Update local cache
      final index = _activeZones.indexWhere((zone) => zone.id == zoneId);
      if (index != -1) {
        await _loadUserGeofences(); // Reload to get updated data
      }

      return true;
    } catch (e) {
      debugPrint('Error updating geofence: $e');
      return false;
    }
  }

  // Delete geofence zone
  Future<bool> deleteGeofence(String zoneId) async {
    try {
      await _firestoreService.updateDocument(
        collection: 'geofence_zones',
        documentId: zoneId,
        data: {'isActive': false},
      );

      // Remove from local cache
      _activeZones.removeWhere((zone) => zone.id == zoneId);

      return true;
    } catch (e) {
      debugPrint('Error deleting geofence: $e');
      return false;
    }
  }

  // Get geofence history
  Future<List<Map<String, dynamic>>> getGeofenceHistory({
    int limit = 50,
  }) async {
    try {
      final currentUserId = _firestoreService.currentUserId ?? '';
      if (currentUserId.isEmpty) return [];

      final documents = await _firestoreService.getCollectionDocuments(
        collection: 'geofence_events',
        where: {'userId': currentUserId},
        orderBy: 'timestamp',
        descending: true,
        limit: limit,
      );

      return documents.map((doc) => doc.data()).toList();
    } catch (e) {
      debugPrint('Error getting geofence history: $e');
      return [];
    }
  }

  // Check if position is inside any geofence
  GeofenceZone? getCurrentGeofence(double latitude, double longitude) {
    for (final zone in _activeZones) {
      final distance = Geolocator.distanceBetween(
        latitude,
        longitude,
        zone.centerLat,
        zone.centerLng,
      );

      if (distance <= zone.radius) {
        return zone;
      }
    }
    return null;
  }

  // Dispose resources
  Future<void> dispose() async {
    await stopMonitoring();
    _activeZones.clear();
  }
}
