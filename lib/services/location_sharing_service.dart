import 'package:geolocator/geolocator.dart';
import 'dart:async';
import 'location_service.dart';
import 'firestore_service.dart';
import 'notification_service.dart';

class LocationSharingService {
  final LocationService _locationService = LocationService();
  final FirestoreService _firestoreService = FirestoreService();
  final NotificationService _notificationService = NotificationService();

  // Track active sharing sessions
  final Map<String, StreamSubscription<Position>> _activeSessions = {};

  // Start live location sharing
  Future<String> startLocationSharing({
    required String sessionName,
    Duration? duration,
    List<String>? sharedWithUserIds,
  }) async {
    try {
      // Create session in Firestore
      final sessionId = await _firestoreService.startLocationSharing(
        sessionName: sessionName,
        duration: duration,
        sharedWithUserIds: sharedWithUserIds,
      );

      // Start real-time location tracking
      await _startLocationTracking(sessionId);

      // Show notification
      await _notificationService.showNotification(
        title: '📍 Location Sharing Started',
        body: 'Sharing location: $sessionName',
      );

      return sessionId;
    } catch (e) {
      throw Exception('Failed to start location sharing: $e');
    }
  }

  // Start location tracking for a session
  Future<void> _startLocationTracking(String sessionId) async {
    try {
      final locationStream = _locationService.startLocationTracking(
        accuracy: LocationAccuracy.high,
        distanceFilter: 5, // Update every 5 meters
        interval: const Duration(seconds: 10), // Update every 10 seconds
      );

      final subscription = locationStream.listen(
        (Position position) async {
          try {
            await _firestoreService.updateLocationInSession(
              sessionId: sessionId,
              latitude: position.latitude,
              longitude: position.longitude,
              accuracy: position.accuracy,
              speed: position.speed,
            );

            print(
              '📍 Location updated for session $sessionId: ${position.latitude}, ${position.longitude}',
            );
          } catch (e) {
            print('❌ Failed to update location for session $sessionId: $e');
          }
        },
        onError: (error) {
          print('❌ Location tracking error for session $sessionId: $error');
        },
      );

      _activeSessions[sessionId] = subscription;

      // Auto-stop after duration if specified
      // This will be handled by the duration parameter in startLocationSharing

      print('✅ Location tracking started for session: $sessionId');
    } catch (e) {
      print('❌ Failed to start location tracking: $e');
      throw Exception('Failed to start location tracking: $e');
    }
  }

  // Stop location sharing
  Future<void> stopLocationSharing(String sessionId) async {
    try {
      // Stop location tracking
      await _activeSessions[sessionId]?.cancel();
      _activeSessions.remove(sessionId);

      // Stop session in Firestore
      await _firestoreService.stopLocationSharing(sessionId);

      // Stop location service if no more active sessions
      if (_activeSessions.isEmpty) {
        await _locationService.stopLocationTracking();
      }

      // Show notification
      await _notificationService.showNotification(
        title: '📍 Location Sharing Stopped',
        body: 'Location sharing session ended',
      );

      print('✅ Location sharing stopped for session: $sessionId');
    } catch (e) {
      throw Exception('Failed to stop location sharing: $e');
    }
  }

  // Stop all active location sharing sessions
  Future<void> stopAllLocationSharing() async {
    try {
      final sessionIds = _activeSessions.keys.toList();

      for (String sessionId in sessionIds) {
        await stopLocationSharing(sessionId);
      }

      print('✅ All location sharing sessions stopped');
    } catch (e) {
      throw Exception('Failed to stop all location sharing: $e');
    }
  }

  // Get active sessions
  Stream<List<Map<String, dynamic>>> getActiveLocationSessions() {
    return _firestoreService.getActiveLocationSessions();
  }

  // Get sessions shared with current user
  Stream<List<Map<String, dynamic>>> getSharedWithMeSessions() {
    return _firestoreService.getSharedWithMeSessions();
  }

  // Watch a specific shared location
  Stream<Map<String, dynamic>?> watchSharedLocation(String sessionId) {
    return _firestoreService.watchSharedLocation(sessionId);
  }

  // Check if location sharing is active
  bool get isLocationSharingActive => _activeSessions.isNotEmpty;

  // Get active session count
  int get activeSessionCount => _activeSessions.length;

  // Get active session IDs
  List<String> get activeSessionIds => _activeSessions.keys.toList();

  // Quick share location for predefined duration
  Future<String> quickShareLocation({
    Duration duration = const Duration(hours: 1),
    List<String>? sharedWithUserIds,
  }) async {
    final sessionName =
        'Quick Share - ${DateTime.now().hour}:${DateTime.now().minute.toString().padLeft(2, '0')}';

    return await startLocationSharing(
      sessionName: sessionName,
      duration: duration,
      sharedWithUserIds: sharedWithUserIds,
    );
  }

  // Share location for emergency (longer duration, higher priority)
  Future<String> emergencyShareLocation({
    Duration duration = const Duration(hours: 4),
    List<String>? sharedWithUserIds,
  }) async {
    final sessionName =
        '🚨 Emergency Share - ${DateTime.now().day}/${DateTime.now().month}';

    return await startLocationSharing(
      sessionName: sessionName,
      duration: duration,
      sharedWithUserIds: sharedWithUserIds,
    );
  }

  // Dispose all resources
  void dispose() {
    stopAllLocationSharing();
  }
}
