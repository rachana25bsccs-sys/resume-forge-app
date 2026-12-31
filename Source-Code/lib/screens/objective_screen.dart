import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _GeneratedObjective {
  const _GeneratedObjective({
    required this.label,
    required this.text,
  });

  final String label;
  final String text;

  int get wordCount =>
      text.trim().isEmpty ? 0 : text.trim().split(RegExp(r'\s+')).length;
}

class ObjectiveScreen extends StatefulWidget {
  const ObjectiveScreen({super.key, this.embedded = false});

  final bool embedded;

  @override
  State<ObjectiveScreen> createState() => _ObjectiveScreenState();
}

class _ObjectiveScreenState extends State<ObjectiveScreen> {
  static const _objectiveKey = 'rf_career_objective';
  static const _roleKey = 'rf_user_role';
  static const _skillsKey = 'rf_skill_entries';

  static const _levels = <String>[
    'Fresher',
    'Student',
    'Mid-Level',
    'Senior',
    'Career Switch',
  ];

  static const _tones = <String>[
    'Professional',
    'Confident',
    'Concise',
  ];

  final _formKey = GlobalKey<FormState>();
  final _roleController = TextEditingController();
  final _skillsController = TextEditingController();
  final _domainController = TextEditingController();
  final _goalController = TextEditingController();

  bool _isLoading = true;
  String _selectedLevel = 'Fresher';
  String _selectedTone = 'Professional';
  String _savedObjective = '';
  List<_GeneratedObjective> _variants = [];

  @override
  void initState() {
    super.initState();
    _loadInitialData();
  }

  @override
  void dispose() {
    _roleController.dispose();
    _skillsController.dispose();
    _domainController.dispose();
    _goalController.dispose();
    super.dispose();
  }

