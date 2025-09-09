import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:geolocator/geolocator.dart';
import 'dart:async';
import 'location_service.dart';
import 'firestore_service.dart';
import 'notification_service.dart';
import '../models/user_model.dart';

class SOSService {
  final LocationService _locationService = LocationService();
  final FirestoreService _firestoreService = FirestoreService();
  final NotificationService _notificationService = NotificationService();

  // Track active SOS sessions
  String? _activeSosId;
  StreamSubscription<Position>? _sosLocationSubscription;

  // Send SOS alert with real-time location tracking
  Future<bool> sendSOSAlert(UserModel user) async {
    try {
      // Get current location
      Map<String, dynamic> locationData = await _locationService
          .getCurrentLocationWithAddress();

      // Prepare SOS message
      String sosMessage = _prepareSosMessage(
        userName: user.name,
        location: locationData,
      );

      // Get list of contacts to notify
      List<String> contactsNotified = [];

      // Send SMS to emergency contacts (if available)
      for (EmergencyContact contact in user.contacts) {
        try {
          bool smsSent = await _sendSMS(contact.phone, sosMessage);
          if (smsSent) {
            contactsNotified.add('${contact.name} (${contact.phone})');
          }
        } catch (e) {
          print('Failed to send SMS to ${contact.name}: $e');
        }
      }

      // Send push notifications (if contacts have the app)
      await _sendPushNotifications(user, locationData, sosMessage);

      // Start SOS with real-time location tracking
      _activeSosId = await _firestoreService.startSOSWithLocation(
        latitude: locationData['latitude'],
        longitude: locationData['longitude'],
        address: locationData['address'],
        contactsNotified: contactsNotified,
      );

      // Start real-time location tracking
      await _startSOSLocationTracking();

      // Show local notification to user
      await _notificationService.showSOSNotification(
        title: '🚨 SOS Alert Active',
        body: 'Emergency alert sent! Location tracking started.',
      );

      return true;
    } catch (e) {
      throw Exception('Failed to send SOS alert: $e');
    }
  }

  // Start real-time location tracking for SOS
  Future<void> _startSOSLocationTracking() async {
    if (_activeSosId == null) return;

    try {
      final locationStream = _locationService.startLocationTracking(
        accuracy: LocationAccuracy.high,
        distanceFilter: 10, // Update every 10 meters
        interval: const Duration(seconds: 15), // Update every 15 seconds
      );

      _sosLocationSubscription = locationStream.listen(
        (Position position) async {
          if (_activeSosId != null) {
            await _firestoreService.updateSOSLocation(
              sosId: _activeSosId!,
              latitude: position.latitude,
              longitude: position.longitude,
              accuracy: position.accuracy,
            );

            print(
              '🔄 SOS location updated: ${position.latitude}, ${position.longitude}',
            );
          }
        },
        onError: (error) {
          print('❌ SOS location tracking error: $error');
        },
      );

      print('✅ SOS real-time location tracking started');
    } catch (e) {
      print('❌ Failed to start SOS location tracking: $e');
    }
  }

  // Stop SOS and location tracking
  Future<void> stopSOS() async {
    try {
      if (_activeSosId != null) {
        // Stop location tracking in Firestore
        await _firestoreService.stopSOSTracking(_activeSosId!);

        // Stop local location tracking
        await _sosLocationSubscription?.cancel();
        _sosLocationSubscription = null;
        await _locationService.stopLocationTracking();

        // Show notification
        await _notificationService.showNotification(
          title: '✅ SOS Deactivated',
          body: 'Emergency alert stopped. Location tracking ended.',
        );

        _activeSosId = null;
        print('✅ SOS tracking stopped');
      }
    } catch (e) {
      throw Exception('Failed to stop SOS: $e');
    }
  }

  // Check if SOS is currently active
  bool get isSOSActive => _activeSosId != null;

  // Get active SOS ID
  String? get activeSosId => _activeSosId;

  // Send SMS using device's native SMS app
  Future<bool> _sendSMS(String phoneNumber, String message) async {
    try {
      final Uri smsUri = Uri(
        scheme: 'sms',
        path: phoneNumber,
        queryParameters: {'body': message},
      );

      if (await canLaunchUrl(smsUri)) {
        await launchUrl(smsUri);
        return true;
      } else {
        throw Exception('Could not launch SMS app');
      }
    } catch (e) {
      print('SMS sending failed: $e');
      return false;
    }
  }

  // Make emergency call
  Future<bool> makeEmergencyCall(String phoneNumber) async {
    try {
      final Uri callUri = Uri(scheme: 'tel', path: phoneNumber);

      if (await canLaunchUrl(callUri)) {
        await launchUrl(callUri);
        return true;
      } else {
        throw Exception('Could not launch phone app');
      }
    } catch (e) {
      print('Emergency call failed: $e');
      return false;
    }
  }

