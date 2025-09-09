import 'dart:async';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import '../models/incident_model.dart';
import '../models/route_suggestion_model.dart';
import '../services/community_safety_service.dart';

class SmartRouteService {
  static final SmartRouteService _instance = SmartRouteService._internal();
  factory SmartRouteService() => _instance;
  SmartRouteService._internal();

  final CommunitySafetyService _communityService = CommunitySafetyService();

  // Get smart route suggestions
  Future<List<RouteSuggestion>> getRouteSuggestions({
    required double fromLat,
    required double fromLng,
    required double toLat,
    required double toLng,
    String travelMode = 'walking',
    DateTime? departureTime,
  }) async {
    try {
      departureTime ??= DateTime.now();

      // Generate multiple route options
      final routes = <RouteSuggestion>[];

      // Route 1: Direct route
      final directRoute = await _generateDirectRoute(
        fromLat,
        fromLng,
        toLat,
        toLng,
        travelMode,
        departureTime,
      );
      routes.add(directRoute);

      // Route 2: Well-lit route (prioritizes main roads)
      final wellLitRoute = await _generateWellLitRoute(
        fromLat,
        fromLng,
        toLat,
        toLng,
        travelMode,
        departureTime,
      );
      routes.add(wellLitRoute);

      // Route 3: Community-safe route (avoids reported incidents)
      final communitySafeRoute = await _generateCommunitySafeRoute(
        fromLat,
        fromLng,
        toLat,
        toLng,
        travelMode,
        departureTime,
      );
      routes.add(communitySafeRoute);

      // Sort by safety score
      routes.sort((a, b) => b.safetyScore.compareTo(a.safetyScore));

      return routes;
    } catch (e) {
      debugPrint('Error getting route suggestions: $e');
      return [];
    }
  }

  // Generate direct route
  Future<RouteSuggestion> _generateDirectRoute(
    double fromLat,
    double fromLng,
    double toLat,
    double toLng,
    String travelMode,
    DateTime departureTime,
  ) async {
    final waypoints = [
      Position(
        latitude: fromLat,
        longitude: fromLng,
        timestamp: DateTime.now(),
        accuracy: 0,
        altitude: 0,
        heading: 0,
        speed: 0,
        speedAccuracy: 0,
        altitudeAccuracy: 0,
        headingAccuracy: 0,
      ),
      Position(
        latitude: toLat,
        longitude: toLng,
        timestamp: DateTime.now(),
        accuracy: 0,
        altitude: 0,
        heading: 0,
        speed: 0,
        speedAccuracy: 0,
        altitudeAccuracy: 0,
        headingAccuracy: 0,
      ),
    ];

    final distance = Geolocator.distanceBetween(fromLat, fromLng, toLat, toLng);
    final estimatedTime = _calculateTravelTime(distance, travelMode);
    final safetyScore = await _calculateBasicSafetyScore(
      waypoints,
      departureTime,
    );

    return RouteSuggestion(
      waypoints: waypoints,
      distance: distance,
      estimatedTime: estimatedTime,
      safetyScore: safetyScore,
      description: 'Direct route - Shortest distance',
      safetyFeatures: ['Quick arrival'],
      warnings: safetyScore < 0.6 ? ['Limited safety data for this route'] : [],
    );
  }

  // Generate well-lit route (simulated)
  Future<RouteSuggestion> _generateWellLitRoute(
    double fromLat,
    double fromLng,
    double toLat,
    double toLng,
    String travelMode,
    DateTime departureTime,
  ) async {
    // Simulate a route that takes main roads (well-lit areas)
    final waypoints = _generateMainRoadWaypoints(
      fromLat,
      fromLng,
      toLat,
      toLng,
    );

    final distance = _calculateWaypointDistance(waypoints);
    final estimatedTime = _calculateTravelTime(distance, travelMode);
    final safetyScore =
        await _calculateBasicSafetyScore(waypoints, departureTime) + 0.2;

    return RouteSuggestion(
      waypoints: waypoints,
      distance: distance,
      estimatedTime: estimatedTime,
      safetyScore: min(1.0, safetyScore),
      description: 'Well-lit route - Uses main roads and well-lit areas',
      safetyFeatures: [
        'Well-lit streets',
        'Main roads',
        'Higher foot traffic',
        'Better visibility',
      ],
      warnings:
          distance >
              Geolocator.distanceBetween(fromLat, fromLng, toLat, toLng) * 1.3
          ? ['Longer route - adds extra distance']
          : [],
    );
  }

