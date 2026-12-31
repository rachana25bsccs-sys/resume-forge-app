class ProjectEntry {
  const ProjectEntry({
    required this.id,
    required this.title,
    this.role = '',
    this.status = 'Completed',
    this.techStack = const <String>[],
    this.projectUrl = '',
    this.highlights = '',
  });

  final String id;
  final String title;
  final String role;
  final String status;
  final List<String> techStack;
  final String projectUrl;
  final String highlights;

  static const List<String> statuses = <String>[
    'Completed',
    'In Progress',
    'Open Source',
    'Academic',
  ];

  List<String> get bulletLines {
    return highlights
        .split('\n')
        .map((line) => line.replaceFirst(RegExp(r'^[•\-\*]\s*'), '').trim())
        .where((line) => line.isNotEmpty)
        .toList();
  }

  ProjectEntry copyWith({
    String? id,
    String? title,
    String? role,
    String? status,
    List<String>? techStack,
    String? projectUrl,
    String? highlights,
  }) {
    return ProjectEntry(
      id: id ?? this.id,
      title: title ?? this.title,
      role: role ?? this.role,
      status: status ?? this.status,
      techStack: techStack ?? this.techStack,
      projectUrl: projectUrl ?? this.projectUrl,
      highlights: highlights ?? this.highlights,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'role': role,
      'status': status,
      'techStack': techStack,
      'projectUrl': projectUrl,
      'highlights': highlights,
    };
  }

  factory ProjectEntry.fromJson(Map<String, dynamic> json) {
    final rawStack = json['techStack'];
    final parsedStack = rawStack is List
        ? rawStack.whereType<String>().where((item) => item.trim().isNotEmpty).toList()
        : <String>[];

    return ProjectEntry(
      id: json['id'] as String? ?? DateTime.now().microsecondsSinceEpoch.toString(),
      title: json['title'] as String? ?? '',
      role: json['role'] as String? ?? '',
      status: json['status'] as String? ?? statuses.first,
      techStack: parsedStack,
      projectUrl: json['projectUrl'] as String? ?? '',
      highlights: json['highlights'] as String? ?? '',
    );
  }
}
