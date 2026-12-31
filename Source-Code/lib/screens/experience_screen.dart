import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/experience_entry.dart';

class ExperienceScreen extends StatefulWidget {
  const ExperienceScreen({super.key, this.embedded = false});

  final bool embedded;

  @override
  State<ExperienceScreen> createState() => _ExperienceScreenState();
}

class _ExperienceScreenState extends State<ExperienceScreen> {
  static const _storageKey = 'rf_experience_entries';
  static const _actionVerbs = <String>[
    'Built',
    'Led',
    'Improved',
    'Automated',
    'Designed',
  ];

  final _formKey = GlobalKey<FormState>();
  final _jobTitleController = TextEditingController();
  final _companyController = TextEditingController();
  final _locationController = TextEditingController();
  final _startDateController = TextEditingController();
  final _endDateController = TextEditingController();
  final _achievementsController = TextEditingController();

  final List<ExperienceEntry> _entries = [];
  bool _isLoading = true;
  bool _showForm = true;
  bool _isCurrent = false;
  String _employmentType = ExperienceEntry.employmentTypes.first;
  String? _editingId;

  @override
  void initState() {
    super.initState();
    _loadEntries();
  }

  @override
  void dispose() {
    _jobTitleController.dispose();
    _companyController.dispose();
    _locationController.dispose();
    _startDateController.dispose();
    _endDateController.dispose();
    _achievementsController.dispose();
    super.dispose();
  }

