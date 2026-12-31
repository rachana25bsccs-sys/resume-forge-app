class ExperienceEntry {
  const ExperienceEntry({
    required this.id,
    required this.jobTitle,
    required this.company,
    this.employmentType = 'Full-time',
    this.location = '',
    required this.startDate,
    this.endDate = '',
    this.isCurrent = false,
    this.achievements = '',
  });

  final String id;
  final String jobTitle;
  final String company;
  final String employmentType;
  final String location;
  final String startDate;
  final String endDate;
  final bool isCurrent;
  final String achievements;

  static const List<String> employmentTypes = <String>[
    'Full-time',
    'Internship',
    'Part-time',
    'Freelance',
    'Contract',
  ];

  String get formattedDuration {
    final endLabel = isCurrent ? 'Present' : (endDate.isEmpty ? 'Present' : endDate);
    if (startDate.isEmpty) return endLabel;
    return '$startDate – $endLabel';
  }

  List<String> get bulletLines {
    return achievements
        .split('\n')
        .map((line) => line.replaceFirst(RegExp(r'^[•\-\*]\s*'), '').trim())
        .where((line) => line.isNotEmpty)
        .toList();
  }

  ExperienceEntry copyWith({
    String? id,
    String? jobTitle,
    String? company,
    String? employmentType,
    String? location,
    String? startDate,
    String? endDate,
    bool? isCurrent,
    String? achievements,
  }) {
    return ExperienceEntry(
      id: id ?? this.id,
      jobTitle: jobTitle ?? this.jobTitle,
      company: company ?? this.company,
      employmentType: employmentType ?? this.employmentType,
      location: location ?? this.location,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
      isCurrent: isCurrent ?? this.isCurrent,
      achievements: achievements ?? this.achievements,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'jobTitle': jobTitle,
      'company': company,
      'employmentType': employmentType,
      'location': location,
      'startDate': startDate,
      'endDate': endDate,
      'isCurrent': isCurrent,
      'achievements': achievements,
    };
  }

  factory ExperienceEntry.fromJson(Map<String, dynamic> json) {
    return ExperienceEntry(
      id: json['id'] as String? ?? DateTime.now().microsecondsSinceEpoch.toString(),
      jobTitle: json['jobTitle'] as String? ?? '',
      company: json['company'] as String? ?? '',
      employmentType: json['employmentType'] as String? ?? employmentTypes.first,
      location: json['location'] as String? ?? '',
      startDate: json['startDate'] as String? ?? '',
      endDate: json['endDate'] as String? ?? '',
      isCurrent: json['isCurrent'] as bool? ?? false,
      achievements: json['achievements'] as String? ?? '',
    );
  }
}
