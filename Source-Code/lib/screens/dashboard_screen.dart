import 'package:material_ui/material_ui.dart';

class _TemplatePreview {
  const _TemplatePreview({
    required this.name,
    required this.subtitle,
    required this.tag,
    required this.accent,
    required this.twoColumn,
  });

  final String name;
  final String subtitle;
  final String tag;
  final Color accent;
  final bool twoColumn;
}

class _DraftSummary {
  const _DraftSummary({
    required this.title,
    required this.role,
    required this.updated,
    required this.progress,
    required this.atsScore,
    required this.templateName,
  });

  final String title;
  final String role;
  final String updated;
  final double progress;
  final int atsScore;
  final String templateName;
}

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({
    super.key,
    required this.onCreateResume,
    required this.onOpenResumes,
    required this.onOpenGuide,
    required this.onToggleTheme,
    required this.isDarkMode,
    this.onOpenAtsCheck,
    this.onOpenTemplates,
    this.onSignOut,
    this.userName,
    this.activeTemplateName = 'Executive Classic',
    this.templateCount = 18,
  });

  final VoidCallback onCreateResume;
  final VoidCallback onOpenResumes;
  final VoidCallback onOpenGuide;
  final VoidCallback onToggleTheme;
  final VoidCallback? onOpenAtsCheck;
  final ValueChanged<BuildContext>? onOpenTemplates;
  final VoidCallback? onSignOut;
  final String? userName;
  final String activeTemplateName;
  final int templateCount;
  final bool isDarkMode;

  static const _templates = <_TemplatePreview>[
    _TemplatePreview(
      name: 'Executive',
      subtitle: 'Single column, crisp serif hierarchy',
      tag: 'ATS 96%',
      accent: Color(0xFF1E3A8A),
      twoColumn: false,
    ),
    _TemplatePreview(
      name: 'Modern Tech',
      subtitle: 'Compact layout for engineers',
      tag: 'Popular',
      accent: Color(0xFF0F766E),
      twoColumn: true,
    ),
    _TemplatePreview(
      name: 'Minimalist',
      subtitle: 'Airy spacing and clean rules',
      tag: '1-Page',
      accent: Color(0xFF475569),
      twoColumn: false,
    ),
    _TemplatePreview(
      name: 'Creative',
      subtitle: 'Warm accent sidebar for portfolios',
      tag: 'Standout',
      accent: Color(0xFFD97706),
      twoColumn: true,
    ),
  ];

  static const _recentDrafts = <_DraftSummary>[
    _DraftSummary(
      title: 'Software Engineer Resume',
      role: 'Full-Stack • Flutter & Node.js',
      updated: 'Sample draft',
      progress: 0.85,
      atsScore: 92,
      templateName: 'Modern Tech',
    ),
    _DraftSummary(
      title: 'Campus Placement CV',
      role: 'B.Sc. Computer Science Fresher',
      updated: 'Sample draft',
      progress: 0.6,
      atsScore: 78,
      templateName: 'Minimalist',
    ),
  ];

  void _showComingSoon(BuildContext context, String label) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('$label will be available in an upcoming milestone.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
        children: [
          _HeaderBar(
            isDarkMode: isDarkMode,
            onToggleTheme: onToggleTheme,
            onSignOut: onSignOut,
            userName: userName,
          ),
          const SizedBox(height: 18),
          _HeroCard(
            onCreateResume: onCreateResume,
            onBrowseTemplates: () {
              if (onOpenTemplates != null) {
                onOpenTemplates!(context);
              } else {
                _showComingSoon(context, 'Template gallery');
              }
            },
          ),
          const SizedBox(height: 18),
          _StatsRow(
            savedCount: '2',
            avgAts: '85%',
            templateCount: '$templateCount',
          ),
          const SizedBox(height: 24),
          Text(
            'Quick actions',
            style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 12),
          _QuickActionsGrid(
            onNewResume: onCreateResume,
            onAtsCheck: onOpenAtsCheck ?? () => _showComingSoon(context, 'ATS readiness check'),
            onTemplates: () {
              if (onOpenTemplates != null) {
                onOpenTemplates!(context);
              } else {
                _showComingSoon(context, 'Full template picker');
              }
            },
            onExportPdf: () => _showComingSoon(context, 'PDF export'),
          ),
          const SizedBox(height: 26),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Featured templates',
                style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
              ),
              TextButton(
                onPressed: () {
                  if (onOpenTemplates != null) {
                    onOpenTemplates!(context);
                  } else {
                    onCreateResume();
                  }
                },
                child: Text('Browse all $templateCount'),
              ),
            ],
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 214,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: _templates.length,
              separatorBuilder: (_, _) => const SizedBox(width: 12),
              itemBuilder: (context, index) {
                final template = _templates[index];
                return _TemplateCard(
                  template: template,
                  onTap: () {
                    ScaffoldMessenger.of(context)
                      ..hideCurrentSnackBar()
                      ..showSnackBar(
                        SnackBar(
                          content: Text('${template.name} template selected.'),
                          behavior: SnackBarBehavior.floating,
                        ),
                      );
                    onCreateResume();
                  },
                );
              },
            ),
          ),
          const SizedBox(height: 26),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Recent resumes',
                style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
              ),
              TextButton(
                onPressed: onOpenResumes,
                child: const Text('View all'),
              ),
            ],
          ),
          const SizedBox(height: 8),
          for (final draft in _recentDrafts) ...[
            _DraftCard(
              draft: draft,
              onTap: onCreateResume,
            ),
            const SizedBox(height: 10),
          ],
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: colors.secondaryContainer.withValues(alpha: isDarkMode ? 0.35 : 0.65),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: colors.secondary.withValues(alpha: 0.25),
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: colors.secondary.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(Icons.lightbulb_outline, color: colors.secondary),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'ATS writing tip',
                        style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Lead experience bullets with strong action verbs and quantify impact (e.g., reduced load time by 38%).',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colors.onSurfaceVariant,
                          height: 1.4,
                        ),
                      ),
                      const SizedBox(height: 8),
                      GestureDetector(
                        onTap: onOpenGuide,
                        child: Text(
                          'Open Resume Guide →',
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: colors.primary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _HeaderBar extends StatelessWidget {
  const _HeaderBar({
    required this.isDarkMode,
    required this.onToggleTheme,
    this.onSignOut,
    this.userName,
  });

  final bool isDarkMode;
  final VoidCallback onToggleTheme;
  final VoidCallback? onSignOut;
  final String? userName;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final subtitle = (userName != null && userName!.trim().isNotEmpty)
        ? 'Welcome, ${userName!.trim()}'
        : 'Craft job-ready resumes offline';

    return Row(
      children: [
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF1E3A8A), Color(0xFF2563EB)],
            ),
            borderRadius: BorderRadius.circular(14),
          ),
          child: const Icon(Icons.description_rounded, color: Colors.white, size: 22),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Resume Forge',
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.4,
                ),
              ),
              Text(
                subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall?.copyWith(color: colors.onSurfaceVariant),
              ),
            ],
          ),
        ),
        IconButton.filledTonal(
          onPressed: onToggleTheme,
          tooltip: isDarkMode ? 'Switch to light mode' : 'Switch to dark mode',
          icon: Icon(isDarkMode ? Icons.light_mode_outlined : Icons.dark_mode_outlined),
        ),
        if (onSignOut != null) ...[
          const SizedBox(width: 6),
          IconButton.filledTonal(
            onPressed: onSignOut,
            tooltip: 'Sign out',
            icon: const Icon(Icons.logout_rounded),
          ),
        ],
      ],
    );
  }
}

