import 'package:geolocator/geolocator.dart';

class RouteSuggestion {
  final List<Position> waypoints;
  final double distance;
  final Duration estimatedTime;
  final double safetyScore;
  final String description;
  final List<String> safetyFeatures;
  final List<String> warnings;

  RouteSuggestion({
    required this.waypoints,
    required this.distance,
    required this.estimatedTime,
    required this.safetyScore,
    required this.description,
    required this.safetyFeatures,
    required this.warnings,
  });

  Map<String, dynamic> toMap() {
    return {
      'waypoints': waypoints
          .map((p) => {'latitude': p.latitude, 'longitude': p.longitude})
          .toList(),
      'distance': distance,
      'estimatedTimeMinutes': estimatedTime.inMinutes,
      'safetyScore': safetyScore,
      'description': description,
      'safetyFeatures': safetyFeatures,
      'warnings': warnings,
    };
  }
}
