class IncidentReport {
  final String id;
  final String userId;
  final String? reporterName; // Optional for anonymous reports
  final String title;
  final String description;
  final String
  category; // 'harassment', 'theft', 'violence', 'unsafe_area', 'other'
  final double latitude;
  final double longitude;
  final String? address;
  final DateTime incidentTime;
  final List<String> imageUrls;
  final String? audioUrl;
  final int severity; // 1-5 scale
  final bool isAnonymous;
  final bool isVerified;
  final int upvotes;
  final int downvotes;
  final List<String> tags;
  final DateTime createdAt;
  final DateTime updatedAt;

  IncidentReport({
    required this.id,
    required this.userId,
    this.reporterName,
    required this.title,
    required this.description,
    required this.category,
    required this.latitude,
    required this.longitude,
    this.address,
    required this.incidentTime,
    this.imageUrls = const [],
    this.audioUrl,
    required this.severity,
    this.isAnonymous = false,
    this.isVerified = false,
    this.upvotes = 0,
    this.downvotes = 0,
    this.tags = const [],
    required this.createdAt,
    required this.updatedAt,
  });

  factory IncidentReport.fromMap(Map<String, dynamic> map) {
    return IncidentReport(
      id: map['id'] ?? '',
      userId: map['userId'] ?? '',
      reporterName: map['reporterName'],
      title: map['title'] ?? '',
      description: map['description'] ?? '',
      category: map['category'] ?? '',
      latitude: (map['latitude'] ?? 0.0).toDouble(),
      longitude: (map['longitude'] ?? 0.0).toDouble(),
      address: map['address'],
      incidentTime: DateTime.parse(
        map['incidentTime'] ?? DateTime.now().toIso8601String(),
      ),
      imageUrls: List<String>.from(map['imageUrls'] ?? []),
      audioUrl: map['audioUrl'],
      severity: map['severity'] ?? 1,
      isAnonymous: map['isAnonymous'] ?? false,
      isVerified: map['isVerified'] ?? false,
      upvotes: map['upvotes'] ?? 0,
      downvotes: map['downvotes'] ?? 0,
      tags: List<String>.from(map['tags'] ?? []),
      createdAt: DateTime.parse(
        map['createdAt'] ?? DateTime.now().toIso8601String(),
      ),
      updatedAt: DateTime.parse(
        map['updatedAt'] ?? DateTime.now().toIso8601String(),
      ),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'userId': userId,
      'reporterName': reporterName,
      'title': title,
      'description': description,
      'category': category,
      'latitude': latitude,
      'longitude': longitude,
      'address': address,
      'incidentTime': incidentTime.toIso8601String(),
      'imageUrls': imageUrls,
      'audioUrl': audioUrl,
      'severity': severity,
      'isAnonymous': isAnonymous,
      'isVerified': isVerified,
      'upvotes': upvotes,
      'downvotes': downvotes,
      'tags': tags,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
    };
  }
}

class SafetyRating {
  final String id;
  final String userId;
  final String? userName;
  final double latitude;
  final double longitude;
  final String? address;
  final int rating; // 1-5 stars
  final String? comment;
  final String category; // 'lighting', 'crowds', 'police_presence', 'general'
  final List<String> tags;
  final DateTime createdAt;

  SafetyRating({
    required this.id,
    required this.userId,
    this.userName,
    required this.latitude,
    required this.longitude,
    this.address,
    required this.rating,
    this.comment,
    required this.category,
    this.tags = const [],
    required this.createdAt,
  });

  factory SafetyRating.fromMap(Map<String, dynamic> map) {
    return SafetyRating(
      id: map['id'] ?? '',
      userId: map['userId'] ?? '',
      userName: map['userName'],
      latitude: (map['latitude'] ?? 0.0).toDouble(),
      longitude: (map['longitude'] ?? 0.0).toDouble(),
      address: map['address'],
      rating: map['rating'] ?? 1,
      comment: map['comment'],
      category: map['category'] ?? 'general',
      tags: List<String>.from(map['tags'] ?? []),
      createdAt: DateTime.parse(
        map['createdAt'] ?? DateTime.now().toIso8601String(),
      ),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'userId': userId,
      'userName': userName,
      'latitude': latitude,
      'longitude': longitude,
      'address': address,
      'rating': rating,
      'comment': comment,
      'category': category,
      'tags': tags,
      'createdAt': createdAt.toIso8601String(),
    };
  }
}

class GeofenceAlert {
  final String id;
  final String userId;
  final String name;
  final double centerLat;
  final double centerLng;
  final double radius; // in meters
  final String type; // 'safe_zone', 'danger_zone', 'home', 'work'
  final bool isActive;
  final bool notifyOnEnter;
  final bool notifyOnExit;
  final List<String> emergencyContactIds;
  final DateTime createdAt;

  GeofenceAlert({
    required this.id,
    required this.userId,
    required this.name,
    required this.centerLat,
    required this.centerLng,
    required this.radius,
    required this.type,
    this.isActive = true,
    this.notifyOnEnter = true,
    this.notifyOnExit = true,
    this.emergencyContactIds = const [],
    required this.createdAt,
  });

  factory GeofenceAlert.fromMap(Map<String, dynamic> map) {
    return GeofenceAlert(
      id: map['id'] ?? '',
      userId: map['userId'] ?? '',
      name: map['name'] ?? '',
      centerLat: (map['centerLat'] ?? 0.0).toDouble(),
      centerLng: (map['centerLng'] ?? 0.0).toDouble(),
      radius: (map['radius'] ?? 100.0).toDouble(),
      type: map['type'] ?? 'safe_zone',
      isActive: map['isActive'] ?? true,
      notifyOnEnter: map['notifyOnEnter'] ?? true,
      notifyOnExit: map['notifyOnExit'] ?? true,
      emergencyContactIds: List<String>.from(map['emergencyContactIds'] ?? []),
      createdAt: DateTime.parse(
        map['createdAt'] ?? DateTime.now().toIso8601String(),
      ),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'userId': userId,
      'name': name,
      'centerLat': centerLat,
      'centerLng': centerLng,
      'radius': radius,
      'type': type,
      'isActive': isActive,
      'notifyOnEnter': notifyOnEnter,
      'notifyOnExit': notifyOnExit,
      'emergencyContactIds': emergencyContactIds,
      'createdAt': createdAt.toIso8601String(),
    };
  }
}
