import 'dart:async';
import 'package:flutter/foundation.dart';
import '../models/incident_model.dart';
import '../models/safety_feed_item_model.dart';
import '../services/community_safety_service.dart';

class LiveSafetyFeedService {
  static final LiveSafetyFeedService _instance =
      LiveSafetyFeedService._internal();
  factory LiveSafetyFeedService() => _instance;
  LiveSafetyFeedService._internal();

  final CommunitySafetyService _communityService = CommunitySafetyService();

  Timer? _feedUpdateTimer;
  List<SafetyFeedItem> _feedItems = [];
  final StreamController<List<SafetyFeedItem>> _feedController =
      StreamController<List<SafetyFeedItem>>.broadcast();

  Stream<List<SafetyFeedItem>> get feedStream => _feedController.stream;
  List<SafetyFeedItem> get currentFeed => _feedItems;

  // Start live safety feed
  Future<void> startLiveFeed({
    double? userLat,
    double? userLng,
    double radiusKm = 10.0,
  }) async {
    try {
      // Get initial feed
      await _updateFeed(userLat, userLng, radiusKm);

      // Start periodic updates (every 30 seconds)
      _feedUpdateTimer = Timer.periodic(
        const Duration(seconds: 30),
        (_) => _updateFeed(userLat, userLng, radiusKm),
      );

      debugPrint('Live safety feed started');
    } catch (e) {
      debugPrint('Error starting live safety feed: $e');
    }
  }

  // Stop live safety feed
  void stopLiveFeed() {
    _feedUpdateTimer?.cancel();
    _feedUpdateTimer = null;
    debugPrint('Live safety feed stopped');
  }

  // Update feed with latest safety information
  Future<void> _updateFeed(
    double? userLat,
    double? userLng,
    double radiusKm,
  ) async {
    try {
      final newFeedItems = <SafetyFeedItem>[];

      // Add recent incidents
      if (userLat != null && userLng != null) {
        final incidents = await _communityService.getIncidentsNearLocation(
          latitude: userLat,
          longitude: userLng,
          radiusKm: radiusKm,
          since: DateTime.now().subtract(
            const Duration(hours: 24),
          ), // Last 24 hours
        );

        for (final incident in incidents) {
          newFeedItems.add(
            SafetyFeedItem(
              id: 'incident_${incident.id}',
              type: 'incident',
              title: _getIncidentTitle(incident),
              description: incident.description,
              latitude: incident.latitude,
              longitude: incident.longitude,
              address: incident.address,
              timestamp: incident.timestamp,
              priority: _getIncidentPriority(incident),
              source: 'user_report',
              metadata: {
                'incidentType': incident.type,
                'severity': incident.severity,
                'isVerified': incident.isVerified,
              },
            ),
          );
        }

        // Add safety tips based on location and time
        newFeedItems.addAll(await _generateSafetyTips(userLat, userLng));

        // Add weather-based alerts
        newFeedItems.addAll(await _generateWeatherAlerts(userLat, userLng));

        // Add area safety status
        newFeedItems.addAll(
          await _generateAreaStatus(userLat, userLng, radiusKm),
        );
      }

      // Sort by priority and timestamp
      newFeedItems.sort((a, b) {
        final priorityCompare = b.priority.compareTo(a.priority);
        if (priorityCompare != 0) return priorityCompare;
        return b.timestamp.compareTo(a.timestamp);
      });

      // Limit to 50 most relevant items
      _feedItems = newFeedItems.take(50).toList();
      _feedController.add(_feedItems);
    } catch (e) {
      debugPrint('Error updating safety feed: $e');
    }
  }

  // Generate contextual safety tips
  Future<List<SafetyFeedItem>> _generateSafetyTips(
    double lat,
    double lng,
  ) async {
    final tips = <SafetyFeedItem>[];
    final now = DateTime.now();

    // Time-based tips
    if (now.hour >= 22 || now.hour <= 5) {
      tips.add(
        SafetyFeedItem(
          id: 'tip_night_${now.millisecondsSinceEpoch}',
          type: 'safety_tip',
          title: '🌙 Night Safety Tip',
          description:
              'Stay in well-lit areas and share your location with trusted contacts when traveling at night.',
          timestamp: now,
          priority: 3,
          source: 'system',
        ),
      );
    }

    // Weekend tips
    if (now.weekday >= 6) {
      tips.add(
        SafetyFeedItem(
          id: 'tip_weekend_${now.millisecondsSinceEpoch}',
          type: 'safety_tip',
          title: '🎉 Weekend Safety',
          description:
              'Increased activity on weekends. Stay alert in crowded areas and plan your route home.',
          timestamp: now,
          priority: 2,
          source: 'system',
        ),
      );
    }

    return tips;
  }

