class Tip {
  final String id;
  final String title;
  final String description;
  final String category;
  final DateTime createdAt;
  final bool isActive;
  bool isFavorite;

  Tip({
    required this.id,
    required this.title,
    required this.description,
    required this.category,
    required this.createdAt,
    this.isActive = true,
    this.isFavorite = false,
  });

  factory Tip.fromMap(Map<String, dynamic> map) {
    return Tip(
      id: map['id'] ?? '',
      title: map['title'] ?? '',
      description: map['description'] ?? '',
      category: map['category'] ?? '',
      createdAt: DateTime.parse(map['createdAt'] ?? DateTime.now().toIso8601String()),
      isActive: map['isActive'] ?? true,
      isFavorite: map['isFavorite'] ?? false,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'description': description,
      'category': category,
      'createdAt': createdAt.toIso8601String(),
      'isActive': isActive,
      'isFavorite': isFavorite,
    };
  }

  Tip copyWith({
    String? id,
    String? title,
    String? description,
    String? category,
    DateTime? createdAt,
    bool? isActive,
    bool? isFavorite,
  }) {
    return Tip(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      category: category ?? this.category,
      createdAt: createdAt ?? this.createdAt,
      isActive: isActive ?? this.isActive,
      isFavorite: isFavorite ?? this.isFavorite,
    );
  }
}

// Optional: use these categories in a dropdown
const kTipCategories = <String>[
  'All',
  'Personal Safety',
  'Online Safety',
  'Emergency Handling',
  'Travel Safety',
];