  Future<void> _loadEntries() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_storageKey);
    if (raw != null && raw.isNotEmpty) {
      try {
        final decoded = jsonDecode(raw) as List<dynamic>;
        _entries
          ..clear()
          ..addAll(
            decoded.whereType<Map<String, dynamic>>().map(ExperienceEntry.fromJson),
          );
      } catch (_) {
        _entries.clear();
      }
    }

    if (!mounted) return;
    setState(() {
      _isLoading = false;
      _showForm = _entries.isEmpty;
    });
  }

  Future<void> _persistEntries() async {
    final prefs = await SharedPreferences.getInstance();
    final payload = jsonEncode(_entries.map((e) => e.toJson()).toList());
    await prefs.setString(_storageKey, payload);
  }

  void _resetForm({bool hide = false}) {
    _formKey.currentState?.reset();
    _jobTitleController.clear();
    _companyController.clear();
    _locationController.clear();
    _startDateController.clear();
    _endDateController.clear();
    _achievementsController.clear();
    setState(() {
      _editingId = null;
      _isCurrent = false;
      _employmentType = ExperienceEntry.employmentTypes.first;
      if (hide) _showForm = false;
    });
  }

  void _startAdd() {
    _resetForm();
    setState(() => _showForm = true);
  }

  void _startEdit(ExperienceEntry entry) {
    _jobTitleController.text = entry.jobTitle;
    _companyController.text = entry.company;
    _locationController.text = entry.location;
    _startDateController.text = entry.startDate;
    _endDateController.text = entry.endDate;
    _achievementsController.text = entry.achievements;
    setState(() {
      _editingId = entry.id;
      _isCurrent = entry.isCurrent;
      _employmentType = entry.employmentType;
      _showForm = true;
    });
  }

  void _insertActionVerb(String verb) {
    final current = _achievementsController.text;
    final prefix = current.isEmpty || current.endsWith('\n') ? '' : '\n';
    final updated = '$current$prefix• $verb ';
    _achievementsController
      ..text = updated
      ..selection = TextSelection.collapsed(offset: updated.length);
  }

  Future<void> _saveEntry() async {
    final form = _formKey.currentState;
    if (form == null || !form.validate()) return;

    final entry = ExperienceEntry(
      id: _editingId ?? DateTime.now().microsecondsSinceEpoch.toString(),
      jobTitle: _jobTitleController.text.trim(),
      company: _companyController.text.trim(),
      employmentType: _employmentType,
      location: _locationController.text.trim(),
      startDate: _startDateController.text.trim(),
      endDate: _isCurrent ? '' : _endDateController.text.trim(),
      isCurrent: _isCurrent,
      achievements: _achievementsController.text.trim(),
    );

    final wasEditing = _editingId != null;
    setState(() {
      if (wasEditing) {
        final index = _entries.indexWhere((e) => e.id == _editingId);
        if (index != -1) {
          _entries[index] = entry;
        }
      } else {
        _entries.insert(0, entry);
      }
    });

    await _persistEntries();
    if (!mounted) return;
    _resetForm(hide: true);
    _showSnack(wasEditing ? 'Experience updated.' : 'Experience saved.');
  }

  Future<void> _deleteEntry(int index) async {
    final removed = _entries[index];
    setState(() {
      _entries.removeAt(index);
      if (_editingId == removed.id) {
        _editingId = null;
      }
      if (_entries.isEmpty) {
        _showForm = true;
      }
    });
    await _persistEntries();
    if (!mounted) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('Removed ${removed.jobTitle} at ${removed.company}.'),
          behavior: SnackBarBehavior.floating,
          action: SnackBarAction(
            label: 'Undo',
            onPressed: () async {
              setState(() {
                final restoreIndex = index.clamp(0, _entries.length);
                _entries.insert(restoreIndex, removed);
              });
              await _persistEntries();
            },
          ),
        ),
      );
  }

  Future<void> _moveEntry(int index, int delta) async {
    final target = index + delta;
    if (target < 0 || target >= _entries.length) return;
    setState(() {
      final item = _entries.removeAt(index);
      _entries.insert(target, item);
    });
    await _persistEntries();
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
              _ExperienceBanner(entryCount: _entries.length),
              const SizedBox(height: 16),
              if (_showForm) ...[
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
                                    ? Icons.edit_note_rounded
                                    : Icons.work_outline,
                                color: colors.primary,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  _editingId != null
                                      ? 'Edit experience'
                                      : 'Add work experience',
                                  style: theme.textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              if (_entries.isNotEmpty)
                                IconButton(
                                  onPressed: () => _resetForm(hide: true),
                                  tooltip: 'Close form',
                                  icon: const Icon(Icons.close_rounded, size: 20),
                                ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          TextFormField(
                            controller: _jobTitleController,
                            textInputAction: TextInputAction.next,
                            textCapitalization: TextCapitalization.words,
                            decoration: InputDecoration(
                              labelText: 'Job title / Role',
                              hintText: 'e.g. Flutter Developer Intern',
                              prefixIcon: const Icon(Icons.badge_outlined),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            validator: (value) {
                              if (value == null || value.trim().length < 2) {
                                return 'Enter your role or job title';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 14),
                          TextFormField(
                            controller: _companyController,
                            textInputAction: TextInputAction.next,
                            textCapitalization: TextCapitalization.words,
                            decoration: InputDecoration(
                              labelText: 'Company / Organization',
                              hintText: 'e.g. Acme Tech Solutions',
                              prefixIcon: const Icon(Icons.business_outlined),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            validator: (value) {
                              if (value == null || value.trim().length < 2) {
                                return 'Enter the company or organization name';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 14),
                          Text(
                            'Employment type',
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
                              for (final type in ExperienceEntry.employmentTypes)
                                ChoiceChip(
                                  label: Text(type),
                                  selected: _employmentType == type,
                                  onSelected: (_) {
                                    setState(() => _employmentType = type);
                                  },
                                ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          TextFormField(
                            controller: _locationController,
                            textInputAction: TextInputAction.next,
                            textCapitalization: TextCapitalization.words,
                            decoration: InputDecoration(
                              labelText: 'Location (optional)',
                              hintText: 'e.g. Remote or Bengaluru, India',
                              prefixIcon: const Icon(Icons.location_on_outlined),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                          ),
                          const SizedBox(height: 14),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: TextFormField(
                                  controller: _startDateController,
                                  textInputAction: TextInputAction.next,
                                  decoration: InputDecoration(
                                    labelText: 'Start date',
                                    hintText: 'e.g. Jun 2024',
                                    prefixIcon: const Icon(Icons.calendar_today_outlined, size: 18),
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                  ),
                                  validator: (value) {
                                    if (value == null || value.trim().isEmpty) {
                                      return 'Required';
                                    }
                                    return null;
                                  },
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: TextFormField(
                                  controller: _endDateController,
                                  enabled: !_isCurrent,
                                  textInputAction: TextInputAction.next,
                                  decoration: InputDecoration(
                                    labelText: _isCurrent ? 'Present' : 'End date',
                                    hintText: _isCurrent ? 'Current' : 'e.g. Dec 2024',
                                    prefixIcon: const Icon(Icons.event_outlined, size: 18),
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                  ),
                                  validator: (value) {
                                    if (_isCurrent) return null;
                                    if (value == null || value.trim().isEmpty) {
                                      return 'Required';
                                    }
                                    return null;
                                  },
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            dense: true,
                            title: const Text('I currently work here'),
                            value: _isCurrent,
                            onChanged: (value) => setState(() {
                              _isCurrent = value;
                              if (value) _endDateController.clear();
                            }),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            'Quick-start action verbs',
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
                              for (final verb in _actionVerbs)
                                ActionChip(
                                  avatar: Icon(Icons.add_rounded, size: 15, color: colors.primary),
                                  label: Text(verb),
                                  onPressed: () => _insertActionVerb(verb),
                                ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          TextFormField(
                            controller: _achievementsController,
                            minLines: 3,
                            maxLines: 6,
                            textCapitalization: TextCapitalization.sentences,
                            decoration: InputDecoration(
                              labelText: 'Achievements & responsibilities',
                              hintText: '• Built a Flutter module that reduced load time by 35%\n• Collaborated with 4 designers on UI delivery',
                              alignLabelWithHint: true,
                              prefixIcon: const Icon(Icons.format_list_bulleted_rounded),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                          ),
                          const SizedBox(height: 18),
                          Row(
                            children: [
                              if (_editingId != null || _entries.isNotEmpty) ...[
                                Expanded(
                                  child: OutlinedButton(
                                    onPressed: () => _resetForm(hide: true),
                                    style: OutlinedButton.styleFrom(
                                      padding: const EdgeInsets.symmetric(vertical: 13),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(14),
                                      ),
                                    ),
                                    child: const Text('Cancel'),
                                  ),
                                ),
                                const SizedBox(width: 10),
                              ],
                              Expanded(
                                flex: 2,
                                child: FilledButton.icon(
                                  onPressed: _saveEntry,
                                  style: FilledButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(vertical: 13),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                  ),
                                  icon: Icon(
                                    _editingId != null ? Icons.check_rounded : Icons.save_outlined,
                                    size: 19,
                                  ),
                                  label: Text(
                                    _editingId != null ? 'Update experience' : 'Save experience',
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
                ),
                const SizedBox(height: 22),
              ],
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Saved experience (${_entries.length})',
                    style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  if (!_showForm)
                    TextButton.icon(
                      onPressed: _startAdd,
                      icon: const Icon(Icons.add, size: 17),
                      label: const Text('Add another'),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              if (_entries.isEmpty)
                Card(
                  margin: EdgeInsets.zero,
                  child: Padding(
                    padding: const EdgeInsets.all(22),
                    child: Column(
                      children: [
                        Icon(
                          Icons.work_outline,
                          size: 36,
                          color: colors.onSurfaceVariant.withValues(alpha: 0.7),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          'No experience entries yet',
                          style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Add jobs, internships, or freelance roles with measurable impact bullets.',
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
                for (var i = 0; i < _entries.length; i++) ...[
                  _ExperienceCard(
                    entry: _entries[i],
                    canMoveUp: i > 0,
                    canMoveDown: i < _entries.length - 1,
                    onMoveUp: () => _moveEntry(i, -1),
                    onMoveDown: () => _moveEntry(i, 1),
                    onEdit: () => _startEdit(_entries[i]),
                    onDelete: () => _deleteEntry(i),
                  ),
                  const SizedBox(height: 10),
                ],
            ],
          );

    if (widget.embedded) {
      return bodyContent;
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Experience',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        actions: [
          if (!_showForm)
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: FilledButton.tonalIcon(
                onPressed: _startAdd,
                icon: const Icon(Icons.add, size: 18),
                label: const Text('Add'),
              ),
            ),
        ],
      ),
      body: bodyContent,
    );
  }
}

class _ExperienceBanner extends StatelessWidget {
  const _ExperienceBanner({required this.entryCount});

  final int entryCount;

  @override
  Widget build(BuildContext context) {
    final label = entryCount == 0
        ? 'Add internships, jobs, or freelance roles'
        : '$entryCount ${entryCount == 1 ? 'role' : 'roles'} saved offline';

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
            child: const Icon(Icons.work_rounded, color: Colors.white, size: 24),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Work Experience',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.3,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  label,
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

class _ExperienceCard extends StatelessWidget {
  const _ExperienceCard({
    required this.entry,
    required this.canMoveUp,
    required this.canMoveDown,
    required this.onMoveUp,
    required this.onMoveDown,
    required this.onEdit,
    required this.onDelete,
  });

  final ExperienceEntry entry;
  final bool canMoveUp;
  final bool canMoveDown;
  final VoidCallback onMoveUp;
  final VoidCallback onMoveDown;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final bullets = entry.bulletLines;

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: colors.primaryContainer,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    Icons.work_outline,
                    color: colors.onPrimaryContainer,
                    size: 21,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        entry.jobTitle,
                        style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        entry.company,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colors.onSurfaceVariant,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                  decoration: BoxDecoration(
                    color: const Color(0xFFD97706).withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    entry.employmentType,
                    style: const TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFFD97706),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 12,
              runSpacing: 4,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.calendar_today_outlined, size: 13, color: colors.onSurfaceVariant),
                    const SizedBox(width: 5),
                    Text(
                      entry.formattedDuration,
                      style: theme.textTheme.labelSmall?.copyWith(color: colors.onSurfaceVariant),
                    ),
                  ],
                ),
                if (entry.location.isNotEmpty)
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.location_on_outlined, size: 14, color: colors.onSurfaceVariant),
                      const SizedBox(width: 4),
                      Text(
                        entry.location,
                        style: theme.textTheme.labelSmall?.copyWith(color: colors.onSurfaceVariant),
                      ),
                    ],
                  ),
              ],
            ),
            if (bullets.isNotEmpty) ...[
              const SizedBox(height: 10),
              for (final line in bullets)
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(top: 6, right: 8),
                        child: Container(
                          width: 4,
                          height: 4,
                          decoration: BoxDecoration(
                            color: colors.primary,
                            shape: BoxShape.circle,
                          ),
                        ),
                      ),
                      Expanded(
                        child: Text(
                          line,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colors.onSurfaceVariant,
                            height: 1.38,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
            const SizedBox(height: 10),
            Divider(height: 1, color: colors.outlineVariant.withValues(alpha: 0.6)),
            const SizedBox(height: 6),
            Row(
              children: [
                IconButton(
                  onPressed: canMoveUp ? onMoveUp : null,
                  tooltip: 'Move up',
                  iconSize: 19,
                  visualDensity: VisualDensity.compact,
                  icon: const Icon(Icons.arrow_upward_rounded),
                ),
                IconButton(
                  onPressed: canMoveDown ? onMoveDown : null,
                  tooltip: 'Move down',
                  iconSize: 19,
                  visualDensity: VisualDensity.compact,
                  icon: const Icon(Icons.arrow_downward_rounded),
                ),
                const Spacer(),
                TextButton.icon(
                  onPressed: onEdit,
                  icon: const Icon(Icons.edit_outlined, size: 16),
                  label: const Text('Edit'),
                ),
                TextButton.icon(
                  onPressed: onDelete,
                  style: TextButton.styleFrom(foregroundColor: colors.error),
                  icon: const Icon(Icons.delete_outline, size: 16),
                  label: const Text('Delete'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