  // Generate weather-based alerts
  Future<List<SafetyFeedItem>> _generateWeatherAlerts(
    double lat,
    double lng,
  ) async {
    final alerts = <SafetyFeedItem>[];
    final now = DateTime.now();

    // Simulate weather conditions (in real app, use weather API)
    final hour = now.hour;

    // Fog/low visibility warning (early morning)
    if (hour >= 5 && hour <= 8) {
      alerts.add(
        SafetyFeedItem(
          id: 'weather_fog_${now.millisecondsSinceEpoch}',
          type: 'alert',
          title: '🌫️ Low Visibility Alert',
          description:
              'Morning fog reported. Use extra caution when walking and wear bright colors.',
          timestamp: now,
          priority: 3,
          source: 'system',
          metadata: {'weatherType': 'fog'},
        ),
      );
    }

    return alerts;
  }

  // Generate area safety status
  Future<List<SafetyFeedItem>> _generateAreaStatus(
    double lat,
    double lng,
    double radiusKm,
  ) async {
    final statusItems = <SafetyFeedItem>[];
    final now = DateTime.now();

    try {
      // Get recent incident count
      final recentIncidents = await _communityService.getIncidentsNearLocation(
        latitude: lat,
        longitude: lng,
        radiusKm: radiusKm,
        since: DateTime.now().subtract(
          const Duration(hours: 6),
        ), // Last 6 hours
      );

      final highSeverityCount = recentIncidents
          .where((incident) => incident.severity >= 4)
          .length;

      if (highSeverityCount == 0) {
        statusItems.add(
          SafetyFeedItem(
            id: 'status_all_clear_${now.millisecondsSinceEpoch}',
            type: 'all_clear',
            title: '✅ Area Status: All Clear',
            description:
                'No high-severity incidents reported in your area in the last 6 hours.',
            latitude: lat,
            longitude: lng,
            timestamp: now,
            priority: 1,
            source: 'system',
            metadata: {'incidentCount': recentIncidents.length},
          ),
        );
      } else {
        statusItems.add(
          SafetyFeedItem(
            id: 'status_caution_${now.millisecondsSinceEpoch}',
            type: 'alert',
            title: '⚠️ Area Status: Exercise Caution',
            description:
                '$highSeverityCount high-severity incident(s) reported nearby in the last 6 hours.',
            latitude: lat,
            longitude: lng,
            timestamp: now,
            priority: 4,
            source: 'system',
            metadata: {'highSeverityCount': highSeverityCount},
          ),
        );
      }
    } catch (e) {
      debugPrint('Error generating area status: $e');
    }

    return statusItems;
  }

  // Get incident title
  String _getIncidentTitle(IncidentReport incident) {
    final icons = {
      'unsafe_area': '⚠️',
      'crime': '🚨',
      'harassment': '😰',
      'poor_lighting': '🌑',
      'safe_spot': '✅',
    };

    final icon = icons[incident.type] ?? '📍';
    return '$icon ${incident.title}';
  }

  // Get incident priority
  int _getIncidentPriority(IncidentReport incident) {
    if (incident.severity >= 4) return 5;
    if (incident.severity >= 3) return 4;
    if (incident.severity >= 2) return 3;
    return 2;
  }

  // Get feed items by type
  List<SafetyFeedItem> getFeedItemsByType(String type) {
    return _feedItems.where((item) => item.type == type).toList();
  }

  // Get high priority alerts
  List<SafetyFeedItem> getHighPriorityAlerts() {
    return _feedItems.where((item) => item.priority >= 4).toList();
  }

  // Mark feed item as read
  Future<void> markItemAsRead(String itemId) async {
    try {
      // Store in local preferences or database that user has read this item
      // For now, just remove from current feed if it's a tip
      _feedItems.removeWhere(
        (item) => item.id == itemId && item.type == 'safety_tip',
      );
      _feedController.add(_feedItems);
    } catch (e) {
      debugPrint('Error marking item as read: $e');
    }
  }

  // Get feed summary
  Map<String, int> getFeedSummary() {
    final summary = <String, int>{};
    for (final item in _feedItems) {
      summary[item.type] = (summary[item.type] ?? 0) + 1;
    }
    return summary;
  }

  // Dispose resources
  void dispose() {
    stopLiveFeed();
    _feedController.close();
  }
}
