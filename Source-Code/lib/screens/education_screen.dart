import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/education_entry.dart';

class EducationScreen extends StatefulWidget {
  const EducationScreen({super.key, this.embedded = false});

  final bool embedded;

  @override
  State<EducationScreen> createState() => _EducationScreenState();
}

class _EducationScreenState extends State<EducationScreen> {
  static const _storageKey = 'rf_education_entries';
  static const _degreeSuggestions = <String>[
    'B.Sc.',
    'B.Tech',
    'BCA',
    'M.Sc.',
    'MBA',
    'Diploma',
    'High School',
  ];

  final _formKey = GlobalKey<FormState>();
  final _institutionController = TextEditingController();
  final _degreeController = TextEditingController();
  final _fieldController = TextEditingController();
  final _locationController = TextEditingController();
  final _startDateController = TextEditingController();
  final _endDateController = TextEditingController();
  final _gradeValueController = TextEditingController();
  final _highlightsController = TextEditingController();

  final List<EducationEntry> _entries = [];
  bool _isLoading = true;
  bool _showForm = true;
  bool _isCurrent = false;
  String _gradeType = 'CGPA';
  String? _editingId;

  @override
  void initState() {
    super.initState();
    _loadEntries();
  }

  @override
  void dispose() {
    _institutionController.dispose();
    _degreeController.dispose();
    _fieldController.dispose();
    _locationController.dispose();
    _startDateController.dispose();
    _endDateController.dispose();
    _gradeValueController.dispose();
    _highlightsController.dispose();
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
            decoded.whereType<Map<String, dynamic>>().map(EducationEntry.fromJson),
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
    _institutionController.clear();
    _degreeController.clear();
    _fieldController.clear();
    _locationController.clear();
    _startDateController.clear();
    _endDateController.clear();
    _gradeValueController.clear();
    _highlightsController.clear();
    setState(() {
      _editingId = null;
      _isCurrent = false;
      _gradeType = 'CGPA';
      if (hide) _showForm = false;
    });
  }

  void _startAdd() {
    _resetForm();
    setState(() => _showForm = true);
  }

  void _startEdit(EducationEntry entry) {
    _institutionController.text = entry.institution;
    _degreeController.text = entry.degree;
    _fieldController.text = entry.fieldOfStudy;
    _locationController.text = entry.location;
    _startDateController.text = entry.startDate;
    _endDateController.text = entry.endDate;
    _gradeValueController.text = entry.gradeValue;
    _highlightsController.text = entry.highlights;
    setState(() {
      _editingId = entry.id;
      _isCurrent = entry.isCurrent;
      _gradeType = entry.gradeType;
      _showForm = true;
    });
  }

