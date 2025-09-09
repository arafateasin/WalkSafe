class SafetyFeedItem {
  final String id;
  final String type; // 'incident', 'safety_tip', 'alert', 'all_clear'
  final String title;
  final String description;
  final double? latitude;
  final double? longitude;
  final String? address;
  final DateTime timestamp;
  final int priority; // 1-5, 5 being highest
  final String? source; // 'user_report', 'police', 'community', 'system'
  final Map<String, dynamic>? metadata;

  SafetyFeedItem({
    required this.id,
    required this.type,
    required this.title,
    required this.description,
    this.latitude,
    this.longitude,
    this.address,
    required this.timestamp,
    required this.priority,
    this.source,
    this.metadata,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'type': type,
      'title': title,
      'description': description,
      'latitude': latitude,
      'longitude': longitude,
      'address': address,
      'timestamp': timestamp.toIso8601String(),
      'priority': priority,
      'source': source,
      'metadata': metadata,
    };
  }

  factory SafetyFeedItem.fromMap(Map<String, dynamic> map) {
    return SafetyFeedItem(
      id: map['id'] ?? '',
      type: map['type'] ?? '',
      title: map['title'] ?? '',
      description: map['description'] ?? '',
      latitude: map['latitude']?.toDouble(),
      longitude: map['longitude']?.toDouble(),
      address: map['address'],
      timestamp: DateTime.parse(map['timestamp']),
      priority: map['priority'] ?? 1,
      source: map['source'],
      metadata: map['metadata'],
    );
  }
}
