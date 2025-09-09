class SafetyScore {
  final double score; // 0.0 to 1.0
  final String riskLevel; // 'very_low', 'low', 'medium', 'high', 'very_high'
  final List<String> factors;
  final List<String> recommendations;
  final DateTime calculatedAt;
  final Map<String, double> breakdown;

  SafetyScore({
    required this.score,
    required this.riskLevel,
    required this.factors,
    required this.recommendations,
    required this.calculatedAt,
    required this.breakdown,
  });

  Map<String, dynamic> toMap() {
    return {
      'score': score,
      'riskLevel': riskLevel,
      'factors': factors,
      'recommendations': recommendations,
      'calculatedAt': calculatedAt.toIso8601String(),
      'breakdown': breakdown,
    };
  }

  factory SafetyScore.fromMap(Map<String, dynamic> map) {
    return SafetyScore(
      score: map['score']?.toDouble() ?? 0.5,
      riskLevel: map['riskLevel'] ?? 'medium',
      factors: List<String>.from(map['factors'] ?? []),
      recommendations: List<String>.from(map['recommendations'] ?? []),
      calculatedAt: DateTime.parse(map['calculatedAt']),
      breakdown: Map<String, double>.from(map['breakdown'] ?? {}),
    );
  }
}
