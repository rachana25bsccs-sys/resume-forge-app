import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/skill_entry.dart';

class SkillsScreen extends StatefulWidget {
  const SkillsScreen({super.key, this.embedded = false});

  final bool embedded;

  @override
  State<SkillsScreen> createState() => _SkillsScreenState();
}

class _SkillsScreenState extends State<SkillsScreen> {
  static const _storageKey = 'rf_skill_entries';
  static const _suggestedByCategory = <String, List<String>>{
    'Technical': ['Flutter', 'Dart', 'Python', 'Java', 'SQL', 'REST APIs', 'JavaScript'],
    'Tools & Frameworks': ['Git', 'GitHub', 'Firebase', 'VS Code', 'Figma', 'Docker'],
    'Soft Skills': ['Communication', 'Problem Solving', 'Teamwork', 'Leadership', 'Adaptability'],
    'Languages': ['English', 'Tamil', 'Hindi', 'Spanish'],
  };

  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();

  final List<SkillEntry> _skills = [];
  bool _isLoading = true;
  String _selectedCategory = SkillEntry.categories.first;
  String _filterCategory = 'All';
  int _proficiency = 3;
  String? _editingId;

  @override
  void initState() {
    super.initState();
    _loadSkills();
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _loadSkills() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_storageKey);
    if (raw != null && raw.isNotEmpty) {
      try {
        final decoded = jsonDecode(raw) as List<dynamic>;
        _skills
          ..clear()
          ..addAll(
            decoded.whereType<Map<String, dynamic>>().map(SkillEntry.fromJson),
          );
      } catch (_) {
        _skills.clear();
      }
    }