class _HeroCard extends StatelessWidget {
  const _HeroCard({
    required this.onCreateResume,
    required this.onBrowseTemplates,
  });

  final VoidCallback onCreateResume;
  final VoidCallback onBrowseTemplates;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(26),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF172554), Color(0xFF1E40AF), Color(0xFF0F766E)],
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF1E3A8A).withValues(alpha: 0.25),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(999),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.verified_outlined, color: Color(0xFFFCD34D), size: 15),
                SizedBox(width: 6),
                Text(
                  'ATS-FRIENDLY • OFFLINE-FIRST',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.6,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'Build a resume that gets shortlisted',
            style: TextStyle(
              color: Colors.white,
              fontSize: 25,
              height: 1.18,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Pick a clean layout, add your experience once, and tailor drafts for every role right on your device.',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.84),
              fontSize: 13.5,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 20),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              FilledButton.icon(
                onPressed: onCreateResume,
                style: FilledButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: const Color(0xFF1E3A8A),
                  padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                ),
                icon: const Icon(Icons.add_circle_outline, size: 19),
                label: const Text(
                  'Create resume',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
              OutlinedButton.icon(
                onPressed: onBrowseTemplates,
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.white,
                  side: BorderSide(color: Colors.white.withValues(alpha: 0.4)),
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                ),
                icon: const Icon(Icons.layers_outlined, size: 18),
                label: const Text('Templates'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _StatsRow extends StatelessWidget {
  const _StatsRow({
    required this.savedCount,
    required this.avgAts,
    required this.templateCount,
  });

  final String savedCount;
  final String avgAts;
  final String templateCount;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _StatCard(
            label: 'Drafts',
            value: savedCount,
            icon: Icons.folder_copy_outlined,
            tint: const Color(0xFF2563EB),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _StatCard(
            label: 'Avg. ATS',
            value: avgAts,
            icon: Icons.analytics_outlined,
            tint: const Color(0xFF0F766E),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _StatCard(
            label: 'Templates',
            value: templateCount,
            icon: Icons.dashboard_customize_outlined,
            tint: const Color(0xFFD97706),
          ),
        ),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.tint,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color tint;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(7),
              decoration: BoxDecoration(
                color: tint.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, size: 17, color: tint),
            ),
            const SizedBox(height: 10),
            Text(
              value,
              style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
            ),
            Text(
              label,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _QuickActionsGrid extends StatelessWidget {
  const _QuickActionsGrid({
    required this.onNewResume,
    required this.onAtsCheck,
    required this.onTemplates,
    required this.onExportPdf,
  });

  final VoidCallback onNewResume;
  final VoidCallback onAtsCheck;
  final VoidCallback onTemplates;
  final VoidCallback onExportPdf;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _QuickActionTile(
                icon: Icons.edit_document,
                title: 'New resume',
                subtitle: 'Guided sections',
                tint: const Color(0xFF1E40AF),
                onTap: onNewResume,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _QuickActionTile(
                icon: Icons.fact_check_outlined,
                title: 'ATS check',
                subtitle: 'Keyword score',
                tint: const Color(0xFF0F766E),
                onTap: onAtsCheck,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _QuickActionTile(
                icon: Icons.style_outlined,
                title: 'Templates',
                subtitle: '4 clean layouts',
                tint: const Color(0xFFD97706),
                onTap: onTemplates,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _QuickActionTile(
                icon: Icons.picture_as_pdf_outlined,
                title: 'Export PDF',
                subtitle: 'Print-ready A4',
                tint: const Color(0xFF7C3AED),
                onTap: onExportPdf,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _QuickActionTile extends StatelessWidget {
  const _QuickActionTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.tint,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final Color tint;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: tint.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, size: 20, color: tint),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                    ),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TemplateCard extends StatelessWidget {
  const _TemplateCard({
    required this.template,
    required this.onTap,
  });

  final _TemplatePreview template;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SizedBox(
      width: 158,
      child: Card(
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF8FAFC),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.black.withValues(alpha: 0.06)),
                    ),
                    child: template.twoColumn
                        ? _TwoColumnSkeleton(accent: template.accent)
                        : _SingleColumnSkeleton(accent: template.accent),
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        template.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: template.accent.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        template.tag,
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: template.accent,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  template.subtitle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                    height: 1.25,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SingleColumnSkeleton extends StatelessWidget {
  const _SingleColumnSkeleton({required this.accent});

  final Color accent;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(height: 9, width: 64, decoration: BoxDecoration(color: accent, borderRadius: BorderRadius.circular(4))),
        const SizedBox(height: 4),
        Container(height: 4, width: 42, decoration: BoxDecoration(color: Colors.blueGrey.shade200, borderRadius: BorderRadius.circular(2))),
        const SizedBox(height: 10),
        Container(height: 3, width: double.infinity, color: accent.withValues(alpha: 0.35)),
        const SizedBox(height: 7),
        Container(height: 4, width: double.infinity, decoration: BoxDecoration(color: Colors.blueGrey.shade100, borderRadius: BorderRadius.circular(2))),
        const SizedBox(height: 4),
        Container(height: 4, width: 92, decoration: BoxDecoration(color: Colors.blueGrey.shade100, borderRadius: BorderRadius.circular(2))),
        const SizedBox(height: 9),
        Container(height: 3, width: 40, color: accent.withValues(alpha: 0.35)),
        const SizedBox(height: 6),
        Container(height: 4, width: double.infinity, decoration: BoxDecoration(color: Colors.blueGrey.shade100, borderRadius: BorderRadius.circular(2))),
        const SizedBox(height: 4),
        Container(height: 4, width: 76, decoration: BoxDecoration(color: Colors.blueGrey.shade100, borderRadius: BorderRadius.circular(2))),
      ],
    );
  }
}

class _TwoColumnSkeleton extends StatelessWidget {
  const _TwoColumnSkeleton({required this.accent});

  final Color accent;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 34,
          padding: const EdgeInsets.all(5),
          decoration: BoxDecoration(
            color: accent.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(6),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(width: 14, height: 14, decoration: BoxDecoration(color: accent, shape: BoxShape.circle)),
              const SizedBox(height: 7),
              Container(height: 3, width: 22, color: accent.withValues(alpha: 0.5)),
              const SizedBox(height: 4),
              Container(height: 3, width: 18, color: Colors.blueGrey.shade200),
              const SizedBox(height: 4),
              Container(height: 3, width: 20, color: Colors.blueGrey.shade200),
              const SizedBox(height: 7),
              Container(height: 3, width: 16, color: accent.withValues(alpha: 0.5)),
            ],
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(height: 8, width: 56, decoration: BoxDecoration(color: accent, borderRadius: BorderRadius.circular(4))),
              const SizedBox(height: 5),
              Container(height: 4, width: double.infinity, decoration: BoxDecoration(color: Colors.blueGrey.shade100, borderRadius: BorderRadius.circular(2))),
              const SizedBox(height: 4),
              Container(height: 4, width: 52, decoration: BoxDecoration(color: Colors.blueGrey.shade100, borderRadius: BorderRadius.circular(2))),
              const SizedBox(height: 9),
              Container(height: 3, width: 36, color: accent.withValues(alpha: 0.45)),
              const SizedBox(height: 5),
              Container(height: 4, width: double.infinity, decoration: BoxDecoration(color: Colors.blueGrey.shade100, borderRadius: BorderRadius.circular(2))),
              const SizedBox(height: 4),
              Container(height: 4, width: 46, decoration: BoxDecoration(color: Colors.blueGrey.shade100, borderRadius: BorderRadius.circular(2))),
            ],
          ),
        ),
      ],
    );
  }
}

class _DraftCard extends StatelessWidget {
  const _DraftCard({
    required this.draft,
    required this.onTap,
  });

  final _DraftSummary draft;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final scoreColor = draft.atsScore >= 85 ? const Color(0xFF0F766E) : const Color(0xFFD97706);

    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(15),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: colors.primaryContainer,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(Icons.article_outlined, color: colors.onPrimaryContainer, size: 20),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          draft.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                        ),
                        Text(
                          draft.role,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall?.copyWith(color: colors.onSurfaceVariant),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                    decoration: BoxDecoration(
                      color: scoreColor.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      'ATS ${draft.atsScore}',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: scoreColor,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: LinearProgressIndicator(
                  value: draft.progress,
                  minHeight: 6,
                  backgroundColor: colors.surfaceContainerHighest,
                  valueColor: AlwaysStoppedAnimation<Color>(colors.primary),
                ),
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    '${(draft.progress * 100).round()}% complete • ${draft.templateName}',
                    style: theme.textTheme.labelSmall?.copyWith(color: colors.onSurfaceVariant),
                  ),
                  Text(
                    draft.updated,
                    style: theme.textTheme.labelSmall?.copyWith(color: colors.onSurfaceVariant),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
