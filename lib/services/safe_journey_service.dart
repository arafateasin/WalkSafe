import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import '../models/safe_journey_model.dart';
import '../services/firestore_service.dart';
import '../services/notification_service.dart';

class SafeJourneyService {
  static final SafeJourneyService _instance = SafeJourneyService._internal();
  factory SafeJourneyService() => _instance;
  SafeJourneyService._internal();

  final FirestoreService _firestoreService = FirestoreService();
  final NotificationService _notificationService = NotificationService();

  SafeJourney? _currentJourney;
  Timer? _journeyMonitorTimer;
  StreamSubscription<Position>? _locationSubscription;
  bool _isMonitoring = false;

  SafeJourney? get currentJourney => _currentJourney;
  bool get isMonitoring => _isMonitoring;

  // Start a safe journey
  Future<bool> startSafeJourney({
    required String destination,
    required double destinationLat,
    required double destinationLng,
    required DateTime expectedArrivalTime,
    required List<String> emergencyContactIds,
    String? notes,
  }) async {
    try {
      // Check location permission
      final permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        final requested = await Geolocator.requestPermission();
        if (requested == LocationPermission.denied) {
          throw Exception('Location permission denied');
        }
      }

      // Stop any existing journey
      if (_currentJourney != null) {
        await stopSafeJourney();
      }

      // Create new journey
      final journeyId = DateTime.now().millisecondsSinceEpoch.toString();
      _currentJourney = SafeJourney(
        id: journeyId,
        userId: _firestoreService.currentUserId ?? '',
        destination: destination,
        destinationLat: destinationLat,
        destinationLng: destinationLng,
        startTime: DateTime.now(),
        expectedArrivalTime: expectedArrivalTime,
        emergencyContactIds: emergencyContactIds,
        notes: notes,
        createdAt: DateTime.now(),
      );

      // Save to Firestore
      await _firestoreService.addDocument(
        collection: 'safe_journeys',
        documentId: journeyId,
        data: _currentJourney!.toMap(),
      );

      // Start monitoring
      await _startJourneyMonitoring();

      // Schedule arrival check
      _scheduleArrivalCheck();

      // Notify emergency contacts
      await _notifyJourneyStart();

      debugPrint('Safe journey started: ${_currentJourney!.destination}');
      return true;
    } catch (e) {
      debugPrint('Error starting safe journey: $e');
      return false;
    }
  }

  // Complete the journey safely
  Future<bool> completeSafeJourney() async {
    try {
      if (_currentJourney == null) return false;

      // Update journey as completed
      final updatedJourney = _currentJourney!.copyWith(
        isActive: false,
        isCompleted: true,
        actualArrivalTime: DateTime.now(),
      );

      // Save to Firestore
      await _firestoreService.updateDocument(
        collection: 'safe_journeys',
        documentId: _currentJourney!.id,
        data: updatedJourney.toMap(),
      );

      // Stop monitoring
      await _stopJourneyMonitoring();

      // Notify emergency contacts
      await _notifyJourneyComplete();

      _currentJourney = null;

      debugPrint('Safe journey completed successfully');
      return true;
    } catch (e) {
      debugPrint('Error completing safe journey: $e');
      return false;
    }
  }

  // Stop/cancel the journey
  Future<bool> stopSafeJourney() async {
    try {
      if (_currentJourney == null) return true;

      // Update journey as stopped
      final updatedJourney = _currentJourney!.copyWith(
        isActive: false,
        isCompleted: false,
        actualArrivalTime: DateTime.now(),
      );

      // Save to Firestore
      await _firestoreService.updateDocument(
        collection: 'safe_journeys',
        documentId: _currentJourney!.id,
        data: updatedJourney.toMap(),
      );

      // Stop monitoring
      await _stopJourneyMonitoring();

      _currentJourney = null;

      debugPrint('Safe journey stopped');
      return true;
    } catch (e) {
      debugPrint('Error stopping safe journey: $e');
      return false;
    }
  }

  // Start monitoring the journey
  Future<void> _startJourneyMonitoring() async {
    if (_currentJourney == null || _isMonitoring) return;

    _isMonitoring = true;

    // Monitor location changes
    const locationSettings = LocationSettings(
      accuracy: LocationAccuracy.high,
      distanceFilter: 50, // Update every 50 meters
    );

    _locationSubscription =
        Geolocator.getPositionStream(locationSettings: locationSettings).listen(
          (Position position) {
            _updateJourneyLocation(position);
          },
          onError: (error) {
            debugPrint('Location stream error: $error');
          },
        );

    // Regular check timer (every 2 minutes)
    _journeyMonitorTimer = Timer.periodic(
      const Duration(minutes: 2),
      (timer) => _performSafetyCheck(),
    );
  }

  // Stop monitoring
  Future<void> _stopJourneyMonitoring() async {
    _isMonitoring = false;
    _journeyMonitorTimer?.cancel();
    _journeyMonitorTimer = null;
    await _locationSubscription?.cancel();
    _locationSubscription = null;
  }

  // Update journey location
  Future<void> _updateJourneyLocation(Position position) async {
    if (_currentJourney == null) return;

    try {
      // Calculate distance to destination
      final distanceToDestination = Geolocator.distanceBetween(
        position.latitude,
        position.longitude,
        _currentJourney!.destinationLat,
        _currentJourney!.destinationLng,
      );

      // Check if arrived (within 100 meters)
      if (distanceToDestination <= 100) {
        await completeSafeJourney();
        return;
      }

      // Update current location in Firestore
      await _firestoreService.updateDocument(
        collection: 'safe_journeys',
        documentId: _currentJourney!.id,
        data: {
          'currentLat': position.latitude,
          'currentLng': position.longitude,
          'lastLocationUpdate': DateTime.now().toIso8601String(),
          'distanceToDestination': distanceToDestination,
        },
      );
    } catch (e) {
      debugPrint('Error updating journey location: $e');
    }
  }

  // Perform safety check
  Future<void> _performSafetyCheck() async {
    if (_currentJourney == null) return;

    try {
      final now = DateTime.now();
      final timeUntilExpected = _currentJourney!.expectedArrivalTime.difference(
        now,
      );

      // Check if journey is taking too long
      if (timeUntilExpected.isNegative) {
        final overdue = now.difference(_currentJourney!.expectedArrivalTime);

        if (overdue.inMinutes >= 15) {
          // Send overdue alert
          await _sendOverdueAlert(overdue);
        }
      }

      // Check for unusual stops (no movement for 10+ minutes)
      // This would require tracking last movement time
    } catch (e) {
      debugPrint('Error performing safety check: $e');
    }
  }

  // Schedule arrival check
  void _scheduleArrivalCheck() {
    if (_currentJourney == null) return;

    final delayDuration = _currentJourney!.expectedArrivalTime
        .add(const Duration(minutes: 15))
        .difference(DateTime.now());

    if (delayDuration.isNegative) return;

    Timer(delayDuration, () async {
      if (_currentJourney != null && _currentJourney!.isActive) {
        await _sendOverdueAlert(const Duration(minutes: 15));
      }
    });
  }

  // Notify emergency contacts about journey start
  Future<void> _notifyJourneyStart() async {
    if (_currentJourney == null) return;

    try {
      // Get user data for name
      final userData = await _firestoreService.getUserData(
        _firestoreService.currentUserId!,
      );
      final userName = userData?.name ?? 'Someone';

      final message =
          'Safe Journey Alert: $userName has started a journey to ${_currentJourney!.destination}. '
          'Expected arrival: ${_formatTime(_currentJourney!.expectedArrivalTime)}. '
          'You will be notified when they arrive safely.';

      // Store notifications in Firestore for emergency contacts
      for (final contactId in _currentJourney!.emergencyContactIds) {
        final notificationId = '${_currentJourney!.id}_${contactId}_start';
        await _firestoreService.addDocument(
          collection: 'notifications',
          documentId: notificationId,
          data: {
            'userId': contactId,
            'title': 'Safe Journey Started',
            'body': message,
            'type': 'safe_journey_start',
            'journeyId': _currentJourney!.id,
            'createdAt': DateTime.now().toIso8601String(),
            'isRead': false,
          },
        );
      }

      // Show local notification to current user
      await _notificationService.showNotification(
        id: 100,
        title: 'Safe Journey Started',
        body: 'Your emergency contacts have been notified about your journey.',
      );
    } catch (e) {
      debugPrint('Error notifying journey start: $e');
    }
  }

  // Notify emergency contacts about journey completion
  Future<void> _notifyJourneyComplete() async {
    if (_currentJourney == null) return;

    try {
      // Get user data for name
      final userData = await _firestoreService.getUserData(
        _firestoreService.currentUserId!,
      );
      final userName = userData?.name ?? 'Someone';

      final message =
          '$userName has arrived safely at ${_currentJourney!.destination}!';

      // Store notifications in Firestore for emergency contacts
      for (final contactId in _currentJourney!.emergencyContactIds) {
        final notificationId = '${_currentJourney!.id}_${contactId}_complete';
        await _firestoreService.addDocument(
          collection: 'notifications',
          documentId: notificationId,
          data: {
            'userId': contactId,
            'title': 'Safe Arrival Confirmed',
            'body': message,
            'type': 'safe_journey_complete',
            'journeyId': _currentJourney!.id,
            'createdAt': DateTime.now().toIso8601String(),
            'isRead': false,
          },
        );
      }

      // Show local notification to current user
      await _notificationService.showNotification(
        id: 101,
        title: 'Journey Completed',
        body:
            'Your emergency contacts have been notified of your safe arrival.',
      );
    } catch (e) {
      debugPrint('Error notifying journey completion: $e');
    }
  }

  // Send overdue alert
  Future<void> _sendOverdueAlert(Duration overdueDuration) async {
    if (_currentJourney == null) return;

    try {
      // Get user data for name
      final userData = await _firestoreService.getUserData(
        _firestoreService.currentUserId!,
      );
      final userName = userData?.name ?? 'Someone';

      final message =
          '⚠️ SAFETY ALERT: $userName is ${overdueDuration.inMinutes} minutes overdue '
          'for their expected arrival at ${_currentJourney!.destination}. '
          'They were expected at ${_formatTime(_currentJourney!.expectedArrivalTime)}. '
          'Please check on them.';

      // Store urgent notifications in Firestore for emergency contacts
      for (final contactId in _currentJourney!.emergencyContactIds) {
        final notificationId =
            '${_currentJourney!.id}_${contactId}_overdue_${DateTime.now().millisecondsSinceEpoch}';
        await _firestoreService.addDocument(
          collection: 'notifications',
          documentId: notificationId,
          data: {
            'userId': contactId,
            'title': 'SAFETY ALERT - Overdue Arrival',
            'body': message,
            'type': 'safe_journey_overdue',
            'journeyId': _currentJourney!.id,
            'createdAt': DateTime.now().toIso8601String(),
            'isRead': false,
            'isUrgent': true,
          },
        );
      }

      // Also send local notification to user
      await _notificationService.showNotification(
        id: 999,
        title: 'Journey Overdue',
        body:
            'You are overdue for your expected arrival. Please confirm your safety.',
      );
    } catch (e) {
      debugPrint('Error sending overdue alert: $e');
    }
  }

  // Get journey history
  Future<List<SafeJourney>> getJourneyHistory({int limit = 20}) async {
    try {
      final documents = await _firestoreService.getCollectionDocuments(
        collection: 'safe_journeys',
        where: {'userId': _firestoreService.currentUserId},
        orderBy: 'createdAt',
        descending: true,
        limit: limit,
      );

      return documents.map((doc) => SafeJourney.fromMap(doc.data())).toList();
    } catch (e) {
      debugPrint('Error getting journey history: $e');
      return [];
    }
  }

  // Calculate estimated travel time using simple distance/speed
  Duration calculateEstimatedTravelTime(
    double distanceMeters, {
    String mode = 'walking',
  }) {
    // Average speeds in km/h
    const speeds = {
      'walking': 5.0,
      'cycling': 15.0,
      'driving': 40.0,
      'public_transport': 25.0,
    };

    final speed = speeds[mode] ?? speeds['walking']!;
    final distanceKm = distanceMeters / 1000;
    final timeHours = distanceKm / speed;

    // Add 20% buffer for safety
    final bufferedTimeHours = timeHours * 1.2;

    return Duration(minutes: (bufferedTimeHours * 60).round());
  }

  // Helper method to format time
  String _formatTime(DateTime dateTime) {
    return '${dateTime.hour.toString().padLeft(2, '0')}:${dateTime.minute.toString().padLeft(2, '0')}';
  }

  // Dispose resources
  Future<void> dispose() async {
    await _stopJourneyMonitoring();
    _currentJourney = null;
  }
}
