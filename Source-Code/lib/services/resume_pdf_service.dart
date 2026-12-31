import 'dart:convert';
import 'dart:typed_data';

import '../models/education_entry.dart';
import '../models/experience_entry.dart';
import '../models/project_entry.dart';
import '../models/resume_template.dart';
import '../models/skill_entry.dart';
import '../screens/resume_editor_screen.dart';

class ResumePdfService {
  static Uint8List buildResumePdf({
    required ResumeTemplate template,
    required String name,
    required String role,
    required String email,
    required String phone,
    required String location,
    required String portfolioLink,
    required String objective,
    required List<ResumeSectionConfig> sections,
    required List<EducationEntry> education,
    required List<SkillEntry> skills,
    required List<ExperienceEntry> experience,
    required List<ProjectEntry> projects,
  }) {
    final content = StringBuffer();
    const left = 50.0;
    const maxWidthChars = 86;
    var y = 780.0;

    final r = ((template.primaryColor.r * 255).round() / 255.0).toStringAsFixed(3);
    final g = ((template.primaryColor.g * 255).round() / 255.0).toStringAsFixed(3);
    final b = ((template.primaryColor.b * 255).round() / 255.0).toStringAsFixed(3);

    void addLine(
      String text, {
      double size = 10.5,
      bool bold = false,
      bool colored = false,
      double leading = 14.5,
      double indent = 0,
    }) {
      if (y < 52) return;
      final font = bold ? 'F2' : 'F1';
      final escaped = _escapePdfText(text);
      if (colored) {
        content.writeln('$r $g $b rg');
      } else {
        content.writeln('0.10 0.12 0.16 rg');
      }
      content.writeln('BT /$font ${size.toStringAsFixed(1)} Tf ${(left + indent).toStringAsFixed(1)} ${y.toStringAsFixed(1)} Td ($escaped) Tj ET');
      y -= leading;
    }

    void addWrapped(
      String text, {
      double size = 10.0,
      bool bold = false,
      double leading = 13.5,
      double indent = 0,
    }) {
      for (final line in _wrapText(text, maxWidthChars - (indent ~/ 5))) {
        addLine(line, size: size, bold: bold, leading: leading, indent: indent);
      }
    }

    void addDivider() {
      if (y < 56) return;
      content.writeln('$r $g $b RG 0.8 w $left ${y.toStringAsFixed(1)} m 545 ${y.toStringAsFixed(1)} l S');
      y -= 14;
    }

    void addSectionHeader(String title) {
      y -= 4;
      addLine(title, size: 11, bold: true, colored: true, leading: 15);
    }

    final displayName = (name.trim().isEmpty || name == 'Guest') ? 'Your Name' : name.trim();
    addLine(displayName, size: 20, bold: true, colored: true, leading: 22);

    final contactParts = <String>[
      if (role.trim().isNotEmpty) role.trim(),
      if (email.trim().isNotEmpty) email.trim(),
      if (phone.trim().isNotEmpty) phone.trim(),
      if (location.trim().isNotEmpty) location.trim(),
      if (portfolioLink.trim().isNotEmpty) portfolioLink.trim(),
    ];
    if (contactParts.isNotEmpty) {
      addWrapped(contactParts.join('  |  '), size: 9.5, leading: 13);
    }
    y -= 2;
    addDivider();

    for (final section in sections) {
      if (!section.visible || y < 65) continue;

      if (section.id == 'objective' && objective.trim().isNotEmpty) {
        addSectionHeader('CAREER OBJECTIVE');
        addWrapped(objective.trim(), size: 10, leading: 13.5);
        y -= 4;
      } else if (section.id == 'skills' && skills.isNotEmpty) {
        addSectionHeader('SKILLS');
        addWrapped(skills.map((s) => s.name).join('  •  '), size: 10, leading: 13.5);
        y -= 4;
      } else if (section.id == 'experience' && experience.isNotEmpty) {
        addSectionHeader('WORK EXPERIENCE');
        for (final exp in experience) {
          addLine(
            '${exp.jobTitle} - ${exp.company} (${exp.formattedDuration})',
            size: 10.5,
            bold: true,
            leading: 14,
          );
          for (final bullet in exp.bulletLines) {
            addWrapped('- $bullet', size: 9.8, leading: 13, indent: 8);
          }
          y -= 3;
        }
      } else if (section.id == 'projects' && projects.isNotEmpty) {
        addSectionHeader('PROJECTS');
        for (final proj in projects) {
          final stack = proj.techStack.isNotEmpty ? ' [${proj.techStack.join(', ')}]' : '';
          addLine('${proj.title}$stack', size: 10.5, bold: true, leading: 14);
          for (final bullet in proj.bulletLines) {
            addWrapped('- $bullet', size: 9.8, leading: 13, indent: 8);
          }
          y -= 3;
        }
      } else if (section.id == 'education' && education.isNotEmpty) {
        addSectionHeader('EDUCATION');
        for (final edu in education) {
          final grade = edu.formattedGrade.isNotEmpty ? ' | ${edu.formattedGrade}' : '';
          addWrapped(
            '${edu.degree} in ${edu.fieldOfStudy} - ${edu.institution} (${edu.formattedDuration})$grade',
            size: 10,
            bold: true,
            leading: 13.5,
          );
          if (edu.highlights.trim().isNotEmpty) {
            addWrapped(edu.highlights.trim(), size: 9.5, leading: 12.5, indent: 8);
          }
        }
      }
    }

    return _assemblePdfDocument(content.toString());
  }

