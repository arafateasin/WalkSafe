import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter/material.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:permission_handler/permission_handler.dart';

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();
  final FirebaseMessaging _firebaseMessaging = FirebaseMessaging.instance;

  // Initialize notification service
  Future<void> initialize() async {
    await _initializeLocalNotifications();
    await _initializeFirebaseMessaging();
  }

  // Initialize local notifications
  Future<void> _initializeLocalNotifications() async {
    try {
      // Android initialization settings
      const AndroidInitializationSettings androidInit =
          AndroidInitializationSettings('@mipmap/ic_launcher');

      // iOS initialization settings
      const DarwinInitializationSettings iosInit = DarwinInitializationSettings(
        requestAlertPermission: true,
        requestBadgePermission: true,
        requestSoundPermission: true,
      );

      // Initialization settings
      const InitializationSettings initSettings = InitializationSettings(
        android: androidInit,
        iOS: iosInit,
      );

      // Initialize plugin
      await _localNotifications.initialize(
        initSettings,
        onDidReceiveNotificationResponse: _onNotificationTapped,
      );

      // Request permissions
      await _requestNotificationPermissions();
    } catch (e) {
      print('Failed to initialize local notifications: $e');
    }
  }

  // Initialize Firebase Cloud Messaging
  Future<void> _initializeFirebaseMessaging() async {
    try {
      // Listen for token refresh
      _firebaseMessaging.onTokenRefresh.listen((newToken) {
        print('FCM Token Refreshed: $newToken');
        // Update the token in your user's document
      });

      // Request permission for iOS devices
      NotificationSettings settings = await _firebaseMessaging
          .requestPermission(alert: true, badge: true, sound: true);

      if (settings.authorizationStatus == AuthorizationStatus.authorized) {
        print('User granted permission');
      } else {
        print('User declined or has not accepted permission');
      }

      // Get FCM token
      String? token = await _firebaseMessaging.getToken();
      print('FCM Token: $token');

      // Handle background messages
      FirebaseMessaging.onBackgroundMessage(_handleBackgroundMessage);

      // Handle foreground messages
      FirebaseMessaging.onMessage.listen(_handleForegroundMessage);

      // Handle notification tap when app is in background
      FirebaseMessaging.onMessageOpenedApp.listen(_handleNotificationTap);
    } catch (e) {
      print('Failed to initialize Firebase Messaging: $e');
    }
  }

  // Request notification permissions
  Future<void> _requestNotificationPermissions() async {
    try {
      // Request notification permission
      PermissionStatus status = await Permission.notification.request();

      if (status.isGranted) {
        print('Notification permission granted');
      } else {
        print('Notification permission denied');
      }
    } catch (e) {
      print('Failed to request notification permissions: $e');
    }
  }

  // Show local notification
  Future<void> showNotification({
    required String title,
    required String body,
    Map<String, dynamic>? data,
    int id = 0,
  }) async {
    try {
      const AndroidNotificationDetails androidDetails =
          AndroidNotificationDetails(
            'safewalk_channel',
            'SafeWalk Notifications',
            channelDescription: 'Notifications for SafeWalk app',
            importance: Importance.high,
            priority: Priority.high,
            icon: '@mipmap/ic_launcher',
          );

      const DarwinNotificationDetails iosDetails = DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
      );

      const NotificationDetails platformDetails = NotificationDetails(
        android: androidDetails,
        iOS: iosDetails,
      );

      await _localNotifications.show(
        id,
        title,
        body,
        platformDetails,
        payload: data?.toString(),
      );
    } catch (e) {
      print('Failed to show notification: $e');
    }
  }

  // Show SOS notification
  Future<void> showSOSNotification({
    required String title,
    required String body,
    Map<String, dynamic>? data,
  }) async {
    try {
      final AndroidNotificationDetails androidDetails =
          AndroidNotificationDetails(
            'sos_channel',
            'SOS Alerts',
            channelDescription: 'Emergency SOS alerts',
            importance: Importance.max,
            priority: Priority.high,
            icon: '@mipmap/ic_launcher',
            color: Colors.red, // Red color for emergency
            playSound: true,
            enableVibration: true,
            fullScreenIntent: true,
          );

      const DarwinNotificationDetails iosDetails = DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
        interruptionLevel: InterruptionLevel.critical,
      );

      final NotificationDetails platformDetails = NotificationDetails(
        android: androidDetails,
        iOS: iosDetails,
      );

      await _localNotifications.show(
        999, // High priority ID for SOS
        title,
        body,
        platformDetails,
        payload: data?.toString(),
      );
    } catch (e) {
      print('Failed to show SOS notification: $e');
    }
  }

  // Schedule notification
  Future<void> scheduleNotification({
    required int id,
    required String title,
    required String body,
    required DateTime scheduledDate,
    Map<String, dynamic>? data,
  }) async {
    try {
      // Note: This requires timezone package for proper scheduling
      // const AndroidNotificationDetails androidDetails =
      //     AndroidNotificationDetails(
      //       'scheduled_channel',
      //       'Scheduled Notifications',
      //       channelDescription: 'Scheduled notifications for SafeWalk',
      //       importance: Importance.defaultImportance,
      //       priority: Priority.defaultPriority,
      //     );

      // const DarwinNotificationDetails iosDetails = DarwinNotificationDetails();

      // Note: This requires timezone package for proper scheduling
      // await _localNotifications.zonedSchedule(
      //   id,
      //   title,
      //   body,
      //   scheduledDate,
      //   const NotificationDetails(
      //     android: AndroidNotificationDetails(
      //       'scheduled_channel',
      //       'Scheduled Notifications',
      //       channelDescription: 'Scheduled notifications for SafeWalk',
      //       importance: Importance.defaultImportance,
      //       priority: Priority.defaultPriority,
      //     ),
      //     iOS: DarwinNotificationDetails(),
      //   ),
      //   uiLocalNotificationDateInterpretation:
      //       UILocalNotificationDateInterpretation.absoluteTime,
      //   payload: data?.toString(),
      // );
    } catch (e) {
      print('Failed to schedule notification: $e');
    }
  }

  // Cancel notification
  Future<void> cancelNotification(int id) async {
    try {
      await _localNotifications.cancel(id);
    } catch (e) {
      print('Failed to cancel notification: $e');
    }
  }

  // Cancel all notifications
  Future<void> cancelAllNotifications() async {
    try {
      await _localNotifications.cancelAll();
    } catch (e) {
      print('Failed to cancel all notifications: $e');
    }
  }

  // Get FCM token
  Future<String?> getFCMToken() async {
    try {
      return await _firebaseMessaging.getToken();
    } catch (e) {
      print('Failed to get FCM token: $e');
      return null;
    }
  }

  // Subscribe to topic
  Future<void> subscribeToTopic(String topic) async {
    try {
      await _firebaseMessaging.subscribeToTopic(topic);
    } catch (e) {
      print('Failed to subscribe to topic: $e');
    }
  }

  // Unsubscribe from topic
  Future<void> unsubscribeFromTopic(String topic) async {
    try {
      await _firebaseMessaging.unsubscribeFromTopic(topic);
    } catch (e) {
      print('Failed to unsubscribe from topic: $e');
    }
  }

  // Handle notification tap
  void _onNotificationTapped(NotificationResponse response) {
    print('Notification tapped: ${response.payload}');
    // Handle notification tap - navigate to appropriate screen
  }

  // Handle foreground messages
  void _handleForegroundMessage(RemoteMessage message) {
    print('Foreground message: ${message.messageId}');

    // Show local notification when app is in foreground
    showNotification(
      title: message.notification?.title ?? 'SafeWalk',
      body: message.notification?.body ?? 'New notification',
      data: message.data,
    );
  }

  // Handle notification tap when app is in background
  void _handleNotificationTap(RemoteMessage message) {
    print('Notification opened app: ${message.messageId}');
    // Navigate to appropriate screen based on message data
  }

  // Check notification permission status
  Future<bool> isNotificationPermissionGranted() async {
    try {
      PermissionStatus status = await Permission.notification.status;
      return status.isGranted;
    } catch (e) {
      return false;
    }
  }

  // Open notification settings
  Future<void> openNotificationSettings() async {
    try {
      await openAppSettings();
    } catch (e) {
      print('Failed to open notification settings: $e');
    }
  }
}

// Handle background messages (must be top-level function)
Future<void> _handleBackgroundMessage(RemoteMessage message) async {
  print('Background message: ${message.messageId}');
  // Handle background message
}
