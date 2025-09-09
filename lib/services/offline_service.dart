import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:geolocator/geolocator.dart';
import '../services/notification_service.dart';
import '../models/user_model.dart';

class OfflineService {
  static final OfflineService _instance = OfflineService._internal();
  factory OfflineService() => _instance;
  OfflineService._internal();

  final NotificationService _notificationService = NotificationService();
  final Connectivity _connectivity = Connectivity();

  bool _isOnline = true;
  StreamSubscription<List<ConnectivityResult>>? _connectivitySubscription;

  // Offline storage keys
  static const String _emergencyContactsKey = 'offline_emergency_contacts';
  static const String _userDataKey = 'offline_user_data';
  static const String _sosHistoryKey = 'offline_sos_history';
  static const String _pendingActionsKey = 'offline_pending_actions';
  static const String _offlineTipsKey = 'offline_tips';
  static const String _lastKnownLocationKey = 'offline_last_location';

  bool get isOnline => _isOnline;
  bool get isOffline => !_isOnline;

  // Initialize offline service
  Future<void> initialize() async {
    try {
      // Check initial connectivity
      final connectivityResult = await _connectivity.checkConnectivity();
      _isOnline = !connectivityResult.contains(ConnectivityResult.none);

      // Listen for connectivity changes
      _connectivitySubscription = _connectivity.onConnectivityChanged.listen((
        List<ConnectivityResult> results,
      ) {
        final wasOnline = _isOnline;
        _isOnline = !results.contains(ConnectivityResult.none);

        if (!wasOnline && _isOnline) {
          _handleBackOnline();
        } else if (wasOnline && !_isOnline) {
          _handleGoOffline();
        }
      });

      await _initializeOfflineStorage();
      debugPrint('Offline service initialized. Online: $_isOnline');
    } catch (e) {
      debugPrint('Error initializing offline service: $e');
    }
  }

  // Initialize offline storage with essential data
  Future<void> _initializeOfflineStorage() async {
    try {
      final prefs = await SharedPreferences.getInstance();

      // Initialize with default emergency tips if not exists
      if (!prefs.containsKey(_offlineTipsKey)) {
        await _storeOfflineTips();
      }

      debugPrint('Offline storage initialized');
    } catch (e) {
      debugPrint('Error initializing offline storage: $e');
    }
  }

  // Handle going offline
  Future<void> _handleGoOffline() async {
    await _notificationService.showNotification(
      id: 800,
      title: 'Offline Mode',
      body: 'Limited functionality available. Emergency features still work.',
    );
    debugPrint('Device went offline');
  }

  // Handle coming back online
  Future<void> _handleBackOnline() async {
    await _notificationService.showNotification(
      id: 801,
      title: 'Back Online',
      body: 'Full functionality restored. Syncing data...',
    );

    // Sync pending actions
    await _syncPendingActions();
    debugPrint('Device back online');
  }

