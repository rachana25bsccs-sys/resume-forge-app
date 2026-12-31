import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/resume_template.dart';

class TemplatesScreen extends StatefulWidget {
  const TemplatesScreen({
    super.key,
    this.embedded = false,
    this.onTemplateSelected,
    this.onStartEditing,
  });

  final bool embedded;
  final ValueChanged<ResumeTemplate>? onTemplateSelected;
  final VoidCallback? onStartEditing;

  @override
  State<TemplatesScreen> createState() => _TemplatesScreenState();
}

class _TemplatesScreenState extends State<TemplatesScreen> {
  static const _storageKey = 'rf_selected_template_id';

  final _searchController = TextEditingController();
  String _selectedCategory = 'All';
  String _sortBy = 'Featured';
  String _activeTemplateId = ResumeTemplate.catalog.first.id;
  String _query = '';

  @override
  void initState() {
    super.initState();
    _loadSelection();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadSelection() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_storageKey);
    if (!mounted || saved == null) return;
    setState(() => _activeTemplateId = saved);
  }

  Future<void> _selectTemplate(ResumeTemplate template) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_storageKey, template.id);
    if (!mounted) return;
    setState(() => _activeTemplateId = template.id);
    widget.onTemplateSelected?.call(template);

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('Selected "${template.name}" (${template.layoutLabel}).'),
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  void _openPreviewSheet(ResumeTemplate template) {
    final isSelected = template.id == _activeTemplateId;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          template.name,
                          style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${template.category} • ${template.layoutLabel} • ${template.pageHint}',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: const Color(0xFF0F766E).withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      'ATS ${template.atsScore}%',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF0F766E),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Container(
                height: 220,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: colors.outlineVariant.withValues(alpha: 0.6)),
                ),
                child: _TemplatePaperPreview(template: template, large: true),
              ),
              const SizedBox(height: 14),
              Text(
                template.description,
                style: theme.textTheme.bodyMedium?.copyWith(height: 1.4),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Icon(Icons.groups_outlined, size: 17, color: colors.primary),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      'Best for: ${template.bestFor}',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colors.onSurfaceVariant,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  if (widget.onStartEditing != null) ...[
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () async {
                          await _selectTemplate(template);
                          if (!sheetContext.mounted) return;
                          Navigator.of(sheetContext).pop();
                          if (!widget.embedded && mounted) {
                            Navigator.of(context).maybePop();
                          }
                          widget.onStartEditing?.call();
                        },
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 13),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        ),
                        child: const Text('Use & edit'),
                      ),
                    ),
                    const SizedBox(width: 10),
                  ],
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: isSelected
                          ? () => Navigator.of(sheetContext).pop()
                          : () async {
                              await _selectTemplate(template);
                              if (sheetContext.mounted) {
                                Navigator.of(sheetContext).pop();
                              }
                            },
                      style: FilledButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                      icon: Icon(isSelected ? Icons.check_circle_rounded : Icons.check_rounded),
                      label: Text(
                        isSelected ? 'Currently active' : 'Select template',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  List<ResumeTemplate> _filteredTemplates() {
    final normalized = _query.trim().toLowerCase();
    final items = ResumeTemplate.catalog.where((template) {
      final matchesCategory =
          _selectedCategory == 'All' || template.category == _selectedCategory;
      final matchesQuery = normalized.isEmpty ||
          template.name.toLowerCase().contains(normalized) ||
          template.bestFor.toLowerCase().contains(normalized) ||
          template.category.toLowerCase().contains(normalized) ||
          template.layoutLabel.toLowerCase().contains(normalized);
      return matchesCategory && matchesQuery;
    }).toList();

    if (_sortBy == 'Highest ATS') {
      items.sort((a, b) => b.atsScore.compareTo(a.atsScore));
    } else if (_sortBy == 'A–Z') {
      items.sort((a, b) => a.name.compareTo(b.name));
    }
    return items;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final activeTemplate = ResumeTemplate.byId(_activeTemplateId);
    final filtered = _filteredTemplates();

    final bodyContent = ListView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
      children: [
        _TemplatesBanner(
          totalCount: ResumeTemplate.catalog.length,
          activeName: activeTemplate.name,
          layoutCount: TemplateLayout.values.length,
        ),
        const SizedBox(height: 14),
        TextField(
          controller: _searchController,
          onChanged: (value) => setState(() => _query = value),
          decoration: InputDecoration(
            hintText: 'Search by style, layout, or role',
            prefixIcon: const Icon(Icons.search_rounded),
            suffixIcon: _query.isNotEmpty
                ? IconButton(
                    onPressed: () {
                      _searchController.clear();
                      setState(() => _query = '');
                    },
                    icon: const Icon(Icons.close_rounded, size: 19),
                  )
                : null,
            filled: true,
            fillColor: theme.cardTheme.color,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: BorderSide(color: colors.outlineVariant.withValues(alpha: 0.5)),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: BorderSide(color: colors.outlineVariant.withValues(alpha: 0.5)),
            ),
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 38,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: ResumeTemplate.categories.length,
            separatorBuilder: (_, _) => const SizedBox(width: 8),
            itemBuilder: (context, index) {
              final category = ResumeTemplate.categories[index];
              return ChoiceChip(
                label: Text(category),
                selected: _selectedCategory == category,
                onSelected: (_) => setState(() => _selectedCategory = category),
              );
            },
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Text(
              '${filtered.length} ${filtered.length == 1 ? 'design' : 'designs'}',
              style: theme.textTheme.labelMedium?.copyWith(
                color: colors.onSurfaceVariant,
                fontWeight: FontWeight.w700,
              ),
            ),
            const Spacer(),
            PopupMenuButton<String>(
              initialValue: _sortBy,
              onSelected: (value) => setState(() => _sortBy = value),
              itemBuilder: (_) => const [
                PopupMenuItem(value: 'Featured', child: Text('Featured order')),
                PopupMenuItem(value: 'Highest ATS', child: Text('Highest ATS score')),
                PopupMenuItem(value: 'A–Z', child: Text('Name (A–Z)')),
              ],
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: colors.surfaceContainerHighest.withValues(alpha: 0.7),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.sort_rounded, size: 16, color: colors.onSurfaceVariant),
                    const SizedBox(width: 5),
                    Text(
                      _sortBy,
                      style: theme.textTheme.labelSmall?.copyWith(fontWeight: FontWeight.w700),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (filtered.isEmpty)
          Card(
            margin: EdgeInsets.zero,
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  Icon(
                    Icons.layers_clear_outlined,
                    size: 36,
                    color: colors.onSurfaceVariant.withValues(alpha: 0.7),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'No matching templates',
                    style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Try clearing your search or choosing "All" categories.',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodySmall?.copyWith(color: colors.onSurfaceVariant),
                  ),
                ],
              ),
            ),
          )
        else
          LayoutBuilder(
            builder: (context, constraints) {
              final columns = constraints.maxWidth >= 700 ? 3 : 2;
              return GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: filtered.length,
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: columns,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                  childAspectRatio: 0.69,
                ),
                itemBuilder: (context, index) {
                  final template = filtered[index];
                  return _TemplateGridCard(
                    template: template,
                    isSelected: template.id == _activeTemplateId,
                    onTap: () => _openPreviewSheet(template),
                  );
                },
              );
            },
          ),
      ],
    );

    if (widget.embedded) {
      return Scaffold(
        appBar: AppBar(
          title: const Text(
            'Templates',
            style: TextStyle(fontWeight: FontWeight.w800),
          ),
        ),
        body: bodyContent,
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Resume Templates',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
      body: bodyContent,
    );
  }
}