  static String _escapePdfText(String input) {
    final asciiSafe = input
        .replaceAll('•', '-')
        .replaceAll('–', '-')
        .replaceAll('—', '-')
        .replaceAll('’', "'")
        .replaceAll('‘', "'")
        .replaceAll('“', '"')
        .replaceAll('”', '"');
    return asciiSafe
        .replaceAll('\\', '\\\\')
        .replaceAll('(', '\\(')
        .replaceAll(')', '\\)');
  }

  static List<String> _wrapText(String text, int maxChars) {
    final words = text.trim().split(RegExp(r'\s+'));
    if (words.isEmpty) return [];
    final lines = <String>[];
    var current = StringBuffer();

    for (final word in words) {
      if (current.isEmpty) {
        current.write(word);
      } else if (current.length + 1 + word.length <= maxChars) {
        current.write(' $word');
      } else {
        lines.add(current.toString());
        current = StringBuffer(word);
      }
    }
    if (current.isNotEmpty) {
      lines.add(current.toString());
    }
    return lines;
  }

  static Uint8List _assemblePdfDocument(String streamBody) {
    final streamBytes = latin1.encode(streamBody);
    final objects = <String>[
      '1 0 obj\n<< /Type /Catalog /Pages 2 0 R >>\nendobj\n',
      '2 0 obj\n<< /Type /Pages /Kids [3 0 R] /Count 1 >>\nendobj\n',
      '3 0 obj\n<< /Type /Page /Parent 2 0 R /MediaBox [0 0 595 842] /Resources << /Font << /F1 4 0 R /F2 5 0 R >> >> /Contents 6 0 R >>\nendobj\n',
      '4 0 obj\n<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica >>\nendobj\n',
      '5 0 obj\n<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica-Bold >>\nendobj\n',
      '6 0 obj\n<< /Length ${streamBytes.length} >>\nstream\n$streamBody\nendstream\nendobj\n',
    ];

    final buffer = StringBuffer('%PDF-1.4\n');
    final offsets = <int>[0];
    for (final obj in objects) {
      offsets.add(buffer.length);
      buffer.write(obj);
    }

    final xrefStart = buffer.length;
    buffer.writeln('xref');
    buffer.writeln('0 ${objects.length + 1}');
    buffer.writeln('0000000000 65535 f ');
    for (var i = 1; i < offsets.length; i++) {
      buffer.writeln('${offsets[i].toString().padLeft(10, '0')} 00000 n ');
    }
    buffer.writeln('trailer');
    buffer.writeln('<< /Size ${objects.length + 1} /Root 1 0 R >>');
    buffer.writeln('startxref');
    buffer.writeln(xrefStart);
    buffer.write('%%EOF');

    return Uint8List.fromList(latin1.encode(buffer.toString()));
  }
}
