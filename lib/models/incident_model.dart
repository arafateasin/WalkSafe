class IncidentReport {
  final String id;
  final String userId;
  final String title;
  final String description;
  final String
  type; // 'unsafe_area', 'crime', 'harassment', 'poor_lighting', 'safe_spot'
  final double latitude;
  final double longitude;
  final String? address;
  final DateTime timestamp;
  final List<String> tags;
  final int severity; // 1-5 scale
  final bool isAnonymous;
  final bool isVerified;
  final int upvotes;
  final int downvotes;
  final List<String> photos; // URLs to uploaded photos
  final DateTime createdAt;
  final DateTime? resolvedAt;

  IncidentReport({
    required this.id,
    required this.userId,
    required this.title,
    required this.description,
    required this.type,
    required this.latitude,
    required this.longitude,
    this.address,
    required this.timestamp,
    this.tags = const [],
    required this.severity,
    this.isAnonymous = false,
    this.isVerified = false,
    this.upvotes = 0,
    this.downvotes = 0,
    this.photos = const [],
    required this.createdAt,
    this.resolvedAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'userId': isAnonymous ? 'anonymous' : userId,
      'title': title,
      'description': description,
      'type': type,
      'latitude': latitude,
      'longitude': longitude,
      'address': address,
      'timestamp': timestamp.toIso8601String(),
      'tags': tags,
      'severity': severity,
      'isAnonymous': isAnonymous,
      'isVerified': isVerified,
      'upvotes': upvotes,
      'downvotes': downvotes,
      'photos': photos,
      'createdAt': createdAt.toIso8601String(),
      'resolvedAt': resolvedAt?.toIso8601String(),
    };
  }

  factory IncidentReport.fromMap(Map<String, dynamic> map) {
    return IncidentReport(
      id: map['id'] ?? '',
      userId: map['userId'] ?? '',
      title: map['title'] ?? '',
      description: map['description'] ?? '',
      type: map['type'] ?? '',
      latitude: (map['latitude'] ?? 0.0).toDouble(),
      longitude: (map['longitude'] ?? 0.0).toDouble(),
      address: map['address'],
      timestamp: DateTime.parse(map['timestamp']),
      tags: List<String>.from(map['tags'] ?? []),
      severity: map['severity'] ?? 1,
      isAnonymous: map['isAnonymous'] ?? false,
      isVerified: map['isVerified'] ?? false,
      upvotes: map['upvotes'] ?? 0,
      downvotes: map['downvotes'] ?? 0,
      photos: List<String>.from(map['photos'] ?? []),
      createdAt: DateTime.parse(map['createdAt']),
      resolvedAt: map['resolvedAt'] != null
          ? DateTime.parse(map['resolvedAt'])
          : null,
    );
  }

  IncidentReport copyWith({
    String? id,
    String? userId,
    String? title,
    String? description,
    String? type,
    double? latitude,
    double? longitude,
    String? address,
    DateTime? timestamp,
    List<String>? tags,
    int? severity,
    bool? isAnonymous,
    bool? isVerified,
    int? upvotes,
    int? downvotes,
    List<String>? photos,
    DateTime? createdAt,
    DateTime? resolvedAt,
  }) {
    return IncidentReport(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      title: title ?? this.title,
      description: description ?? this.description,
      type: type ?? this.type,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      address: address ?? this.address,
      timestamp: timestamp ?? this.timestamp,
      tags: tags ?? this.tags,
      severity: severity ?? this.severity,
      isAnonymous: isAnonymous ?? this.isAnonymous,
      isVerified: isVerified ?? this.isVerified,
      upvotes: upvotes ?? this.upvotes,
      downvotes: downvotes ?? this.downvotes,
      photos: photos ?? this.photos,
      createdAt: createdAt ?? this.createdAt,
      resolvedAt: resolvedAt ?? this.resolvedAt,
    );
  }
}

class SafetyRating {
  final String id;
  final String userId;
  final double latitude;
  final double longitude;
  final String? address;
  final int rating; // 1-5 stars
  final String? review;
  final List<String>
  safetyFeatures; // 'good_lighting', 'police_presence', 'busy_area', etc.
  final String timeOfDay; // 'morning', 'afternoon', 'evening', 'night'
  final DateTime createdAt;

  SafetyRating({
    required this.id,
    required this.userId,
    required this.latitude,
    required this.longitude,
    this.address,
    required this.rating,
    this.review,
    this.safetyFeatures = const [],
    required this.timeOfDay,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'userId': userId,
      'latitude': latitude,
      'longitude': longitude,
      'address': address,
      'rating': rating,
      'review': review,
      'safetyFeatures': safetyFeatures,
      'timeOfDay': timeOfDay,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  factory SafetyRating.fromMap(Map<String, dynamic> map) {
    return SafetyRating(
      id: map['id'] ?? '',
      userId: map['userId'] ?? '',
      latitude: (map['latitude'] ?? 0.0).toDouble(),
      longitude: (map['longitude'] ?? 0.0).toDouble(),
      address: map['address'],
      rating: map['rating'] ?? 1,
      review: map['review'],
      safetyFeatures: List<String>.from(map['safetyFeatures'] ?? []),
      timeOfDay: map['timeOfDay'] ?? 'day',
      createdAt: DateTime.parse(map['createdAt']),
    );
  }
}

class GeofenceZone {
  final String id;
  final String userId;
  final String name;
  final String type; // 'safe_zone', 'danger_zone', 'home', 'work'
  final double centerLat;
  final double centerLng;
  final double radius; // in meters
  final bool notifyOnEnter;
  final bool notifyOnExit;
  final List<String> emergencyContactIds;
  final bool isActive;
  final DateTime createdAt;

  GeofenceZone({
    required this.id,
    required this.userId,
    required this.name,
    required this.type,
    required this.centerLat,
    required this.centerLng,
    required this.radius,
    this.notifyOnEnter = true,
    this.notifyOnExit = true,
    this.emergencyContactIds = const [],
    this.isActive = true,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'userId': userId,
      'name': name,
      'type': type,
      'centerLat': centerLat,
      'centerLng': centerLng,
      'radius': radius,
      'notifyOnEnter': notifyOnEnter,
      'notifyOnExit': notifyOnExit,
      'emergencyContactIds': emergencyContactIds,
      'isActive': isActive,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  factory GeofenceZone.fromMap(Map<String, dynamic> map) {
    return GeofenceZone(
      id: map['id'] ?? '',
      userId: map['userId'] ?? '',
      name: map['name'] ?? '',
      type: map['type'] ?? '',
      centerLat: (map['centerLat'] ?? 0.0).toDouble(),
      centerLng: (map['centerLng'] ?? 0.0).toDouble(),
      radius: (map['radius'] ?? 100.0).toDouble(),
      notifyOnEnter: map['notifyOnEnter'] ?? true,
      notifyOnExit: map['notifyOnExit'] ?? true,
      emergencyContactIds: List<String>.from(map['emergencyContactIds'] ?? []),
      isActive: map['isActive'] ?? true,
      createdAt: DateTime.parse(map['createdAt']),
    );
  }
}
