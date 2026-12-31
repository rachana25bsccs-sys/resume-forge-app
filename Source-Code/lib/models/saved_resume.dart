class SavedResume {
  const SavedResume({
    required this.id,
    required this.title,
    required this.updatedAtIso,
    required this.templateId,
    required this.atsScore,
    required this.snapshot,
  });

  final String id;
  final String title;
  final String updatedAtIso;
  final String templateId;
  final int atsScore;
  final Map<String, dynamic> snapshot;

  String get formattedDate {
    final parsed = DateTime.tryParse(updatedAtIso);
    if (parsed == null) return 'Saved locally';
    final local = parsed.toLocal();
    final hh = local.hour.toString().padLeft(2, '0');
    final mm = local.minute.toString().padLeft(2, '0');
    return '${local.day}/${local.month}/${local.year} • $hh:$mm';
  }

  SavedResume copyWith({
    String? title,
    String? updatedAtIso,
    String? templateId,
    int? atsScore,
    Map<String, dynamic>? snapshot,
  }) {
    return SavedResume(
      id: id,
      title: title ?? this.title,
      updatedAtIso: updatedAtIso ?? this.updatedAtIso,
      templateId: templateId ?? this.templateId,
      atsScore: atsScore ?? this.atsScore,
      snapshot: snapshot ?? this.snapshot,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'updatedAtIso': updatedAtIso,
        'templateId': templateId,
        'atsScore': atsScore,
        'snapshot': snapshot,
      };

  factory SavedResume.fromJson(Map<String, dynamic> json) {
    final rawSnapshot = json['snapshot'];
    return SavedResume(
      id: json['id'] as String? ?? DateTime.now().microsecondsSinceEpoch.toString(),
      title: json['title'] as String? ?? 'Untitled Resume',
      updatedAtIso: json['updatedAtIso'] as String? ?? '',
      templateId: json['templateId'] as String? ?? 'executive_classic',
      atsScore: json['atsScore'] as int? ?? 0,
      snapshot: rawSnapshot is Map<String, dynamic>
          ? rawSnapshot
          : <String, dynamic>{},
    );
  }
}
