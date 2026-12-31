class EducationEntry {
  const EducationEntry({
    required this.id,
    required this.institution,
    required this.degree,
    required this.fieldOfStudy,
    this.location = '',
    required this.startDate,
    this.endDate = '',
    this.isCurrent = false,
    this.gradeType = 'CGPA',
    this.gradeValue = '',
    this.highlights = '',
  });

  final String id;
  final String institution;
  final String degree;
  final String fieldOfStudy;
  final String location;
  final String startDate;
  final String endDate;
  final bool isCurrent;
  final String gradeType;
  final String gradeValue;
  final String highlights;

  String get formattedDuration {
    final endLabel = isCurrent ? 'Present' : (endDate.isEmpty ? 'Present' : endDate);
    if (startDate.isEmpty) return endLabel;
    return '$startDate – $endLabel';
  }

  String get formattedGrade {
    final value = gradeValue.trim();
    if (value.isEmpty) return '';
    return gradeType == 'Percentage' ? '$value%' : '$value $gradeType';
  }

  EducationEntry copyWith({
    String? id,
    String? institution,
    String? degree,
    String? fieldOfStudy,
    String? location,
    String? startDate,
    String? endDate,
    bool? isCurrent,
    String? gradeType,
    String? gradeValue,
    String? highlights,
  }) {
    return EducationEntry(
      id: id ?? this.id,
      institution: institution ?? this.institution,
      degree: degree ?? this.degree,
      fieldOfStudy: fieldOfStudy ?? this.fieldOfStudy,
      location: location ?? this.location,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
      isCurrent: isCurrent ?? this.isCurrent,
      gradeType: gradeType ?? this.gradeType,
      gradeValue: gradeValue ?? this.gradeValue,
      highlights: highlights ?? this.highlights,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'institution': institution,
      'degree': degree,
      'fieldOfStudy': fieldOfStudy,
      'location': location,
      'startDate': startDate,
      'endDate': endDate,
      'isCurrent': isCurrent,
      'gradeType': gradeType,
      'gradeValue': gradeValue,
      'highlights': highlights,
    };
  }

  factory EducationEntry.fromJson(Map<String, dynamic> json) {
    return EducationEntry(
      id: json['id'] as String? ?? DateTime.now().microsecondsSinceEpoch.toString(),
      institution: json['institution'] as String? ?? '',
      degree: json['degree'] as String? ?? '',
      fieldOfStudy: json['fieldOfStudy'] as String? ?? '',
      location: json['location'] as String? ?? '',
      startDate: json['startDate'] as String? ?? '',
      endDate: json['endDate'] as String? ?? '',
      isCurrent: json['isCurrent'] as bool? ?? false,
      gradeType: json['gradeType'] as String? ?? 'CGPA',
      gradeValue: json['gradeValue'] as String? ?? '',
      highlights: json['highlights'] as String? ?? '',
    );
  }
}
