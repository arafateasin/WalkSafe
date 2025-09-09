import 'dart:async';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import '../models/incident_model.dart';
import '../services/firestore_service.dart';
import '../services/notification_service.dart';

class CommunitySafetyService {
  static final CommunitySafetyService _instance =
      CommunitySafetyService._internal();
  factory CommunitySafetyService() => _instance;
  CommunitySafetyService._internal();

  final FirestoreService _firestoreService = FirestoreService();
  final NotificationService _notificationService = NotificationService();

  // Report an incident
  Future<bool> reportIncident({
    required String title,
    required String description,
    required String type,
    required double latitude,
    required double longitude,
    String? address,
    DateTime? timestamp,
    List<String> tags = const [],
    required int severity,
    bool isAnonymous = false,
    List<String> photos = const [],
  }) async {
    try {
      final incidentId = DateTime.now().millisecondsSinceEpoch.toString();
      final currentUserId = _firestoreService.currentUserId ?? 'anonymous';

      final incident = IncidentReport(
        id: incidentId,
        userId: currentUserId,
        title: title,
        description: description,
        type: type,
        latitude: latitude,
        longitude: longitude,
        address: address,
        timestamp: timestamp ?? DateTime.now(),
        tags: tags,
        severity: severity,
        isAnonymous: isAnonymous,
        photos: photos,
        createdAt: DateTime.now(),
      );

      await _firestoreService.addDocument(
        collection: 'incident_reports',
        documentId: incidentId,
        data: incident.toMap(),
      );

      // Notify nearby users if it's a high severity incident
      if (severity >= 4) {
        await _notifyNearbyUsers(incident);
      }

      debugPrint('Incident reported successfully: $incidentId');
      return true;
    } catch (e) {
      debugPrint('Error reporting incident: $e');
      return false;
    }
  }

  // Add safety rating
  Future<bool> addSafetyRating({
    required double latitude,
    required double longitude,
    String? address,
    required int rating,
    String? review,
    List<String> safetyFeatures = const [],
    required String timeOfDay,
  }) async {
    try {
      final ratingId = DateTime.now().millisecondsSinceEpoch.toString();
      final currentUserId = _firestoreService.currentUserId ?? '';

      final safetyRating = SafetyRating(
        id: ratingId,
        userId: currentUserId,
        latitude: latitude,
        longitude: longitude,
        address: address,
        rating: rating,
        review: review,
        safetyFeatures: safetyFeatures,
        timeOfDay: timeOfDay,
        createdAt: DateTime.now(),
      );

      await _firestoreService.addDocument(
        collection: 'safety_ratings',
        documentId: ratingId,
        data: safetyRating.toMap(),
      );

      debugPrint('Safety rating added successfully: $ratingId');
      return true;
    } catch (e) {
      debugPrint('Error adding safety rating: $e');
      return false;
    }
  }

  // Get incidents near location
  Future<List<IncidentReport>> getIncidentsNearLocation({
    required double latitude,
    required double longitude,
    double radiusKm = 5.0,
    int limit = 50,
    List<String>? types,
    DateTime? since,
  }) async {
    try {
      final documents = await _firestoreService.getCollectionDocuments(
        collection: 'incident_reports',
        orderBy: 'createdAt',
        descending: true,
        limit: limit,
      );

      final incidents = documents
          .map((doc) => IncidentReport.fromMap(doc.data()))
          .toList();

      // Filter by distance and other criteria
      final filteredIncidents = incidents.where((incident) {
        final distance =
            Geolocator.distanceBetween(
              latitude,
              longitude,
              incident.latitude,
              incident.longitude,
            ) /
            1000; // Convert to km

        if (distance > radiusKm) return false;
        if (types != null && !types.contains(incident.type)) return false;
        if (since != null && incident.createdAt.isBefore(since)) return false;

        return true;
      }).toList();

      return filteredIncidents;
    } catch (e) {
      debugPrint('Error getting nearby incidents: $e');
      return [];
    }
  }

  // Get safety ratings near location
  Future<List<SafetyRating>> getSafetyRatingsNearLocation({
    required double latitude,
    required double longitude,
    double radiusKm = 2.0,
    String? timeOfDay,
    int limit = 30,
  }) async {
    try {
      final documents = await _firestoreService.getCollectionDocuments(
        collection: 'safety_ratings',
        orderBy: 'createdAt',
        descending: true,
        limit: limit,
      );

      final ratings = documents
          .map((doc) => SafetyRating.fromMap(doc.data()))
          .toList();

      // Filter by distance and time of day
      final filteredRatings = ratings.where((rating) {
        final distance =
            Geolocator.distanceBetween(
              latitude,
              longitude,
              rating.latitude,
              rating.longitude,
            ) /
            1000; // Convert to km

        if (distance > radiusKm) return false;
        if (timeOfDay != null && rating.timeOfDay != timeOfDay) return false;

        return true;
      }).toList();

      return filteredRatings;
    } catch (e) {
      debugPrint('Error getting safety ratings: $e');
      return [];
    }
  }