  Future<void> _saveEntry() async {
    final form = _formKey.currentState;
    if (form == null || !form.validate()) return;

    final entry = EducationEntry(
      id: _editingId ?? DateTime.now().microsecondsSinceEpoch.toString(),
      institution: _institutionController.text.trim(),
      degree: _degreeController.text.trim(),
      fieldOfStudy: _fieldController.text.trim(),
      location: _locationController.text.trim(),
      startDate: _startDateController.text.trim(),
      endDate: _isCurrent ? '' : _endDateController.text.trim(),
      isCurrent: _isCurrent,
      gradeType: _gradeType,
      gradeValue: _gradeValueController.text.trim(),
      highlights: _highlightsController.text.trim(),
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
    _showSnack(wasEditing ? 'Education entry updated.' : 'Education entry saved.');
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
          content: Text('Removed ${removed.degree} at ${removed.institution}.'),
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

  String? _validateGrade(String? raw) {
    final text = raw?.trim() ?? '';
    if (text.isEmpty) return null;
    final parsed = double.tryParse(text);
    if (parsed == null || parsed < 0) {
      return 'Enter a valid number';
    }
    if (_gradeType == 'Percentage' && parsed > 100) {
      return 'Must be 100 or less';
    }
    if (_gradeType == 'CGPA' && parsed > 10) {
      return 'Must be 10 or less';
    }
    if (_gradeType == 'GPA' && parsed > 4.0) {
      return 'Must be 4.0 or less';
    }
    return null;
  }

  String _gradeHint() {
    return switch (_gradeType) {
      'Percentage' => 'e.g. 86.5',
      'GPA' => 'e.g. 3.8',
      _ => 'e.g. 8.9',
    };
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
              _EducationHeaderBanner(entryCount: _entries.length),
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
                                      : Icons.school_outlined,
                                  color: colors.primary,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    _editingId != null
                                        ? 'Edit education entry'
                                        : 'Add education details',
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
                              controller: _institutionController,
                              textInputAction: TextInputAction.next,
                              textCapitalization: TextCapitalization.words,
                              decoration: InputDecoration(
                                labelText: 'Institution / University',
                                hintText: 'e.g. Bharathiar University',
                                prefixIcon: const Icon(Icons.account_balance_outlined),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                              validator: (value) {
                                if (value == null || value.trim().length < 2) {
                                  return 'Enter the school or university name';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 14),
                            Text(
                              'Quick-pick degree',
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
                                for (final degree in _degreeSuggestions)
                                  ChoiceChip(
                                    label: Text(degree),
                                    selected: _degreeController.text.trim() == degree,
                                    onSelected: (_) {
                                      setState(() => _degreeController.text = degree);
                                    },
                                  ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            TextFormField(
                              controller: _degreeController,
                              textInputAction: TextInputAction.next,
                              textCapitalization: TextCapitalization.words,
                              onChanged: (_) => setState(() {}),
                              decoration: InputDecoration(
                                labelText: 'Degree / Qualification',
                                hintText: 'e.g. B.Sc. Computer Science',
                                prefixIcon: const Icon(Icons.workspace_premium_outlined),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                              validator: (value) {
                                if (value == null || value.trim().isEmpty) {
                                  return 'Enter your degree or qualification';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 14),
                            TextFormField(
                              controller: _fieldController,
                              textInputAction: TextInputAction.next,
                              textCapitalization: TextCapitalization.words,
                              decoration: InputDecoration(
                                labelText: 'Field of study / Major',
                                hintText: 'e.g. Computer Science',
                                prefixIcon: const Icon(Icons.menu_book_outlined),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                              validator: (value) {
                                if (value == null || value.trim().isEmpty) {
                                  return 'Enter your field of study';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 14),
                            TextFormField(
                              controller: _locationController,
                              textInputAction: TextInputAction.next,
                              textCapitalization: TextCapitalization.words,
                              decoration: InputDecoration(
                                labelText: 'Location (optional)',
                                hintText: 'e.g. Coimbatore, India',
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
                                      labelText: 'Start year',
                                      hintText: 'e.g. 2023',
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
                                      labelText: _isCurrent ? 'Present' : 'End year',
                                      hintText: _isCurrent ? 'Ongoing' : 'e.g. 2026',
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
                              title: const Text('Currently studying here'),
                              value: _isCurrent,
                              onChanged: (value) => setState(() {
                                _isCurrent = value;
                                if (value) _endDateController.clear();
                              }),
                            ),
                            const SizedBox(height: 10),
                            Text(
                              'Grade / Score (optional)',
                              style: theme.textTheme.labelMedium?.copyWith(
                                color: colors.onSurfaceVariant,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 8),
                            SegmentedButton<String>(
                              showSelectedIcon: false,
                              segments: const [
                                ButtonSegment(value: 'CGPA', label: Text('CGPA')),
                                ButtonSegment(value: 'Percentage', label: Text('Percent')),
                                ButtonSegment(value: 'GPA', label: Text('GPA')),
                              ],
                              selected: {_gradeType},
                              onSelectionChanged: (selection) {
                                setState(() => _gradeType = selection.first);
                              },
                            ),
                            const SizedBox(height: 10),
                            TextFormField(
                              controller: _gradeValueController,
                              keyboardType: const TextInputType.numberWithOptions(decimal: true),
                              textInputAction: TextInputAction.next,
                              decoration: InputDecoration(
                                labelText: '$_gradeType score',
                                hintText: _gradeHint(),
                                prefixIcon: const Icon(Icons.grade_outlined),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                              validator: _validateGrade,
                            ),
                            const SizedBox(height: 14),
                            TextFormField(
                              controller: _highlightsController,
                              minLines: 2,
                              maxLines: 4,
                              textCapitalization: TextCapitalization.sentences,
                              decoration: InputDecoration(
                                labelText: 'Honors & coursework (optional)',
                                hintText:
                                    'e.g. Dean’s List, Data Structures, Machine Learning club',
                                alignLabelWithHint: true,
                                prefixIcon: const Icon(Icons.auto_awesome_outlined),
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
                                      _editingId != null ? 'Update education' : 'Save education',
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
                      'Saved education (${_entries.length})',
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
                            Icons.school_outlined,
                            size: 36,
                            color: colors.onSurfaceVariant.withValues(alpha: 0.7),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            'No education entries yet',
                            style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Add your most recent degree first so recruiters see it right away.',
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
                    _EducationCard(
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
          'Education',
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

class _EducationHeaderBanner extends StatelessWidget {
  const _EducationHeaderBanner({required this.entryCount});

  final int entryCount;

  @override
  Widget build(BuildContext context) {
    final label = entryCount == 0
        ? 'Start with your highest or latest degree'
        : '$entryCount ${entryCount == 1 ? 'qualification' : 'qualifications'} saved offline';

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
            child: const Icon(Icons.school_rounded, color: Colors.white, size: 24),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Academic Background',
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

class _EducationCard extends StatelessWidget {
  const _EducationCard({
    required this.entry,
    required this.canMoveUp,
    required this.canMoveDown,
    required this.onMoveUp,
    required this.onMoveDown,
    required this.onEdit,
    required this.onDelete,
  });

  final EducationEntry entry;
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
    final grade = entry.formattedGrade;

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
                    Icons.school_outlined,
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
                        '${entry.degree} — ${entry.fieldOfStudy}',
                        style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        entry.institution,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colors.onSurfaceVariant,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                if (grade.isNotEmpty)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                    decoration: BoxDecoration(
                      color: const Color(0xFF0F766E).withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      grade,
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF0F766E),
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
            if (entry.highlights.isNotEmpty) ...[
              const SizedBox(height: 10),
              Text(
                entry.highlights,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colors.onSurfaceVariant,
                  height: 1.4,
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