    if (!mounted) return;
    setState(() => _isLoading = false);
  }

  Future<void> _persistSkills() async {
    final prefs = await SharedPreferences.getInstance();
    final payload = jsonEncode(_skills.map((s) => s.toJson()).toList());
    await prefs.setString(_storageKey, payload);
  }

  bool _isDuplicate(String name, {String? excludeId}) {
    final normalized = name.trim().toLowerCase();
    return _skills.any(
      (s) => s.id != excludeId && s.name.trim().toLowerCase() == normalized,
    );
  }

  Color _levelColor(int level) => switch (level) {
        1 => const Color(0xFF64748B),
        2 => const Color(0xFFD97706),
        3 => const Color(0xFF2563EB),
        _ => const Color(0xFF0F766E),
      };

  String _levelLabel(int level) => switch (level) {
        1 => 'Beginner',
        2 => 'Intermediate',
        3 => 'Advanced',
        _ => 'Expert',
      };

  void _resetForm() {
    _formKey.currentState?.reset();
    _nameController.clear();
    setState(() {
      _editingId = null;
      _proficiency = 3;
    });
  }

  void _startEdit(SkillEntry entry) {
    _nameController.text = entry.name;
    setState(() {
      _editingId = entry.id;
      _selectedCategory = entry.category;
      _proficiency = entry.proficiency;
    });
  }

  Future<void> _saveSkill() async {
    final form = _formKey.currentState;
    if (form == null || !form.validate()) return;

    final name = _nameController.text.trim();
    final entry = SkillEntry(
      id: _editingId ?? DateTime.now().microsecondsSinceEpoch.toString(),
      name: name,
      category: _selectedCategory,
      proficiency: _proficiency,
    );

    final wasEditing = _editingId != null;
    setState(() {
      if (wasEditing) {
        final index = _skills.indexWhere((s) => s.id == _editingId);
        if (index != -1) {
          _skills[index] = entry;
        }
      } else {
        _skills.insert(0, entry);
      }
    });

    await _persistSkills();
    if (!mounted) return;
    _resetForm();
    _showSnack(wasEditing ? 'Updated $name.' : 'Added $name.');
  }

  Future<void> _quickAdd(String skillName) async {
    if (_isDuplicate(skillName)) {
      _showSnack('$skillName is already in your skills list.');
      return;
    }

    final entry = SkillEntry(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      name: skillName,
      category: _selectedCategory,
      proficiency: _proficiency,
    );

    setState(() => _skills.insert(0, entry));
    await _persistSkills();
    if (!mounted) return;
    _showSnack('Added $skillName to $_selectedCategory.');
  }

  Future<void> _deleteSkill(SkillEntry entry) async {
    final index = _skills.indexWhere((s) => s.id == entry.id);
    if (index == -1) return;

    setState(() {
      _skills.removeAt(index);
      if (_editingId == entry.id) {
        _editingId = null;
        _nameController.clear();
      }
    });
    await _persistSkills();
    if (!mounted) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('Removed ${entry.name}.'),
          behavior: SnackBarBehavior.floating,
          action: SnackBarAction(
            label: 'Undo',
            onPressed: () async {
              setState(() {
                final restoreIndex = index.clamp(0, _skills.length);
                _skills.insert(restoreIndex, entry);
              });
              await _persistSkills();
            },
          ),
        ),
      );
  }

  void _showSnack(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final suggestions = _suggestedByCategory[_selectedCategory] ?? const <String>[];
    final filtered = _filterCategory == 'All'
        ? _skills
        : _skills.where((s) => s.category == _filterCategory).toList();
    final filterOptions = <String>['All', ...SkillEntry.categories];

    final content = _isLoading
        ? const Center(child: CircularProgressIndicator())
        : ListView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
            children: [
              _SkillsBanner(
                totalCount: _skills.length,
                categoryCount: _skills.map((s) => s.category).toSet().length,
              ),
              const SizedBox(height: 16),
              Card(
                margin: EdgeInsets.zero,
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Icon(
                              _editingId != null
                                  ? Icons.edit_outlined
                                  : Icons.bolt_rounded,
                              color: colors.primary,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                _editingId != null ? 'Edit skill' : 'Add a skill',
                                style: theme.textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            if (_editingId != null)
                              TextButton(
                                onPressed: _resetForm,
                                child: const Text('Cancel'),
                              ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'Category',
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: colors.onSurfaceVariant,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          children: [
                            for (final category in SkillEntry.categories)
                              ChoiceChip(
                                label: Text(category),
                                selected: _selectedCategory == category,
                                onSelected: (_) {
                                  setState(() => _selectedCategory = category);
                                },
                              ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        TextFormField(
                          controller: _nameController,
                          textInputAction: TextInputAction.done,
                          textCapitalization: TextCapitalization.words,
                          onFieldSubmitted: (_) => _saveSkill(),
                          decoration: InputDecoration(
                            labelText: 'Skill name',
                            hintText: 'e.g. Flutter, SQL, Leadership',
                            prefixIcon: const Icon(Icons.psychology_outlined),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          validator: (value) {
                            final text = value?.trim() ?? '';
                            if (text.isEmpty) {
                              return 'Enter a skill name';
                            }
                            if (_isDuplicate(text, excludeId: _editingId)) {
                              return 'This skill is already added';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 14),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Proficiency level',
                              style: theme.textTheme.labelMedium?.copyWith(
                                color: colors.onSurfaceVariant,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            Text(
                              _levelLabel(_proficiency),
                              style: theme.textTheme.labelMedium?.copyWith(
                                color: _levelColor(_proficiency),
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        SegmentedButton<int>(
                          showSelectedIcon: false,
                          segments: const [
                            ButtonSegment(value: 1, label: Text('Basic')),
                            ButtonSegment(value: 2, label: Text('Interm.')),
                            ButtonSegment(value: 3, label: Text('Adv.')),
                            ButtonSegment(value: 4, label: Text('Expert')),
                          ],
                          selected: {_proficiency},
                          onSelectionChanged: (selection) {
                            setState(() => _proficiency = selection.first);
                          },
                        ),
                        const SizedBox(height: 14),
                        FilledButton.icon(
                          onPressed: _saveSkill,
                          style: FilledButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 13),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          icon: Icon(
                            _editingId != null ? Icons.check_rounded : Icons.add_rounded,
                            size: 19,
                          ),
                          label: Text(
                            _editingId != null ? 'Update skill' : 'Save skill',
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                        if (_editingId == null && suggestions.isNotEmpty) ...[
                          const SizedBox(height: 16),
                          Text(
                            'Quick-add $_selectedCategory skills',
                            style: theme.textTheme.labelMedium?.copyWith(
                              color: colors.onSurfaceVariant,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 8,
                            runSpacing: 6,
                            children: [
                              for (final item in suggestions)
                                ActionChip(
                                  avatar: Icon(
                                    _isDuplicate(item)
                                        ? Icons.check_circle_rounded
                                        : Icons.add_rounded,
                                    size: 16,
                                    color: _isDuplicate(item)
                                        ? const Color(0xFF0F766E)
                                        : colors.primary,
                                  ),
                                  label: Text(item),
                                  onPressed: () => _quickAdd(item),
                                ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 22),
              Text(
                'Your skills (${_skills.length})',
                style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 10),
              SizedBox(
                height: 38,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: filterOptions.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 8),
                  itemBuilder: (context, index) {
                    final option = filterOptions[index];
                    return ChoiceChip(
                      label: Text(option),
                      selected: _filterCategory == option,
                      onSelected: (_) => setState(() => _filterCategory = option),
                    );
                  },
                ),
              ),
              const SizedBox(height: 12),
              if (filtered.isEmpty)
                Card(
                  margin: EdgeInsets.zero,
                  child: Padding(
                    padding: const EdgeInsets.all(22),
                    child: Column(
                      children: [
                        Icon(
                          Icons.bolt_outlined,
                          size: 34,
                          color: colors.onSurfaceVariant.withValues(alpha: 0.7),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          _skills.isEmpty
                              ? 'No skills added yet'
                              : 'No skills in $_filterCategory',
                          style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Add technical, tool, soft, and language skills to boost ATS match.',
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              else
                for (final skill in filtered) ...[
                  _SkillCard(
                    skill: skill,
                    levelColor: _levelColor(skill.proficiency),
                    onEdit: () => _startEdit(skill),
                    onDelete: () => _deleteSkill(skill),
                  ),
                  const SizedBox(height: 10),
                ],
            ],
          );

    if (widget.embedded) {
      return content;
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Skills',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
      body: content,
    );
  }
}

class _SkillsBanner extends StatelessWidget {
  const _SkillsBanner({
    required this.totalCount,
    required this.categoryCount,
  });

  final int totalCount;
  final int categoryCount;

  @override
  Widget build(BuildContext context) {
    final subtitle = totalCount == 0
        ? 'Highlight strengths recruiters scan for first'
        : '$totalCount ${totalCount == 1 ? 'skill' : 'skills'} across $categoryCount ${categoryCount == 1 ? 'category' : 'categories'}';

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
            child: const Icon(Icons.bolt_rounded, color: Colors.white, size: 25),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Skills & Strengths',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.3,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  subtitle,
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

class _SkillCard extends StatelessWidget {
  const _SkillCard({
    required this.skill,
    required this.levelColor,
    required this.onEdit,
    required this.onDelete,
  });

  final SkillEntry skill;
  final Color levelColor;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          skill.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: colors.primaryContainer.withValues(alpha: 0.7),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          skill.category,
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                            color: colors.onPrimaryContainer,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      for (var i = 1; i <= 4; i++) ...[
                        Container(
                          width: 24,
                          height: 6,
                          decoration: BoxDecoration(
                            color: i <= skill.proficiency
                                ? levelColor
                                : colors.surfaceContainerHighest,
                            borderRadius: BorderRadius.circular(999),
                          ),
                        ),
                        const SizedBox(width: 4),
                      ],
                      const SizedBox(width: 6),
                      Text(
                        skill.proficiencyLabel,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: levelColor,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            IconButton(
              onPressed: onEdit,
              tooltip: 'Edit skill',
              visualDensity: VisualDensity.compact,
              icon: const Icon(Icons.edit_outlined, size: 19),
            ),
            IconButton(
              onPressed: onDelete,
              tooltip: 'Delete skill',
              visualDensity: VisualDensity.compact,
              color: colors.error,
              icon: const Icon(Icons.delete_outline, size: 19),
            ),
          ],
        ),
      ),
    );
  }
}