  // Calculate area safety score
  Future<double> calculateAreaSafetyScore({
    required double latitude,
    required double longitude,
    double radiusKm = 1.0,
    String? timeOfDay,
  }) async {
    try {
      // Get incidents and ratings in the area
      final incidents = await getIncidentsNearLocation(
        latitude: latitude,
        longitude: longitude,
        radiusKm: radiusKm,
        since: DateTime.now().subtract(
          const Duration(days: 90),
        ), // Last 3 months
      );

      final ratings = await getSafetyRatingsNearLocation(
        latitude: latitude,
        longitude: longitude,
        radiusKm: radiusKm,
        timeOfDay: timeOfDay,
      );

      // Calculate base score from ratings
      double baseScore = 3.0; // Default neutral score
      if (ratings.isNotEmpty) {
        final avgRating =
            ratings.map((r) => r.rating).reduce((a, b) => a + b) /
            ratings.length;
        baseScore = avgRating;
      }

      // Adjust for incidents
      double incidentPenalty = 0.0;
      for (final incident in incidents) {
        // More recent incidents have higher impact
        final daysSince = DateTime.now().difference(incident.createdAt).inDays;
        final recencyFactor = 1.0 - (daysSince / 90.0); // Decay over 90 days

        // Severity factor
        final severityFactor = incident.severity / 5.0;

        incidentPenalty += (recencyFactor * severityFactor * 0.5);
      }

      // Apply time-of-day modifier
      double timeModifier = 1.0;
      if (timeOfDay == 'night') {
        timeModifier = 0.8; // Night is generally less safe
      } else if (timeOfDay == 'evening') {
        timeModifier = 0.9;
      }

      final finalScore = (baseScore - incidentPenalty) * timeModifier;
      return (finalScore.clamp(1.0, 5.0) * 100) / 100; // Normalize to 1-5 scale
    } catch (e) {
      debugPrint('Error calculating safety score: $e');
      return 3.0; // Default neutral score
    }
  }

  // Vote on incident
  Future<bool> voteOnIncident(String incidentId, bool isUpvote) async {
    try {
      final currentUserId = _firestoreService.currentUserId ?? '';
      if (currentUserId.isEmpty) return false;

      // Check if user has already voted
      final voteId = '${incidentId}_$currentUserId';
      final existingVotes = await _firestoreService.getCollectionDocuments(
        collection: 'incident_votes',
        where: {'incidentId': incidentId, 'userId': currentUserId},
        limit: 1,
      );

      if (existingVotes.isNotEmpty) {
        debugPrint('User has already voted on this incident');
        return false;
      }

      // Add vote record
      await _firestoreService.addDocument(
        collection: 'incident_votes',
        documentId: voteId,
        data: {
          'incidentId': incidentId,
          'userId': currentUserId,
          'isUpvote': isUpvote,
          'createdAt': DateTime.now().toIso8601String(),
        },
      );

      // Get current incident to update vote count
      final incidents = await _firestoreService.getCollectionDocuments(
        collection: 'incident_reports',
        where: {'id': incidentId},
        limit: 1,
      );

      if (incidents.isNotEmpty) {
        final incidentData = incidents.first.data();
        final currentUpvotes = incidentData['upvotes'] ?? 0;
        final currentDownvotes = incidentData['downvotes'] ?? 0;

        await _firestoreService.updateDocument(
          collection: 'incident_reports',
          documentId: incidentId,
          data: {
            'upvotes': isUpvote ? currentUpvotes + 1 : currentUpvotes,
            'downvotes': isUpvote ? currentDownvotes : currentDownvotes + 1,
          },
        );
      }

      return true;
    } catch (e) {
      debugPrint('Error voting on incident: $e');
      return false;
    }
  }

