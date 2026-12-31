import 'package:material_ui/material_ui.dart';

enum TemplateLayout {
  singleColumn,
  sidebarLeft,
  splitHeader,
  accentTop,
  compactGrid,
}

class ResumeTemplate {
  const ResumeTemplate({
    required this.id,
    required this.name,
    required this.category,
    required this.layout,
    required this.primaryColor,
    required this.accentColor,
    required this.atsScore,
    required this.pageHint,
    required this.description,
    required this.bestFor,
  });

  final String id;
  final String name;
  final String category;
  final TemplateLayout layout;
  final Color primaryColor;
  final Color accentColor;
  final int atsScore;
  final String pageHint;
  final String description;
  final String bestFor;

  static const List<String> categories = <String>[
    'All',
    'ATS Classic',
    'Modern',
    'Minimal',
    'Creative',
    'Executive',
    'Academic',
  ];

  static const List<ResumeTemplate> catalog = <ResumeTemplate>[
    ResumeTemplate(
      id: 'executive_classic',
      name: 'Executive Classic',
      category: 'Executive',
      layout: TemplateLayout.singleColumn,
      primaryColor: Color(0xFF1E3A8A),
      accentColor: Color(0xFF2563EB),
      atsScore: 97,
      pageHint: '1–2 Pages',
      description: 'Crisp single-column hierarchy built for senior clarity and maximum ATS parsing.',
      bestFor: 'Managers, Analysts, Consultants',
    ),
    ResumeTemplate(
      id: 'modern_tech',
      name: 'Modern Tech',
      category: 'Modern',
      layout: TemplateLayout.sidebarLeft,
      primaryColor: Color(0xFF0F766E),
      accentColor: Color(0xFF14B8A6),
      atsScore: 93,
      pageHint: '1 Page',
      description: 'Balanced two-column layout spotlighting skills, tools, and engineering projects.',
      bestFor: 'Software Engineers, Mobile Devs',
    ),
    ResumeTemplate(
      id: 'clean_minimal',
      name: 'Clean Minimal',
      category: 'Minimal',
      layout: TemplateLayout.singleColumn,
      primaryColor: Color(0xFF334155),
      accentColor: Color(0xFF64748B),
      atsScore: 98,
      pageHint: '1 Page',
      description: 'Generous whitespace and restrained dividers that keep every metric effortless to scan.',
      bestFor: 'Freshers, Interns, General Roles',
    ),
    ResumeTemplate(
      id: 'forge_amber',
      name: 'Forge Amber',
      category: 'Creative',
      layout: TemplateLayout.sidebarLeft,
      primaryColor: Color(0xFFD97706),
      accentColor: Color(0xFFF59E0B),
      atsScore: 89,
      pageHint: '1 Page',
      description: 'Warm accent sidebar adding personality while keeping core experience clean and structured.',
      bestFor: 'Designers, Marketers, Product',
    ),
    ResumeTemplate(
      id: 'silicon_split',
      name: 'Silicon Split',
      category: 'Modern',
      layout: TemplateLayout.splitHeader,
      primaryColor: Color(0xFF4338CA),
      accentColor: Color(0xFF6366F1),
      atsScore: 95,
      pageHint: '1 Page',
      description: 'Bold split header separating contact links from your role summary and key wins.',
      bestFor: 'Full-Stack, DevOps, AI/ML',
    ),
    ResumeTemplate(
      id: 'academic_cv',
      name: 'Academic CV',
      category: 'Academic',
      layout: TemplateLayout.singleColumn,
      primaryColor: Color(0xFF881337),
      accentColor: Color(0xFFBE123C),
      atsScore: 96,
      pageHint: '2+ Pages',
      description: 'Structured layout tailored for education honors, publications, labs, and teaching.',
      bestFor: 'Researchers, Grad School, Lecturers',
    ),
    ResumeTemplate(
      id: 'emerald_compact',
      name: 'Emerald Compact',
      category: 'ATS Classic',
      layout: TemplateLayout.compactGrid,
      primaryColor: Color(0xFF047857),
      accentColor: Color(0xFF10B981),
      atsScore: 96,
      pageHint: '1 Page',
      description: 'High-density grid packing internships, skills, and coursework onto one crisp sheet.',
      bestFor: 'Campus Placements, QA, Operations',
    ),
    ResumeTemplate(
      id: 'nordic_breeze',
      name: 'Nordic Breeze',
      category: 'Minimal',
      layout: TemplateLayout.accentTop,
      primaryColor: Color(0xFF0369A1),
      accentColor: Color(0xFF0EA5E9),
      atsScore: 94,
      pageHint: '1 Page',
      description: 'Airy top-accent bar with calm typography ideal for clean modern storytelling.',
      bestFor: 'UX Writers, Support, Business Ops',
    ),
    ResumeTemplate(
      id: 'studio_violet',
      name: 'Studio Violet',
      category: 'Creative',
      layout: TemplateLayout.splitHeader,
      primaryColor: Color(0xFF6D28D9),
      accentColor: Color(0xFF8B5CF6),
      atsScore: 88,
      pageHint: '1 Page',
      description: 'Expressive studio styling made for portfolio-heavy roles and creative technologists.',
      bestFor: 'Frontend, UI/UX, Media Creators',
    ),
    ResumeTemplate(
      id: 'apex_corporate',
      name: 'Apex Corporate',
      category: 'ATS Classic',
      layout: TemplateLayout.accentTop,
      primaryColor: Color(0xFF1F2937),
      accentColor: Color(0xFF4B5563),
      atsScore: 97,
      pageHint: '1–2 Pages',
      description: 'Timeless monochrome executive bar engineered for enterprise and banking portals.',
      bestFor: 'Finance, HR, Enterprise IT',
    ),
  ];

  static ResumeTemplate byId(String? id) {
    return catalog.firstWhere(
      (t) => t.id == id,
      orElse: () => catalog.first,
    );
  }
}
