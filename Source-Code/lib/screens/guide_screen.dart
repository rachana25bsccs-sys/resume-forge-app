import 'package:material_ui/material_ui.dart';

class _GuideSection {
  const _GuideSection({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.tint,
    required this.tips,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final Color tint;
  final List<String> tips;
}

class GuideScreen extends StatelessWidget {
  const GuideScreen({super.key});

  static const _sections = <_GuideSection>[
    _GuideSection(
      title: 'ATS Formatting Essentials',
      subtitle: 'Pass automated applicant tracking filters cleanly',
      icon: Icons.verified_outlined,
      tint: Color(0xFF0F766E),
      tips: [
        'Use standard section headings: Career Objective, Skills, Work Experience, Projects, Education.',
        'Stick to 1 page for 0–3 years of experience; 2 pages only for senior or academic CVs.',
        'Avoid tables, text boxes, or icons inside PDF text that parsers can scramble.',
      ],
    ),
    _GuideSection(
      title: 'High-Impact Bullet Formula',
      subtitle: 'Action Verb + Task + Measurable Result',
      icon: Icons.auto_awesome_outlined,
      tint: Color(0xFF1E40AF),
      tips: [
        'Start every bullet with a strong verb: Built, Led, Improved, Automated, Reduced, Launched.',
        'Quantify outcomes wherever possible (e.g., "cut API latency by 38%", "served 1,200+ users").',
        'Keep each bullet to 1–2 crisp lines so recruiters can scan in 6 seconds.',
      ],
    ),
    _GuideSection(
      title: 'Tailoring Keywords to Roles',
      subtitle: 'Boost shortlist rates for each application',
      icon: Icons.manage_search_rounded,
      tint: Color(0xFFD97706),
      tips: [
        'Paste the target Job Description into Preview → ATS to spot missing role keywords.',
        'Mirror exact tool and framework names from the posting (e.g., "REST APIs", "PostgreSQL").',
        'Save separate resume versions for different roles using Preview → Save resume.',
      ],
    ),
    _GuideSection(
      title: 'Projects & Education Tips',
      subtitle: 'Stand out as a student, fresher, or career switcher',
      icon: Icons.school_outlined,
      tint: Color(0xFF7C3AED),
      tips: [
        'List 2–3 strong projects with your exact role, tech stack tags, and GitHub/live URLs.',
        'Include CGPA/GPA only if it strengthens your profile (e.g., 7.5+ CGPA or 3.3+ GPA).',
        'Highlight relevant coursework, hackathons, or open-source contributions.',
      ],
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Resume Guide',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 28),
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(22),
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF172554), Color(0xFF1E40AF), Color(0xFF0F766E)],
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Icon(Icons.menu_book_rounded, color: Colors.white, size: 24),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Resume Playbook',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        'Practical checklists to get past ATS & win interviews',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.85),
                          fontSize: 12.5,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          for (final section in _sections) ...[
            Card(
              margin: EdgeInsets.zero,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(9),
                          decoration: BoxDecoration(
                            color: section.tint.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(section.icon, color: section.tint, size: 20),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                section.title,
                                style: theme.textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              Text(
                                section.subtitle,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: colors.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    for (final tip in section.tips)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Padding(
                              padding: const EdgeInsets.only(top: 6, right: 8),
                              child: Container(
                                width: 5,
                                height: 5,
                                decoration: BoxDecoration(
                                  color: section.tint,
                                  shape: BoxShape.circle,
                                ),
                              ),
                            ),
                            Expanded(
                              child: Text(
                                tip,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: colors.onSurfaceVariant,
                                  height: 1.4,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
          ],
        ],
      ),
    );
  }
}