class _TemplatesBanner extends StatelessWidget {
  const _TemplatesBanner({
    required this.totalCount,
    required this.activeName,
    required this.layoutCount,
  });

  final int totalCount;
  final String activeName;
  final int layoutCount;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF172554), Color(0xFF1E40AF), Color(0xFF0F766E)],
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF1E3A8A).withValues(alpha: 0.2),
            blurRadius: 16,
            offset: const Offset(0, 8),
          ),
        ],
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
            child: const Icon(Icons.layers_rounded, color: Colors.white, size: 24),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$totalCount Designs • $layoutCount Layouts',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.3,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  'Active: $activeName',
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
    );
  }
}

class _TemplateGridCard extends StatelessWidget {
  const _TemplateGridCard({
    required this.template,
    required this.isSelected,
    required this.onTap,
  });

  final ResumeTemplate template;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(
          color: isSelected
              ? template.primaryColor
              : colors.outlineVariant.withValues(alpha: 0.6),
          width: isSelected ? 2 : 1,
        ),
      ),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Stack(
                  children: [
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.black.withValues(alpha: 0.06)),
                      ),
                      child: _TemplatePaperPreview(template: template),
                    ),
                    if (template.badge.isNotEmpty && !isSelected)
                      Positioned(
                        top: 6,
                        left: 6,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: template.primaryColor,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            template.badge,
                            style: const TextStyle(
                              fontSize: 9.5,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                    if (isSelected)
                      Positioned(
                        top: 6,
                        right: 6,
                        child: Container(
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            color: template.primaryColor,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.check_rounded, color: Colors.white, size: 13),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Text(
                template.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 1),
              Text(
                template.layoutLabel,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: colors.onSurfaceVariant,
                  fontSize: 10.5,
                ),
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      template.category,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: template.primaryColor.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      '${template.atsScore}%',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        color: template.primaryColor,
                      ),
                    ),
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

class _TemplatePaperPreview extends StatelessWidget {
  const _TemplatePaperPreview({required this.template, this.large = false});

  final ResumeTemplate template;
  final bool large;

  @override
  Widget build(BuildContext context) {
    final p = template.primaryColor;
    final a = template.accentColor;
    final soft = Colors.blueGrey.shade100;
    final mid = Colors.blueGrey.shade200;
    final gap = large ? 8.0 : 5.0;

    Widget buildSidebarRail() {
      return Container(
        width: large ? 74 : 34,
        padding: EdgeInsets.all(large ? 8 : 4),
        decoration: BoxDecoration(
          color: p.withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(6),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: large ? 24 : 13,
              height: large ? 24 : 13,
              decoration: BoxDecoration(color: p, shape: BoxShape.circle),
            ),
            SizedBox(height: gap),
            Container(height: 3, width: double.infinity, color: p.withValues(alpha: 0.55)),
            SizedBox(height: gap * 0.6),
            Container(height: 3, width: double.infinity, color: mid),
            SizedBox(height: gap * 0.5),
            Container(height: 3, width: large ? 38 : 18, color: mid),
            SizedBox(height: gap),
            Container(height: 3, width: large ? 32 : 16, color: a.withValues(alpha: 0.6)),
            SizedBox(height: gap * 0.5),
            Container(height: 3, width: double.infinity, color: mid),
          ],
        ),
      );
    }

    Widget buildMainColumn() {
      return Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              height: large ? 12 : 7,
              width: large ? 110 : 48,
              decoration: BoxDecoration(color: p, borderRadius: BorderRadius.circular(3)),
            ),
            SizedBox(height: gap * 0.8),
            Container(height: 4, width: double.infinity, color: soft),
            SizedBox(height: gap * 0.5),
            Container(height: 4, width: large ? 140 : 40, color: soft),
            SizedBox(height: gap),
            Container(height: 3, width: large ? 64 : 28, color: a.withValues(alpha: 0.5)),
            SizedBox(height: gap * 0.6),
            Container(height: 4, width: double.infinity, color: soft),
            SizedBox(height: gap * 0.5),
            Container(height: 4, width: large ? 120 : 42, color: soft),
          ],
        ),
      );
    }

    return switch (template.layout) {
      TemplateLayout.sidebarLeft => Row(
          children: [
            buildSidebarRail(),
            SizedBox(width: large ? 12 : 7),
            buildMainColumn(),
          ],
        ),
      TemplateLayout.sidebarRight => Row(
          children: [
            buildMainColumn(),
            SizedBox(width: large ? 12 : 7),
            buildSidebarRail(),
          ],
        ),
      TemplateLayout.splitHeader => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: EdgeInsets.all(large ? 10 : 5),
              decoration: BoxDecoration(
                color: p,
                borderRadius: BorderRadius.circular(6),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(height: large ? 9 : 5, width: large ? 90 : 38, color: Colors.white),
                        const SizedBox(height: 3),
                        Container(height: 3, width: large ? 56 : 24, color: Colors.white70),
                      ],
                    ),
                  ),
                  Container(width: large ? 38 : 16, height: large ? 10 : 5, color: Colors.white30),
                ],
              ),
            ),
            SizedBox(height: gap),
            Container(height: 3, width: large ? 68 : 30, color: a.withValues(alpha: 0.6)),
            SizedBox(height: gap * 0.6),
            Container(height: 4, width: double.infinity, color: soft),
            SizedBox(height: gap * 0.5),
            Container(height: 4, width: large ? 160 : 62, color: soft),
            SizedBox(height: gap),
            Row(
              children: [
                Expanded(child: Container(height: large ? 22 : 11, decoration: BoxDecoration(color: p.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(4)))),
                const SizedBox(width: 6),
                Expanded(child: Container(height: large ? 22 : 11, decoration: BoxDecoration(color: p.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(4)))),
              ],
            ),
          ],
        ),
      TemplateLayout.accentTop => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(height: large ? 8 : 5, width: double.infinity, decoration: BoxDecoration(color: p, borderRadius: BorderRadius.circular(3))),
            SizedBox(height: gap),
            Container(height: large ? 12 : 7, width: large ? 120 : 52, decoration: BoxDecoration(color: p, borderRadius: BorderRadius.circular(3))),
            SizedBox(height: gap * 0.5),
            Container(height: 3, width: large ? 76 : 34, color: mid),
            SizedBox(height: gap),
            Container(height: 2, width: double.infinity, color: a.withValues(alpha: 0.35)),
            SizedBox(height: gap * 0.7),
            Container(height: 4, width: double.infinity, color: soft),
            SizedBox(height: gap * 0.5),
            Container(height: 4, width: large ? 180 : 68, color: soft),
            SizedBox(height: gap),
            Container(height: 3, width: large ? 62 : 28, color: p.withValues(alpha: 0.45)),
            SizedBox(height: gap * 0.5),
            Container(height: 4, width: double.infinity, color: soft),
          ],
        ),
      TemplateLayout.compactGrid => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(height: large ? 10 : 7, width: large ? 110 : 48, decoration: BoxDecoration(color: p, borderRadius: BorderRadius.circular(3))),
            SizedBox(height: gap * 0.6),
            Row(
              children: [
                Expanded(child: Container(height: large ? 32 : 16, decoration: BoxDecoration(color: p.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(4)))),
                const SizedBox(width: 5),
                Expanded(child: Container(height: large ? 32 : 16, decoration: BoxDecoration(color: a.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(4)))),
              ],
            ),
            SizedBox(height: gap),
            Container(height: 3, width: large ? 66 : 32, color: p.withValues(alpha: 0.5)),
            SizedBox(height: gap * 0.5),
            Container(height: 4, width: double.infinity, color: soft),
            SizedBox(height: gap * 0.5),
            Container(height: 4, width: large ? 150 : 60, color: soft),
            SizedBox(height: gap * 0.8),
            Container(height: 4, width: double.infinity, color: soft),
          ],
        ),
      TemplateLayout.timeline => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(height: large ? 11 : 7, width: large ? 120 : 52, decoration: BoxDecoration(color: p, borderRadius: BorderRadius.circular(3))),
            SizedBox(height: gap * 0.9),
            for (var i = 0; i < 3; i++) ...[
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Column(
                    children: [
                      Container(
                        width: large ? 10 : 6,
                        height: large ? 10 : 6,
                        decoration: BoxDecoration(color: i == 0 ? p : a, shape: BoxShape.circle),
                      ),
                      if (i < 2)
                        Container(width: 1.5, height: large ? 24 : 12, color: a.withValues(alpha: 0.45)),
                    ],
                  ),
                  SizedBox(width: large ? 10 : 6),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(height: large ? 5 : 3.5, width: large ? 96 : 42, color: p.withValues(alpha: 0.7)),
                        const SizedBox(height: 3),
                        Container(height: large ? 4 : 3, width: double.infinity, color: soft),
                      ],
                    ),
                  ),
                ],
              ),
              SizedBox(height: large ? 4 : 2),
            ],
          ],
        ),
      TemplateLayout.editorial => Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Container(height: large ? 11 : 7, width: large ? 126 : 56, decoration: BoxDecoration(color: p, borderRadius: BorderRadius.circular(2))),
            SizedBox(height: gap * 0.4),
            Container(height: 3, width: large ? 78 : 36, color: mid),
            SizedBox(height: gap * 0.7),
            Container(height: 1.5, width: double.infinity, color: p.withValues(alpha: 0.55)),
            SizedBox(height: gap * 0.7),
            Container(height: 3, width: large ? 54 : 24, color: a),
            SizedBox(height: gap * 0.6),
            Container(height: 4, width: double.infinity, color: soft),
            SizedBox(height: gap * 0.4),
            Container(height: 4, width: large ? 150 : 60, color: soft),
            SizedBox(height: gap * 0.8),
            Container(height: 1, width: double.infinity, color: mid),
            SizedBox(height: gap * 0.6),
            Container(height: 4, width: double.infinity, color: soft),
          ],
        ),
      TemplateLayout.singleColumn => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(height: large ? 12 : 8, width: large ? 130 : 56, decoration: BoxDecoration(color: p, borderRadius: BorderRadius.circular(3))),
            SizedBox(height: gap * 0.5),
            Container(height: 4, width: large ? 82 : 36, color: mid),
            SizedBox(height: gap),
            Container(height: 3, width: double.infinity, color: a.withValues(alpha: 0.35)),
            SizedBox(height: gap * 0.7),
            Container(height: 4, width: double.infinity, color: soft),
            SizedBox(height: gap * 0.5),
            Container(height: 4, width: large ? 170 : 68, color: soft),
            SizedBox(height: gap),
            Container(height: 3, width: large ? 70 : 32, color: a.withValues(alpha: 0.45)),
            SizedBox(height: gap * 0.6),
            Container(height: 4, width: double.infinity, color: soft),
            SizedBox(height: gap * 0.5),
            Container(height: 4, width: large ? 140 : 56, color: soft),
          ],
        ),
    };
  }
}
