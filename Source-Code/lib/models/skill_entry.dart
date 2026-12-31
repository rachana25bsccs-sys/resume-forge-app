class SkillEntry {
  const SkillEntry({
    required this.id,
    required this.name,
    required this.category,
    this.proficiency = 3,
  });

  final String id;
  final String name;
  final String category;

  /// 1 = Beginner, 2 = Intermediate, 3 = Advanced, 4 = Expert
  final int proficiency;

  static const List<String> categories = <String>[
    'Technical',
    'Tools & Frameworks',
    'Soft Skills',
    'Languages',
  ];

  String get proficiencyLabel => switch (proficiency) {
        1 => 'Beginner',
        2 => 'Intermediate',
        3 => 'Advanced',
        _ => 'Expert',
      };

  SkillEntry copyWith({
    String? id,
    String? name,
    String? category,
    int? proficiency,
  }) {
    return SkillEntry(
      id: id ?? this.id,
      name: name ?? this.name,
      category: category ?? this.category,
      proficiency: proficiency ?? this.proficiency,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'category': category,
      'proficiency': proficiency,
    };
  }

  factory SkillEntry.fromJson(Map<String, dynamic> json) {
    final rawLevel = json['proficiency'];
    final parsedLevel = rawLevel is int ? rawLevel.clamp(1, 4) : 3;
    return SkillEntry(
      id: json['id'] as String? ?? DateTime.now().microsecondsSinceEpoch.toString(),
      name: json['name'] as String? ?? '',
      category: json['category'] as String? ?? categories.first,
      proficiency: parsedLevel,
    );
  }
}
