import 'dart:async';
import 'dart:math';
import 'package:flutter/foundation.dart';
import '../models/safety_score_model.dart';
import '../services/community_safety_service.dart';

class PredictiveSafetyService {
  static final PredictiveSafetyService _instance =
      PredictiveSafetyService._internal();
  factory PredictiveSafetyService() => _instance;
  PredictiveSafetyService._internal();

  final CommunitySafetyService _communityService = CommunitySafetyService();

  // Calculate safety score for a location
  Future<SafetyScore> calculateSafetyScore({
    required double latitude,
    required double longitude,
    DateTime? dateTime,
    double radiusKm = 1.0,
  }) async {
    try {
      dateTime ??= DateTime.now();

      final factors = <String>[];
      final recommendations = <String>[];
      final breakdown = <String, double>{};

      // Base score
      double score = 0.7;

      // Time of day factor
      final timeScore = _calculateTimeScore(dateTime);
      score += timeScore.score;
      breakdown['timeOfDay'] = timeScore.score;
      factors.addAll(timeScore.factors);
      recommendations.addAll(timeScore.recommendations);

      // Day of week factor
      final dayScore = _calculateDayScore(dateTime);
      score += dayScore.score;
      breakdown['dayOfWeek'] = dayScore.score;
      factors.addAll(dayScore.factors);

      // Weather simulation (in real app, use weather API)
      final weatherScore = _simulateWeatherScore(dateTime);
      score += weatherScore.score;
      breakdown['weather'] = weatherScore.score;
      factors.addAll(weatherScore.factors);
      recommendations.addAll(weatherScore.recommendations);

      // Incident history factor
      final incidentScore = await _calculateIncidentScore(
        latitude,
        longitude,
        radiusKm,
      );
      score += incidentScore.score;
      breakdown['incidentHistory'] = incidentScore.score;
      factors.addAll(incidentScore.factors);
      recommendations.addAll(incidentScore.recommendations);

      // Crowd density simulation
      final crowdScore = _simulateCrowdDensity(latitude, longitude, dateTime);
      score += crowdScore.score;
      breakdown['crowdDensity'] = crowdScore.score;
      factors.addAll(crowdScore.factors);

      // Normalize score
      score = max(0.0, min(1.0, score));

      return SafetyScore(
        score: score,
        riskLevel: _getRiskLevel(score),
        factors: factors,
        recommendations: _deduplicateRecommendations(recommendations),
        calculatedAt: dateTime,
        breakdown: breakdown,
      );
    } catch (e) {
      debugPrint('Error calculating safety score: $e');
      return SafetyScore(
        score: 0.5,
        riskLevel: 'medium',
        factors: ['Unable to calculate accurate score'],
        recommendations: ['Exercise normal caution'],
        calculatedAt: dateTime ?? DateTime.now(),
        breakdown: {},
      );
    }
  }

  // Calculate time-based score
  ({double score, List<String> factors, List<String> recommendations})
  _calculateTimeScore(DateTime dateTime) {
    final hour = dateTime.hour;
    final factors = <String>[];
    final recommendations = <String>[];
    double score = 0.0;

    if (hour >= 6 && hour <= 18) {
      // Daylight hours - safer
      score = 0.2;
      factors.add('Daylight hours (6 AM - 6 PM)');
    } else if (hour >= 19 && hour <= 22) {
      // Evening - moderate
      score = 0.1;
      factors.add('Evening hours (7 PM - 10 PM)');
      recommendations.add('Stay in well-lit areas');
    } else {
      // Night hours - less safe
      score = -0.2;
      factors.add('Night hours (11 PM - 5 AM)');
      recommendations.add('Avoid walking alone at night');
      recommendations.add('Use ride-sharing or public transport');
      recommendations.add('Share your location with trusted contacts');
    }

    return (score: score, factors: factors, recommendations: recommendations);
  }

  // Calculate day-based score
  ({double score, List<String> factors}) _calculateDayScore(DateTime dateTime) {
    final weekday = dateTime.weekday;
    final factors = <String>[];
    double score = 0.0;

    if (weekday >= 1 && weekday <= 5) {
      // Weekdays - generally safer during business hours
      score = 0.05;
      factors.add('Weekday - higher activity and foot traffic');
    } else if (weekday == 6) {
      // Saturday - can be busier, mixed safety
      score = 0.0;
      factors.add('Saturday - increased social activity');
    } else {
      // Sunday - can be quieter
      score = -0.05;
      factors.add('Sunday - potentially quieter areas');
    }

    return (score: score, factors: factors);
  }

  // Simulate weather score (in real app, integrate with weather API)
  ({double score, List<String> factors, List<String> recommendations})
  _simulateWeatherScore(DateTime dateTime) {
    final factors = <String>[];
    final recommendations = <String>[];
    double score = 0.0;

    final hour = dateTime.hour;
    final random = Random(dateTime.day + dateTime.month);

    // Simulate different weather conditions
    if (hour >= 5 && hour <= 8 && random.nextBool()) {
      // Morning fog possibility
      score = -0.1;
      factors.add('Potential morning fog - reduced visibility');
      recommendations.add('Wear bright colors for visibility');
      recommendations.add('Use flashlight or phone light');
    } else if (hour >= 16 && hour <= 18 && random.nextDouble() > 0.7) {
      // Rush hour good weather
      score = 0.05;
      factors.add('Clear evening conditions');
    } else if (dateTime.month >= 11 || dateTime.month <= 2) {
      // Winter conditions
      score = -0.05;
      factors.add('Winter season - shorter daylight hours');
      recommendations.add('Be aware of earlier sunset times');
    }

    return (score: score, factors: factors, recommendations: recommendations);
  }