  Future<void> _loadInitialData() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_objectiveKey) ?? '';
    final role = prefs.getString(_roleKey) ?? '';
    if (role.isNotEmpty && _roleController.text.isEmpty) {
      _roleController.text = role;
    }

    if (!mounted) return;
    setState(() {
      _savedObjective = saved;
      _isLoading = false;
    });
  }

  Future<void> _autoFillSkills() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_skillsKey);
    if (raw == null || raw.isEmpty) {
      _showSnack('No saved skills found yet. Add skills in the Skills tab first.');
      return;
    }

    try {
      final decoded = jsonDecode(raw) as List<dynamic>;
      final names = decoded
          .whereType<Map<String, dynamic>>()
          .map((item) => (item['name'] as String? ?? '').trim())
          .where((name) => name.isNotEmpty)
          .take(5)
          .toList();
      if (names.isEmpty) {
        _showSnack('No saved skills found yet.');
        return;
      }
      setState(() => _skillsController.text = names.join(', '));
      _showSnack('Loaded ${names.length} skills from your Skills tab.');
    } catch (_) {
      _showSnack('Could not load saved skills.');
    }
  }

  String _formatSkills(String raw) {
    final list = raw
        .split(',')
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toList();
    if (list.isEmpty) return 'modern tools and problem-solving';
    if (list.length == 1) return list.first;
    if (list.length == 2) return '${list[0]} and ${list[1]}';
    final leading = list.sublist(0, list.length - 1).join(', ');
    return '$leading, and ${list.last}';
  }

  void _generateObjectives() {
    final form = _formKey.currentState;
    if (form == null || !form.validate()) return;

    final role = _roleController.text.trim();
    final skills = _formatSkills(_skillsController.text);
    final domain = _domainController.text.trim();
    final goal = _goalController.text.trim();
    final domainClause = domain.isNotEmpty ? ' within the $domain space' : '';
    final goalClause = goal.isNotEmpty
        ? 'to $goal'
        : 'to deliver reliable, user-focused solutions that drive measurable impact';

    final levelIntro = switch (_selectedLevel) {
      'Student' => 'Motivated student aspiring to grow as a $role',
      'Mid-Level' => 'Results-oriented $role with hands-on delivery experience',
      'Senior' => 'Seasoned $role focused on architecture, mentorship, and execution',
      'Career Switch' => 'Adaptable professional transitioning into a $role position',
      _ => 'Detail-oriented $role graduate',
    };

    final toneVerb = switch (_selectedTone) {
      'Confident' => 'ready to immediately contribute and excel',
      'Concise' => 'focused on delivering results',
      _ => 'eager to contribute to a collaborative team',
    };

    final impactFocused =
        '$levelIntro, skilled in $skills. Seeking an opportunity$domainClause $toneVerb while leveraging strong analytical thinking $goalClause.';

    final skillsForward =
        'Bringing practical capability in $skills to a $role role$domainClause. $levelIntro committed to clean execution, continuous learning, and working $goalClause.';

    final concisePitch = domain.isNotEmpty
        ? '$_selectedLevel $role focused on $domain, specializing in $skills. Ready to contribute quickly $goalClause.'
        : 'Targeted $role candidate with strengths in $skills. Focused on high-quality delivery $goalClause.';

    setState(() {
      _variants = [
        _GeneratedObjective(label: 'Impact-Focused', text: impactFocused),
        _GeneratedObjective(label: 'Skills-Forward', text: skillsForward),
        _GeneratedObjective(label: 'Concise Pitch', text: concisePitch),
      ];
    });
  }

  Future<void> _saveObjective(String text) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_objectiveKey, text.trim());
    if (!mounted) return;
    setState(() => _savedObjective = text.trim());
    _showSnack('Saved as your active resume objective.');
  }

  Future<void> _clearObjective() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_objectiveKey);
    if (!mounted) return;
    setState(() => _savedObjective = '');
    _showSnack('Cleared saved objective.');
  }

  Future<void> _copyText(String text) async {
    await Clipboard.setData(ClipboardData(text: text));
    if (!mounted) return;
    _showSnack('Copied to clipboard.');
  }

  Future<void> _editSavedObjective() async {
    final controller = TextEditingController(text: _savedObjective);
    final updated = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Edit active objective'),
        content: TextField(
          controller: controller,
          minLines: 4,
          maxLines: 7,
          decoration: InputDecoration(
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
            hintText: 'Refine your career objective...',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(controller.text.trim()),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (updated != null && updated.isNotEmpty) {
      await _saveObjective(updated);
    }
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

    final bodyContent = _isLoading
        ? const Center(child: CircularProgressIndicator())
        : ListView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
            children: [
              _ObjectiveBanner(hasSaved: _savedObjective.isNotEmpty),
              const SizedBox(height: 16),
              if (_savedObjective.isNotEmpty) ...[
                Card(
                  margin: EdgeInsets.zero,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.check_circle_rounded, color: Color(0xFF0F766E), size: 20),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Active resume objective',
                                style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: const Color(0xFF0F766E).withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                '${_savedObjective.split(RegExp(r'\s+')).length} words',
                                style: const TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF0F766E),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Text(
                          _savedObjective,
                          style: theme.textTheme.bodyMedium?.copyWith(height: 1.45),
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          children: [
                            TextButton.icon(
                              onPressed: () => _copyText(_savedObjective),
                              icon: const Icon(Icons.copy_rounded, size: 16),
                              label: const Text('Copy'),
                            ),
                            TextButton.icon(
                              onPressed: _editSavedObjective,
                              icon: const Icon(Icons.edit_outlined, size: 16),
                              label: const Text('Edit'),
                            ),
                            TextButton.icon(
                              onPressed: _clearObjective,
                              style: TextButton.styleFrom(foregroundColor: colors.error),
                              icon: const Icon(Icons.delete_outline, size: 16),
                              label: const Text('Clear'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
              ],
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
                            Icon(Icons.auto_awesome_rounded, color: colors.primary),
                            const SizedBox(width: 8),
                            Text(
                              'Craft tailored summary',
                              style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        TextFormField(
                          controller: _roleController,
                          textInputAction: TextInputAction.next,
                          textCapitalization: TextCapitalization.words,
                          decoration: InputDecoration(
                            labelText: 'Target role',
                            hintText: 'e.g. Flutter Developer',
                            prefixIcon: const Icon(Icons.work_outline),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          validator: (value) {
                            if (value == null || value.trim().length < 2) {
                              return 'Enter your target role';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 14),
                        Text(
                          'Experience level',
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
                            for (final level in _levels)
                              ChoiceChip(
                                label: Text(level),
                                selected: _selectedLevel == level,
                                onSelected: (_) => setState(() => _selectedLevel = level),
                              ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        Text(
                          'Tone',
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: colors.onSurfaceVariant,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 8),
                        SegmentedButton<String>(
                          showSelectedIcon: false,
                          segments: [
                            for (final tone in _tones)
                              ButtonSegment(value: tone, label: Text(tone)),
                          ],
                          selected: {_selectedTone},
                          onSelectionChanged: (selection) {
                            setState(() => _selectedTone = selection.first);
                          },
                        ),
                        const SizedBox(height: 14),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Key skills (comma separated)',
                              style: theme.textTheme.labelMedium?.copyWith(
                                color: colors.onSurfaceVariant,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            TextButton.icon(
                              onPressed: _autoFillSkills,
                              icon: const Icon(Icons.download_outlined, size: 16),
                              label: const Text('Use my skills'),
                            ),
                          ],
                        ),
                        TextFormField(
                          controller: _skillsController,
                          textInputAction: TextInputAction.next,
                          decoration: InputDecoration(
                            hintText: 'e.g. Flutter, Dart, Firebase, REST APIs',
                            prefixIcon: const Icon(Icons.bolt_outlined),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),
                        TextFormField(
                          controller: _domainController,
                          textInputAction: TextInputAction.next,
                          textCapitalization: TextCapitalization.words,
                          decoration: InputDecoration(
                            labelText: 'Industry / domain (optional)',
                            hintText: 'e.g. FinTech, EdTech, SaaS',
                            prefixIcon: const Icon(Icons.domain_outlined),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),
                        TextFormField(
                          controller: _goalController,
                          textInputAction: TextInputAction.done,
                          onFieldSubmitted: (_) => _generateObjectives(),
                          decoration: InputDecoration(
                            labelText: 'Goal / impact focus (optional)',
                            hintText: 'e.g. build fast, accessible mobile apps',
                            prefixIcon: const Icon(Icons.flag_outlined),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                        ),
                        const SizedBox(height: 18),
                        FilledButton.icon(
                          onPressed: _generateObjectives,
                          style: FilledButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          icon: const Icon(Icons.auto_awesome_rounded, size: 19),
                          label: const Text(
                            'Generate 3 objectives',
                            style: TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              if (_variants.isNotEmpty) ...[
                const SizedBox(height: 22),
                Text(
                  'Generated suggestions',
                  style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 10),
                for (final variant in _variants) ...[
                  _VariantCard(
                    variant: variant,
                    isActive: _savedObjective == variant.text.trim(),
                    onCopy: () => _copyText(variant.text),
                    onUse: () => _saveObjective(variant.text),
                  ),
                  const SizedBox(height: 10),
                ],
              ],
            ],
          );

    if (widget.embedded) {
      return bodyContent;
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Objective Generator',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
      body: bodyContent,
    );
  }
}

class _ObjectiveBanner extends StatelessWidget {
  const _ObjectiveBanner({required this.hasSaved});

  final bool hasSaved;

  @override
  Widget build(BuildContext context) {
    final subtitle = hasSaved
        ? 'Your active objective is saved offline'
        : 'Generate ATS-ready summaries offline in one tap';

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
            child: const Icon(Icons.auto_awesome_rounded, color: Color(0xFFFCD34D), size: 24),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Objective Generator',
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

class _VariantCard extends StatelessWidget {
  const _VariantCard({
    required this.variant,
    required this.isActive,
    required this.onCopy,
    required this.onUse,
  });

  final _GeneratedObjective variant;
  final bool isActive;
  final VoidCallback onCopy;
  final VoidCallback onUse;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Card(
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(
          color: isActive
              ? const Color(0xFF0F766E)
              : colors.outlineVariant.withValues(alpha: 0.65),
          width: isActive ? 1.6 : 1,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                  decoration: BoxDecoration(
                    color: colors.primaryContainer.withValues(alpha: 0.85),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    variant.label,
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                      color: colors.onPrimaryContainer,
                    ),
                  ),
                ),
                const Spacer(),
                Text(
                  '${variant.wordCount} words',
                  style: theme.textTheme.labelSmall?.copyWith(color: colors.onSurfaceVariant),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              variant.text,
              style: theme.textTheme.bodyMedium?.copyWith(height: 1.45),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                OutlinedButton.icon(
                  onPressed: onCopy,
                  icon: const Icon(Icons.copy_rounded, size: 16),
                  label: const Text('Copy'),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: isActive ? null : onUse,
                    icon: Icon(
                      isActive ? Icons.check_circle_rounded : Icons.check_rounded,
                      size: 17,
                    ),
                    label: Text(isActive ? 'Saved' : 'Use this objective'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