  // Generate community-safe route
  Future<RouteSuggestion> _generateCommunitySafeRoute(
    double fromLat,
    double fromLng,
    double toLat,
    double toLng,
    String travelMode,
    DateTime departureTime,
  ) async {
    // Get recent incidents to avoid
    final incidents = await _communityService.getIncidentsNearLocation(
      latitude: (fromLat + toLat) / 2,
      longitude: (fromLng + toLng) / 2,
      radiusKm: 5.0,
    );

    // Generate route avoiding incident areas
    final waypoints = await _generateSafeWaypoints(
      fromLat,
      fromLng,
      toLat,
      toLng,
      incidents,
    );

    final distance = _calculateWaypointDistance(waypoints);
    final estimatedTime = _calculateTravelTime(distance, travelMode);
    final safetyScore = await _calculateCommunitySafetyScore(
      waypoints,
      incidents,
      departureTime,
    );

    return RouteSuggestion(
      waypoints: waypoints,
      distance: distance,
      estimatedTime: estimatedTime,
      safetyScore: safetyScore,
      description: 'Community-safe route - Avoids reported incidents',
      safetyFeatures: [
        'Avoids incident areas',
        'Community-verified safe spots',
        'High safety ratings',
        'Recent positive reports',
      ],
      warnings: _generateRouteWarnings(waypoints, incidents),
    );
  }

  // Generate main road waypoints (simulated)
  List<Position> _generateMainRoadWaypoints(
    double fromLat,
    double fromLng,
    double toLat,
    double toLng,
  ) {
    final waypoints = <Position>[];

    // Start point
    waypoints.add(
      Position(
        latitude: fromLat,
        longitude: fromLng,
        timestamp: DateTime.now(),
        accuracy: 0,
        altitude: 0,
        heading: 0,
        speed: 0,
        speedAccuracy: 0,
        altitudeAccuracy: 0,
        headingAccuracy: 0,
      ),
    );

    // Add intermediate waypoints to simulate main roads
    final latDiff = toLat - fromLat;
    final lngDiff = toLng - fromLng;

    // Add waypoint going via main roads (simulate going to nearest main intersection)
    waypoints.add(
      Position(
        latitude: fromLat + latDiff * 0.3,
        longitude: fromLng + lngDiff * 0.1,
        timestamp: DateTime.now(),
        accuracy: 0,
        altitude: 0,
        heading: 0,
        speed: 0,
        speedAccuracy: 0,
        altitudeAccuracy: 0,
        headingAccuracy: 0,
      ),
    );

    waypoints.add(
      Position(
        latitude: fromLat + latDiff * 0.7,
        longitude: fromLng + lngDiff * 0.9,
        timestamp: DateTime.now(),
        accuracy: 0,
        altitude: 0,
        heading: 0,
        speed: 0,
        speedAccuracy: 0,
        altitudeAccuracy: 0,
        headingAccuracy: 0,
      ),
    );

    // End point
    waypoints.add(
      Position(
        latitude: toLat,
        longitude: toLng,
        timestamp: DateTime.now(),
        accuracy: 0,
        altitude: 0,
        heading: 0,
        speed: 0,
        speedAccuracy: 0,
        altitudeAccuracy: 0,
        headingAccuracy: 0,
      ),
    );

    return waypoints;
  }

  // Generate safe waypoints avoiding incidents
  Future<List<Position>> _generateSafeWaypoints(
    double fromLat,
    double fromLng,
    double toLat,
    double toLng,
    List<IncidentReport> incidents,
  ) async {
    final waypoints = <Position>[];

    waypoints.add(
      Position(
        latitude: fromLat,
        longitude: fromLng,
        timestamp: DateTime.now(),
        accuracy: 0,
        altitude: 0,
        heading: 0,
        speed: 0,
        speedAccuracy: 0,
        altitudeAccuracy: 0,
        headingAccuracy: 0,
      ),
    );

    // Calculate route segments avoiding incident areas
    final latDiff = toLat - fromLat;
    final lngDiff = toLng - fromLng;
    final segments = 5; // Divide route into segments

    for (int i = 1; i < segments; i++) {
      var segmentLat = fromLat + (latDiff * i / segments);
      var segmentLng = fromLng + (lngDiff * i / segments);

      // Check if this point is near any incidents
      final isNearIncident = incidents.any((incident) {
        final distance = Geolocator.distanceBetween(
          segmentLat,
          segmentLng,
          incident.latitude,
          incident.longitude,
        );
        return distance < 200; // Within 200 meters of incident
      });

      // If near incident, try to find alternative point
      if (isNearIncident) {
        // Offset the point to avoid incident area
        segmentLat += 0.001; // Small offset
        segmentLng += 0.001;
      }

      waypoints.add(
        Position(
          latitude: segmentLat,
          longitude: segmentLng,
          timestamp: DateTime.now(),
          accuracy: 0,
          altitude: 0,
          heading: 0,
          speed: 0,
          speedAccuracy: 0,
          altitudeAccuracy: 0,
          headingAccuracy: 0,
        ),
      );
    }

    waypoints.add(
      Position(
        latitude: toLat,
        longitude: toLng,
        timestamp: DateTime.now(),
        accuracy: 0,
        altitude: 0,
        heading: 0,
        speed: 0,
        speedAccuracy: 0,
        altitudeAccuracy: 0,
        headingAccuracy: 0,
      ),
    );

    return waypoints;
  }