  // Get live safety feed
  Future<List<Map<String, dynamic>>> getLiveSafetyFeed({
    required double latitude,
    required double longitude,
    double radiusKm = 10.0,
    int limit = 20,
  }) async {
    try {
      final feed = <Map<String, dynamic>>[];

      // Get recent incidents
      final recentIncidents = await getIncidentsNearLocation(
        latitude: latitude,
        longitude: longitude,
        radiusKm: radiusKm,
        since: DateTime.now().subtract(const Duration(hours: 24)),
        limit: limit ~/ 2,
      );

      for (final incident in recentIncidents) {
        feed.add({
          'type': 'incident',
          'data': incident,
          'timestamp': incident.createdAt,
          'priority': incident.severity,
        });
      }

      // Get recent safety ratings
      final recentRatings = await getSafetyRatingsNearLocation(
        latitude: latitude,
        longitude: longitude,
        radiusKm: radiusKm,
        limit: limit ~/ 2,
      );

      for (final rating in recentRatings.take(limit ~/ 2)) {
        if (rating.createdAt.isAfter(
          DateTime.now().subtract(const Duration(hours: 24)),
        )) {
          feed.add({
            'type': 'rating',
            'data': rating,
            'timestamp': rating.createdAt,
            'priority': rating.rating >= 4 ? 2 : 1,
          });
        }
      }

      // Sort by timestamp (most recent first)
      feed.sort(
        (a, b) =>
            (b['timestamp'] as DateTime).compareTo(a['timestamp'] as DateTime),
      );

      return feed.take(limit).toList();
    } catch (e) {
      debugPrint('Error getting live safety feed: $e');
      return [];
    }
  }

  // Notify nearby users of high-severity incidents
  Future<void> _notifyNearbyUsers(IncidentReport incident) async {
    try {
      // This would typically involve querying users within a certain radius
      // For now, we'll show a local notification
      await _notificationService.showNotification(
        id: 200,
        title: 'Safety Alert Nearby',
        body:
            'A ${incident.type} incident was reported near your location: ${incident.title}',
      );
    } catch (e) {
      debugPrint('Error notifying nearby users: $e');
    }
  }

  // Analyze route safety
  Future<Map<String, dynamic>> analyzeRouteSafety({
    required List<Map<String, double>> routePoints,
    String? timeOfDay,
  }) async {
    try {
      double totalDistance = 0.0;
      double totalSafetyScore = 0.0;
      int checkpointCount = 0;
      final List<Map<String, dynamic>> riskAreas = [];
      final List<Map<String, dynamic>> safeAreas = [];

      // Analyze safety at key points along the route
      for (
        int i = 0;
        i < routePoints.length;
        i += max(1, routePoints.length ~/ 10)
      ) {
        final point = routePoints[i];
        final lat = point['latitude']!;
        final lng = point['longitude']!;

        final safetyScore = await calculateAreaSafetyScore(
          latitude: lat,
          longitude: lng,
          timeOfDay: timeOfDay,
        );

        totalSafetyScore += safetyScore;
        checkpointCount++;

        if (safetyScore <= 2.5) {
          riskAreas.add({
            'latitude': lat,
            'longitude': lng,
            'safetyScore': safetyScore,
            'description': 'High risk area detected',
          });
        } else if (safetyScore >= 4.0) {
          safeAreas.add({
            'latitude': lat,
            'longitude': lng,
            'safetyScore': safetyScore,
            'description': 'Safe area identified',
          });
        }

        // Calculate distance between points
        if (i > 0) {
          final prevPoint = routePoints[i - 1];
          final distance = Geolocator.distanceBetween(
            prevPoint['latitude']!,
            prevPoint['longitude']!,
            lat,
            lng,
          );
          totalDistance += distance;
        }
      }

      final averageSafetyScore = checkpointCount > 0
          ? totalSafetyScore / checkpointCount
          : 3.0;

      return {
        'overallSafetyScore': averageSafetyScore,
        'totalDistanceMeters': totalDistance,
        'riskAreas': riskAreas,
        'safeAreas': safeAreas,
        'checkpointCount': checkpointCount,
        'recommendation': _getSafetyRecommendation(
          averageSafetyScore,
          riskAreas.length,
        ),
      };
    } catch (e) {
      debugPrint('Error analyzing route safety: $e');
      return {
        'overallSafetyScore': 3.0,
        'error': 'Failed to analyze route safety',
      };
    }
  }

  // Get safety recommendation based on analysis
  String _getSafetyRecommendation(double safetyScore, int riskAreaCount) {
    if (safetyScore >= 4.0 && riskAreaCount == 0) {
      return 'This route appears to be very safe. Enjoy your journey!';
    } else if (safetyScore >= 3.5 && riskAreaCount <= 1) {
      return 'This route is generally safe with minimal risks.';
    } else if (safetyScore >= 2.5 || riskAreaCount <= 2) {
      return 'This route has some safety concerns. Stay alert and consider alternative routes.';
    } else {
      return 'This route has significant safety risks. We recommend finding an alternative route.';
    }
  }

  // Dispose resources
  Future<void> dispose() async {
    // Cleanup any resources if needed
  }
}
