class SafeJourney {
  final String id;
  final String userId;
  final String destination;
  final double destinationLat;
  final double destinationLng;
  final DateTime startTime;
  final DateTime expectedArrivalTime;
  final List<String> emergencyContactIds;
  final bool isActive;
  final bool isCompleted;
  final DateTime? actualArrivalTime;
  final String? notes;
  final DateTime createdAt;

  SafeJourney({
    required this.id,
    required this.userId,
    required this.destination,
    required this.destinationLat,
    required this.destinationLng,
    required this.startTime,
    required this.expectedArrivalTime,
    required this.emergencyContactIds,
    this.isActive = true,
    this.isCompleted = false,
    this.actualArrivalTime,
    this.notes,
    required this.createdAt,
  });

  factory SafeJourney.fromMap(Map<String, dynamic> map) {
    return SafeJourney(
      id: map['id'] ?? '',
      userId: map['userId'] ?? '',
      destination: map['destination'] ?? '',
      destinationLat: (map['destinationLat'] ?? 0.0).toDouble(),
      destinationLng: (map['destinationLng'] ?? 0.0).toDouble(),
      startTime: DateTime.parse(
        map['startTime'] ?? DateTime.now().toIso8601String(),
      ),
      expectedArrivalTime: DateTime.parse(
        map['expectedArrivalTime'] ?? DateTime.now().toIso8601String(),
      ),
      emergencyContactIds: List<String>.from(map['emergencyContactIds'] ?? []),
      isActive: map['isActive'] ?? true,
      isCompleted: map['isCompleted'] ?? false,
      actualArrivalTime: map['actualArrivalTime'] != null
          ? DateTime.parse(map['actualArrivalTime'])
          : null,
      notes: map['notes'],
      createdAt: DateTime.parse(
        map['createdAt'] ?? DateTime.now().toIso8601String(),
      ),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'userId': userId,
      'destination': destination,
      'destinationLat': destinationLat,
      'destinationLng': destinationLng,
      'startTime': startTime.toIso8601String(),
      'expectedArrivalTime': expectedArrivalTime.toIso8601String(),
      'emergencyContactIds': emergencyContactIds,
      'isActive': isActive,
      'isCompleted': isCompleted,
      'actualArrivalTime': actualArrivalTime?.toIso8601String(),
      'notes': notes,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  SafeJourney copyWith({
    String? id,
    String? userId,
    String? destination,
    double? destinationLat,
    double? destinationLng,
    DateTime? startTime,
    DateTime? expectedArrivalTime,
    List<String>? emergencyContactIds,
    bool? isActive,
    bool? isCompleted,
    DateTime? actualArrivalTime,
    String? notes,
    DateTime? createdAt,
  }) {
    return SafeJourney(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      destination: destination ?? this.destination,
      destinationLat: destinationLat ?? this.destinationLat,
      destinationLng: destinationLng ?? this.destinationLng,
      startTime: startTime ?? this.startTime,
      expectedArrivalTime: expectedArrivalTime ?? this.expectedArrivalTime,
      emergencyContactIds: emergencyContactIds ?? this.emergencyContactIds,
      isActive: isActive ?? this.isActive,
      isCompleted: isCompleted ?? this.isCompleted,
      actualArrivalTime: actualArrivalTime ?? this.actualArrivalTime,
      notes: notes ?? this.notes,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