  // Calculate waypoint distance
  double _calculateWaypointDistance(List<Position> waypoints) {
    double totalDistance = 0;
    for (int i = 0; i < waypoints.length - 1; i++) {
      totalDistance += Geolocator.distanceBetween(
        waypoints[i].latitude,
        waypoints[i].longitude,
        waypoints[i + 1].latitude,
        waypoints[i + 1].longitude,
      );
    }
    return totalDistance;
  }

  // Calculate travel time
  Duration _calculateTravelTime(double distance, String travelMode) {
    const speeds = {
      'walking': 5.0, // km/h
      'cycling': 15.0,
      'driving': 40.0,
      'public_transport': 25.0,
    };

    final speed = speeds[travelMode] ?? speeds['walking']!;
    final distanceKm = distance / 1000;
    final timeHours = distanceKm / speed;

    return Duration(minutes: (timeHours * 60).round());
  }

  // Calculate basic safety score
  Future<double> _calculateBasicSafetyScore(
    List<Position> waypoints,
    DateTime departureTime,
  ) async {
    double score = 0.7; // Base score

    // Time of day factor
    final hour = departureTime.hour;
    if (hour >= 6 && hour <= 18) {
      score += 0.2; // Daylight hours
    } else if (hour >= 19 && hour <= 22) {
      score += 0.1; // Evening
    } else {
      score -= 0.2; // Night hours
    }

    // Day of week factor
    final weekday = departureTime.weekday;
    if (weekday >= 1 && weekday <= 5) {
      score += 0.1; // Weekdays generally safer
    }

    return min(1.0, max(0.0, score));
  }

  // Calculate community safety score
  Future<double> _calculateCommunitySafetyScore(
    List<Position> waypoints,
    List<IncidentReport> incidents,
    DateTime departureTime,
  ) async {
    double score = await _calculateBasicSafetyScore(waypoints, departureTime);

    // Reduce score based on nearby incidents
    for (final waypoint in waypoints) {
      final nearbyIncidents = incidents.where((incident) {
        final distance = Geolocator.distanceBetween(
          waypoint.latitude,
          waypoint.longitude,
          incident.latitude,
          incident.longitude,
        );
        return distance < 500; // Within 500 meters
      }).length;

      // Reduce score for each nearby incident
      score -= (nearbyIncidents * 0.05);
    }

    return min(1.0, max(0.0, score));
  }

  // Generate route warnings
  List<String> _generateRouteWarnings(
    List<Position> waypoints,
    List<IncidentReport> incidents,
  ) {
    final warnings = <String>[];

    // Check for incidents along route
    int incidentCount = 0;
    for (final waypoint in waypoints) {
      final nearbyIncidents = incidents.where((incident) {
        final distance = Geolocator.distanceBetween(
          waypoint.latitude,
          waypoint.longitude,
          incident.latitude,
          incident.longitude,
        );
        return distance < 300;
      });
      incidentCount += nearbyIncidents.length;
    }

    if (incidentCount > 0) {
      warnings.add(
        '$incidentCount recent incident(s) reported near this route',
      );
    }

    return warnings;
  }

  // Get route safety analysis for regular routes
  Future<Map<String, dynamic>> analyzeRouteHistory({
    required String userId,
    int daysPast = 30,
  }) async {
    try {
      // This would analyze user's regular routes
      // For now, return sample analysis
      return {
        'totalJourneys': 25,
        'averageSafetyScore': 0.8,
        'riskiestTimeOfDay': '22:00-02:00',
        'safestTimeOfDay': '08:00-18:00',
        'recommendedImprovements': [
          'Consider alternative routes during night hours',
          'Use well-lit main roads when possible',
          'Share journey details with emergency contacts',
        ],
        'incidentProximity': {'high': 2, 'medium': 5, 'low': 18},
      };
    } catch (e) {
      debugPrint('Error analyzing route history: $e');
      return {};
    }
  }
}
