import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/project_entry.dart';

class ProjectsScreen extends StatefulWidget {
  const ProjectsScreen({super.key, this.embedded = false});

  final bool embedded;

  @override
  State<ProjectsScreen> createState() => _ProjectsScreenState();
}

class _ProjectsScreenState extends State<ProjectsScreen> {
  static const _storageKey = 'rf_project_entries';
  static const _techSuggestions = <String>[
    'Flutter',
    'Dart',
    'Firebase',
    'Node.js',
    'Python',
    'SQL',
    'REST API',
  ];

  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _roleController = TextEditingController();
  final _techController = TextEditingController();
  final _urlController = TextEditingController();
  final _highlightsController = TextEditingController();

  final List<ProjectEntry> _entries = [];
  bool _isLoading = true;
  bool _showForm = true;
  String _status = ProjectEntry.statuses.first;
  String? _editingId;

  @override
  void initState() {
    super.initState();
    _loadEntries();
  }

  @override
  void dispose() {
    _titleController.dispose();
    _roleController.dispose();
    _techController.dispose();
    _urlController.dispose();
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
            decoded.whereType<Map<String, dynamic>>().map(ProjectEntry.fromJson),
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

  List<String> _parseTechStack(String raw) {
    final seen = <String>{};
    final result = <String>[];
    for (final part in raw.split(',')) {
      final cleaned = part.trim();
      final key = cleaned.toLowerCase();
      if (cleaned.isNotEmpty && seen.add(key)) {
        result.add(cleaned);
      }
    }
    return result;
  }

  void _addTechSuggestion(String tech) {
    final current = _parseTechStack(_techController.text);
    final exists = current.any((item) => item.toLowerCase() == tech.toLowerCase());
    if (exists) return;
    current.add(tech);
    _techController.text = current.join(', ');
    setState(() {});
  }

  void _resetForm({bool hide = false}) {
    _formKey.currentState?.reset();
    _titleController.clear();
    _roleController.clear();
    _techController.clear();
    _urlController.clear();
    _highlightsController.clear();
    setState(() {
      _editingId = null;
      _status = ProjectEntry.statuses.first;
      if (hide) _showForm = false;
    });
  }

  void _startAdd() {
    _resetForm();
    setState(() => _showForm = true);
  }

  void _startEdit(ProjectEntry entry) {
    _titleController.text = entry.title;
    _roleController.text = entry.role;
    _techController.text = entry.techStack.join(', ');
    _urlController.text = entry.projectUrl;
    _highlightsController.text = entry.highlights;
    setState(() {
      _editingId = entry.id;
      _status = entry.status;
      _showForm = true;
    });
  }

  Future<void> _saveEntry() async {
    final form = _formKey.currentState;
    if (form == null || !form.validate()) return;

    final entry = ProjectEntry(
      id: _editingId ?? DateTime.now().microsecondsSinceEpoch.toString(),
      title: _titleController.text.trim(),
      role: _roleController.text.trim(),
      status: _status,
      techStack: _parseTechStack(_techController.text),
      projectUrl: _urlController.text.trim(),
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
    _showSnack(wasEditing ? 'Project updated.' : 'Project saved.');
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
          content: Text('Removed ${removed.title}.'),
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

  Color _statusColor(String status) => switch (status) {
        'Completed' => const Color(0xFF0F766E),
        'In Progress' => const Color(0xFFD97706),
        'Open Source' => const Color(0xFF2563EB),
        _ => const Color(0xFF7C3AED),
      };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final parsedPreview = _parseTechStack(_techController.text);

    final bodyContent = _isLoading
        ? const Center(child: CircularProgressIndicator())
        : ListView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
            children: [
              _ProjectsBanner(entryCount: _entries.length),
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
                                    : Icons.rocket_launch_outlined,
                                color: colors.primary,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  _editingId != null ? 'Edit project' : 'Add a project',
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
                            controller: _titleController,
                            textInputAction: TextInputAction.next,
                            textCapitalization: TextCapitalization.words,
                            decoration: InputDecoration(
                              labelText: 'Project title',
                              hintText: 'e.g. Resume Forge App',
                              prefixIcon: const Icon(Icons.folder_special_outlined),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            validator: (value) {
                              if (value == null || value.trim().length < 2) {
                                return 'Enter a project title';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 14),
                          TextFormField(
                            controller: _roleController,
                            textInputAction: TextInputAction.next,
                            textCapitalization: TextCapitalization.words,
                            decoration: InputDecoration(
                              labelText: 'Your role (optional)',
                              hintText: 'e.g. Solo Developer / UI & Backend',
                              prefixIcon: const Icon(Icons.person_outline),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                          ),
                          const SizedBox(height: 14),
                          Text(
                            'Status',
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
                              for (final status in ProjectEntry.statuses)
                                ChoiceChip(
                                  label: Text(status),
                                  selected: _status == status,
                                  onSelected: (_) => setState(() => _status = status),
                                ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          TextFormField(
                            controller: _techController,
                            textInputAction: TextInputAction.next,
                            onChanged: (_) => setState(() {}),
                            decoration: InputDecoration(
                              labelText: 'Tech stack (comma separated)',
                              hintText: 'e.g. Flutter, Dart, SharedPreferences',
                              prefixIcon: const Icon(Icons.code_rounded),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 8,
                            runSpacing: 6,
                            children: [
                              for (final tech in _techSuggestions)
                                ActionChip(
                                  avatar: Icon(
                                    parsedPreview.any((t) => t.toLowerCase() == tech.toLowerCase())
                                        ? Icons.check_circle_rounded
                                        : Icons.add_rounded,
                                    size: 16,
                                    color: parsedPreview.any((t) => t.toLowerCase() == tech.toLowerCase())
                                        ? const Color(0xFF0F766E)
                                        : colors.primary,
                                  ),
                                  label: Text(tech),
                                  onPressed: () => _addTechSuggestion(tech),
                                ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          TextFormField(
                            controller: _urlController,
                            keyboardType: TextInputType.url,
                            textInputAction: TextInputAction.next,
                            decoration: InputDecoration(
                              labelText: 'GitHub or live URL (optional)',
                              hintText: 'https://github.com/you/project',
                              prefixIcon: const Icon(Icons.link_rounded),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            validator: (value) {
                              final text = value?.trim() ?? '';
                              if (text.isEmpty) return null;
                              final uri = Uri.tryParse(text);
                              if (uri == null || !uri.hasScheme || !uri.host.contains('.')) {
                                return 'Enter a valid URL starting with https://';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 14),
                          TextFormField(
                            controller: _highlightsController,
                            minLines: 3,
                            maxLines: 6,
                            textCapitalization: TextCapitalization.sentences,
                            decoration: InputDecoration(
                              labelText: 'Highlights & impact',
                              hintText: '• Built offline resume forms with Material 3\n• Added instant draft persistence and ATS tips',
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
                                    _editingId != null ? 'Update project' : 'Save project',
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
                    'Saved projects (${_entries.length})',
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
                          Icons.rocket_launch_outlined,
                          size: 36,
                          color: colors.onSurfaceVariant.withValues(alpha: 0.7),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          'No projects added yet',
                          style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Showcase your best apps, hackathons, or academic builds with tech stack tags.',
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
                  _ProjectCard(
                    entry: _entries[i],
                    statusColor: _statusColor(_entries[i].status),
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
          'Projects',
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

class _ProjectsBanner extends StatelessWidget {
  const _ProjectsBanner({required this.entryCount});

  final int entryCount;

  @override
  Widget build(BuildContext context) {
    final label = entryCount == 0
        ? 'Highlight apps, capstones, and open-source work'
        : '$entryCount ${entryCount == 1 ? 'project' : 'projects'} saved offline';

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
            child: const Icon(Icons.rocket_launch_rounded, color: Colors.white, size: 24),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Featured Projects',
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

class _ProjectCard extends StatelessWidget {
  const _ProjectCard({
    required this.entry,
    required this.statusColor,
    required this.canMoveUp,
    required this.canMoveDown,
    required this.onMoveUp,
    required this.onMoveDown,
    required this.onEdit,
    required this.onDelete,
  });

  final ProjectEntry entry;
  final Color statusColor;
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
                    Icons.folder_special_outlined,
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
                        entry.title,
                        style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                      ),
                      if (entry.role.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          entry.role,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colors.onSurfaceVariant,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    entry.status,
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                      color: statusColor,
                    ),
                  ),
                ),
              ],
            ),
            if (entry.techStack.isNotEmpty) ...[
              const SizedBox(height: 10),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final tech in entry.techStack)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                      decoration: BoxDecoration(
                        color: colors.surfaceContainerHighest.withValues(alpha: 0.8),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        tech,
                        style: theme.textTheme.labelSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                ],
              ),
            ],
            if (entry.projectUrl.isNotEmpty) ...[
              const SizedBox(height: 8),
              Row(
                children: [
                  Icon(Icons.link_rounded, size: 15, color: colors.primary),
                  const SizedBox(width: 5),
                  Expanded(
                    child: Text(
                      entry.projectUrl,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: colors.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ],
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