  // Calculate incident-based score
  Future<({double score, List<String> factors, List<String> recommendations})>
  _calculateIncidentScore(
    double latitude,
    double longitude,
    double radiusKm,
  ) async {
    final factors = <String>[];
    final recommendations = <String>[];
    double score = 0.0;

    try {
      // Get incidents from last 30 days
      final incidents = await _communityService.getIncidentsNearLocation(
        latitude: latitude,
        longitude: longitude,
        radiusKm: radiusKm,
        since: DateTime.now().subtract(const Duration(days: 30)),
      );

      if (incidents.isEmpty) {
        score = 0.15;
        factors.add('No incidents reported in the last 30 days');
      } else {
        final highSeverityCount = incidents
            .where((i) => i.severity >= 4)
            .length;
        final totalCount = incidents.length;

        if (highSeverityCount > 0) {
          score = -0.2;
          factors.add(
            '$highSeverityCount high-severity incidents in the last 30 days',
          );
          recommendations.add('Consider alternative routes');
          recommendations.add('Travel with companions when possible');
        } else if (totalCount > 5) {
          score = -0.1;
          factors.add('$totalCount incidents reported in the last 30 days');
          recommendations.add('Stay alert and aware of surroundings');
        } else {
          score = 0.05;
          factors.add('Low incident rate in the area');
        }
      }
    } catch (e) {
      debugPrint('Error calculating incident score: $e');
      factors.add('Unable to assess incident history');
    }

    return (score: score, factors: factors, recommendations: recommendations);
  }

  // Simulate crowd density (in real app, use real-time data)
  ({double score, List<String> factors}) _simulateCrowdDensity(
    double latitude,
    double longitude,
    DateTime dateTime,
  ) {
    final factors = <String>[];
    double score = 0.0;

    final hour = dateTime.hour;
    final weekday = dateTime.weekday;

    // Simulate crowd patterns
    if ((hour >= 7 && hour <= 9) || (hour >= 17 && hour <= 19)) {
      // Rush hours - more people around
      if (weekday >= 1 && weekday <= 5) {
        score = 0.1;
        factors.add('Rush hour - higher foot traffic');
      }
    } else if (hour >= 22 || hour <= 5) {
      // Late night/early morning - fewer people
      score = -0.05;
      factors.add('Low foot traffic hours');
    } else if (weekday >= 6 && (hour >= 12 && hour <= 20)) {
      // Weekend social hours
      score = 0.05;
      factors.add('Weekend social hours - moderate activity');
    }

    return (score: score, factors: factors);
  }

  // Get risk level from score
  String _getRiskLevel(double score) {
    if (score >= 0.8) return 'very_low';
    if (score >= 0.6) return 'low';
    if (score >= 0.4) return 'medium';
    if (score >= 0.2) return 'high';
    return 'very_high';
  }

  // Deduplicate recommendations
  List<String> _deduplicateRecommendations(List<String> recommendations) {
    return recommendations.toSet().toList();
  }

  // Get risk level color
  String getRiskLevelColor(String riskLevel) {
    switch (riskLevel) {
      case 'very_low':
        return '#4CAF50'; // Green
      case 'low':
        return '#8BC34A'; // Light Green
      case 'medium':
        return '#FF9800'; // Orange
      case 'high':
        return '#FF5722'; // Red Orange
      case 'very_high':
        return '#F44336'; // Red
      default:
        return '#9E9E9E'; // Grey
    }
  }

  // Get risk level description
  String getRiskLevelDescription(String riskLevel) {
    switch (riskLevel) {
      case 'very_low':
        return 'Very Safe - Ideal conditions for travel';
      case 'low':
        return 'Safe - Good conditions with minimal risk';
      case 'medium':
        return 'Moderate - Normal caution advised';
      case 'high':
        return 'Elevated Risk - Extra precautions recommended';
      case 'very_high':
        return 'High Risk - Consider alternative arrangements';
      default:
        return 'Unknown risk level';
    }
  }

  // Calculate safety trend for a location
  Future<Map<String, dynamic>> calculateSafetyTrend({
    required double latitude,
    required double longitude,
    int daysPast = 7,
  }) async {
    try {
      final scores = <double>[];
      final now = DateTime.now();

      // Calculate scores for past days
      for (int i = 0; i < daysPast; i++) {
        final date = now.subtract(Duration(days: i));
        final score = await calculateSafetyScore(
          latitude: latitude,
          longitude: longitude,
          dateTime: date,
        );
        scores.add(score.score);
      }

      final averageScore = scores.reduce((a, b) => a + b) / scores.length;
      final trend = scores.length > 1 ? scores.first - scores.last : 0.0;

      return {
        'averageScore': averageScore,
        'trend': trend, // Positive = improving, Negative = declining
        'trendDirection': trend > 0.05
            ? 'improving'
            : trend < -0.05
            ? 'declining'
            : 'stable',
        'scores': scores.reversed.toList(), // Chronological order
      };
    } catch (e) {
      debugPrint('Error calculating safety trend: $e');
      return {
        'averageScore': 0.5,
        'trend': 0.0,
        'trendDirection': 'stable',
        'scores': [],
      };
    }
  }
}