  // Send push notifications to contacts (if they have the app)
  Future<void> _sendPushNotifications(
    UserModel user,
    Map<String, dynamic> locationData,
    String message,
  ) async {
    try {
      // This would typically involve finding contacts who have the app
      // and sending them push notifications through Firebase Cloud Messaging
      // For now, we'll prepare the notification payload

      Map<String, dynamic> notificationData = {
        'type': 'sos_alert',
        'fromUser': user.name,
        'fromEmail': user.email,
        'location': locationData,
        'message': message,
        'timestamp': DateTime.now().toIso8601String(),
      };

      // In a real implementation, you would:
      // 1. Query Firestore to find contacts who have the app
      // 2. Get their FCM tokens
      // 3. Send push notifications using Firebase Cloud Messaging

      print('Push notification data prepared: $notificationData');
    } catch (e) {
      print('Push notification failed: $e');
    }
  }

  // Prepare SOS message
  String _prepareSosMessage({
    required String userName,
    required Map<String, dynamic> location,
  }) {
    double latitude = location['latitude'];
    double longitude = location['longitude'];
    String googleMapsLink = 'https://maps.google.com/?q=$latitude,$longitude';

    return 'EMERGENCY: $userName in danger! Location: $latitude,$longitude. Map: $googleMapsLink';
  }

  // Get emergency contacts for quick access
  Future<List<EmergencyContact>> getEmergencyContacts() async {
    try {
      String? userId = _firestoreService.currentUserId;
      if (userId == null) return [];

      UserModel? user = await _firestoreService.getUserData(userId);
      return user?.contacts ?? [];
    } catch (e) {
      print('Failed to get emergency contacts: $e');
      return [];
    }
  }

  // Test SOS functionality (for debugging)
  Future<Map<String, dynamic>> testSOSFunctionality() async {
    try {
      Map<String, dynamic> result = {};

      // Test location service
      try {
        Map<String, dynamic> location = await _locationService
            .getCurrentLocationWithAddress();
        result['location'] = 'Success: ${location['address']}';
      } catch (e) {
        result['location'] = 'Failed: $e';
      }

      // Test notification service
      try {
        await _notificationService.showNotification(
          title: 'SOS Test',
          body: 'SOS functionality test notification',
        );
        result['notification'] = 'Success';
      } catch (e) {
        result['notification'] = 'Failed: $e';
      }

      // Test emergency contacts
      try {
        List<EmergencyContact> contacts = await getEmergencyContacts();
        result['contacts'] = 'Success: ${contacts.length} contacts found';
      } catch (e) {
        result['contacts'] = 'Failed: $e';
      }

      return result;
    } catch (e) {
      return {'error': 'Test failed: $e'};
    }
  }

  // Quick call to primary emergency contact
  Future<bool> callPrimaryContact() async {
    try {
      List<EmergencyContact> contacts = await getEmergencyContacts();
      if (contacts.isNotEmpty) {
        return await makeEmergencyCall(contacts.first.phone);
      }
      return false;
    } catch (e) {
      print('Failed to call primary contact: $e');
      return false;
    }
  }

  // Start fake call (for safety in threatening situations)
  Future<void> startFakeCall({String? contactName}) async {
    try {
      // Vibrate device to simulate incoming call
      await HapticFeedback.heavyImpact();

      // You could also play a ringtone sound here
      // or show a fake call UI overlay

      await _notificationService.showNotification(
        title: 'Incoming Call',
        body: 'Call from ${contactName ?? "Mom"}',
      );
    } catch (e) {
      print('Fake call failed: $e');
    }
  }

  // Cancel SOS (if sent accidentally)
  Future<bool> cancelLastSOS() async {
    try {
      // Send cancellation message to contacts
      List<EmergencyContact> contacts = await getEmergencyContacts();
      String cancelMessage =
          '''False Alarm - SOS Cancelled

This is ${_firestoreService.currentUserId ?? 'User'} confirming that the previous emergency alert was sent by mistake. I am safe.

Please disregard the previous emergency message.

Time: ${DateTime.now().toString()}''';

      for (EmergencyContact contact in contacts) {
        await _sendSMS(contact.phone, cancelMessage);
      }

      await _notificationService.showNotification(
        title: 'SOS Cancelled',
        body: 'Cancellation message sent to your emergency contacts.',
      );

      return true;
    } catch (e) {
      print('Failed to cancel SOS: $e');
      return false;
    }
  }
}