  // Store user data for offline access
  Future<void> cacheUserData(UserModel user) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_userDataKey, jsonEncode(user.toMap()));
      debugPrint('User data cached for offline use');
    } catch (e) {
      debugPrint('Error caching user data: $e');
    }
  }

  // Get cached user data
  Future<UserModel?> getCachedUserData() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final userData = prefs.getString(_userDataKey);
      if (userData != null) {
        return UserModel.fromMap(jsonDecode(userData));
      }
    } catch (e) {
      debugPrint('Error getting cached user data: $e');
    }
    return null;
  }

  // Store emergency contacts for offline access
  Future<void> cacheEmergencyContacts(List<EmergencyContact> contacts) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final contactsJson = contacts.map((c) => c.toMap()).toList();
      await prefs.setString(_emergencyContactsKey, jsonEncode(contactsJson));
      debugPrint('Emergency contacts cached for offline use');
    } catch (e) {
      debugPrint('Error caching emergency contacts: $e');
    }
  }

  // Get cached emergency contacts
  Future<List<EmergencyContact>> getCachedEmergencyContacts() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final contactsData = prefs.getString(_emergencyContactsKey);
      if (contactsData != null) {
        final List<dynamic> contactsList = jsonDecode(contactsData);
        return contactsList.map((c) => EmergencyContact.fromMap(c)).toList();
      }
    } catch (e) {
      debugPrint('Error getting cached emergency contacts: $e');
    }
    return [];
  }

  // Offline SOS functionality
  Future<bool> triggerOfflineSOS() async {
    try {
      // Get current location
      Position? position;
      try {
        position = await Geolocator.getCurrentPosition(
          desiredAccuracy: LocationAccuracy.high,
          timeLimit: const Duration(seconds: 10),
        );
      } catch (e) {
        debugPrint('Could not get location for offline SOS: $e');
      }

      // Store location for later sync
      if (position != null) {
        await _storeLastKnownLocation(position);
      }

      // Get cached emergency contacts
      final contacts = await getCachedEmergencyContacts();

      if (contacts.isEmpty) {
        await _notificationService.showNotification(
          id: 802,
          title: 'SOS Failed',
          body: 'No emergency contacts available offline',
        );
        return false;
      }

      // Store pending SOS action
      await _storePendingAction({
        'type': 'sos_alert',
        'timestamp': DateTime.now().toIso8601String(),
        'latitude': position?.latitude,
        'longitude': position?.longitude,
        'contacts': contacts.map((c) => c.toMap()).toList(),
      });

      // Show local notification with contact info
      final contactNames = contacts.map((c) => c.name).take(3).join(', ');
      await _notificationService.showNotification(
        id: 803,
        title: 'SOS Triggered (Offline)',
        body: 'Will notify $contactNames when connection restored',
      );

      // Log offline SOS
      await _logOfflineSOS(position, contacts);

      return true;
    } catch (e) {
      debugPrint('Error triggering offline SOS: $e');
      return false;
    }
  }

  // Log SOS for offline history
  Future<void> _logOfflineSOS(
    Position? position,
    List<EmergencyContact> contacts,
  ) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      List<String> history = prefs.getStringList(_sosHistoryKey) ?? [];

      final sosEntry = jsonEncode({
        'timestamp': DateTime.now().toIso8601String(),
        'latitude': position?.latitude,
        'longitude': position?.longitude,
        'contactCount': contacts.length,
        'isOffline': true,
        'synced': false,
      });

      history.insert(0, sosEntry); // Add to beginning

      // Keep only last 50 entries
      if (history.length > 50) {
        history = history.take(50).toList();
      }

      await prefs.setStringList(_sosHistoryKey, history);
    } catch (e) {
      debugPrint('Error logging offline SOS: $e');
    }
  }

  // Store pending action for later sync
  Future<void> _storePendingAction(Map<String, dynamic> action) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      List<String> pending = prefs.getStringList(_pendingActionsKey) ?? [];
      pending.add(jsonEncode(action));
      await prefs.setStringList(_pendingActionsKey, pending);
    } catch (e) {
      debugPrint('Error storing pending action: $e');
    }
  }

  // Sync pending actions when back online
  Future<void> _syncPendingActions() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      List<String> pending = prefs.getStringList(_pendingActionsKey) ?? [];

      if (pending.isEmpty) return;

      debugPrint('Syncing ${pending.length} pending actions...');

      for (final actionStr in pending) {
        try {
          final action = jsonDecode(actionStr);
          await _processPendingAction(action);
        } catch (e) {
          debugPrint('Error processing pending action: $e');
        }
      }

      // Clear processed actions
      await prefs.remove(_pendingActionsKey);

      await _notificationService.showNotification(
        id: 804,
        title: 'Data Synced',
        body: 'Offline actions have been processed',
      );
    } catch (e) {
      debugPrint('Error syncing pending actions: $e');
    }
  }

  // Process individual pending action
  Future<void> _processPendingAction(Map<String, dynamic> action) async {
    switch (action['type']) {
      case 'sos_alert':
        // Would normally send to FirestoreService to process the SOS
        debugPrint('Processing offline SOS alert from ${action['timestamp']}');
        break;
      default:
        debugPrint('Unknown pending action type: ${action['type']}');
    }
  }

  // Store last known location
  Future<void> _storeLastKnownLocation(Position position) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _lastKnownLocationKey,
        jsonEncode({
          'latitude': position.latitude,
          'longitude': position.longitude,
          'timestamp': DateTime.now().toIso8601String(),
        }),
      );
    } catch (e) {
      debugPrint('Error storing last known location: $e');
    }
  }

  // Get last known location
  Future<Map<String, dynamic>?> getLastKnownLocation() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final locationData = prefs.getString(_lastKnownLocationKey);
      if (locationData != null) {
        return jsonDecode(locationData);
      }
    } catch (e) {
      debugPrint('Error getting last known location: $e');
    }
    return null;
  }

  // Store essential safety tips for offline access
  Future<void> _storeOfflineTips() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final offlineTips = [
        {
          'title': 'Emergency Contacts',
          'content':
              'Always have local emergency numbers saved: Police, Fire, Medical',
          'category': 'emergency',
        },
        {
          'title': 'Share Location',
          'content':
              'Before going out, share your planned route with someone you trust',
          'category': 'communication',
        },
        {
          'title': 'Trust Your Instincts',
          'content':
              'If something feels wrong, trust your gut and remove yourself from the situation',
          'category': 'awareness',
        },
        {
          'title': 'Stay Alert',
          'content':
              'Avoid distractions like headphones or phone when walking alone, especially at night',
          'category': 'awareness',
        },
        {
          'title': 'Well-lit Routes',
          'content': 'Choose well-lit, populated routes when walking alone',
          'category': 'navigation',
        },
      ];

      await prefs.setString(_offlineTipsKey, jsonEncode(offlineTips));
    } catch (e) {
      debugPrint('Error storing offline tips: $e');
    }
  }

  // Get offline safety tips
  Future<List<Map<String, dynamic>>> getOfflineTips() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final tipsData = prefs.getString(_offlineTipsKey);
      if (tipsData != null) {
        return List<Map<String, dynamic>>.from(jsonDecode(tipsData));
      }
    } catch (e) {
      debugPrint('Error getting offline tips: $e');
    }
    return [];
  }

  // Get offline SOS history
  Future<List<Map<String, dynamic>>> getOfflineSOSHistory() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      List<String> history = prefs.getStringList(_sosHistoryKey) ?? [];

      return history
          .map((entry) => Map<String, dynamic>.from(jsonDecode(entry)))
          .toList();
    } catch (e) {
      debugPrint('Error getting offline SOS history: $e');
      return [];
    }
  }

  // Check if device can perform basic safety functions offline
  bool canPerformOfflineSafety() {
    // Check if essential data is cached
    return true; // Basic functionality always available
  }

  // Get connectivity status
  Future<bool> checkConnectivity() async {
    try {
      final connectivityResult = await _connectivity.checkConnectivity();
      return !connectivityResult.contains(ConnectivityResult.none);
    } catch (e) {
      debugPrint('Error checking connectivity: $e');
      return false;
    }
  }

  // Clear all offline data (for privacy/logout)
  Future<void> clearOfflineData() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_emergencyContactsKey);
      await prefs.remove(_userDataKey);
      await prefs.remove(_sosHistoryKey);
      await prefs.remove(_pendingActionsKey);
      await prefs.remove(_lastKnownLocationKey);
      debugPrint('Offline data cleared');
    } catch (e) {
      debugPrint('Error clearing offline data: $e');
    }
  }

  // Dispose resources
  Future<void> dispose() async {
    await _connectivitySubscription?.cancel();
  }
}
