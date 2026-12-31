import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/resume_template.dart';
import '../models/saved_resume.dart';

class SavedResumesScreen extends StatefulWidget {
  const SavedResumesScreen({
    super.key,
    this.onResumeLoaded,
  });

  final VoidCallback? onResumeLoaded;

  @override
  State<SavedResumesScreen> createState() => _SavedResumesScreenState();
}

class _SavedResumesScreenState extends State<SavedResumesScreen> {
  static const _storageKey = 'rf_saved_resumes';

  List<SavedResume> _items = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_storageKey);
    final loaded = <SavedResume>[];
    if (raw != null && raw.isNotEmpty) {
      try {
        final decoded = jsonDecode(raw) as List<dynamic>;
        loaded.addAll(
          decoded.whereType<Map<String, dynamic>>().map(SavedResume.fromJson),
        );
      } catch (_) {
        loaded.clear();
      }
    }
    if (!mounted) return;
    setState(() {
      _items = loaded;
      _isLoading = false;
    });
  }

  Future<void> _persist() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _storageKey,
      jsonEncode(_items.map((item) => item.toJson()).toList()),
    );
  }

  Future<void> _loadIntoWorkspace(SavedResume resume) async {
    final prefs = await SharedPreferences.getInstance();
    final s = resume.snapshot;

    Future<void> setOrRemove(String key, String? value) async {
      if (value != null && value.isNotEmpty) {
        await prefs.setString(key, value);
      } else {
        await prefs.remove(key);
      }
    }

    await setOrRemove('rf_user_name', s['name'] as String?);
    await setOrRemove('rf_user_role', s['role'] as String?);
    await setOrRemove('rf_user_email', s['email'] as String?);
    await setOrRemove('rf_user_phone', s['phone'] as String?);
    await setOrRemove('rf_user_location', s['location'] as String?);
    await setOrRemove('rf_user_link', s['portfolioLink'] as String?);
    await setOrRemove('rf_career_objective', s['objective'] as String?);
    await setOrRemove('rf_selected_template_id', resume.templateId);
    await setOrRemove('rf_resume_sections', s['sections'] as String?);
    await setOrRemove('rf_education_entries', s['education'] as String?);
    await setOrRemove('rf_skill_entries', s['skills'] as String?);
    await setOrRemove('rf_experience_entries', s['experience'] as String?);
    await setOrRemove('rf_project_entries', s['projects'] as String?);

    if (!mounted) return;
    widget.onResumeLoaded?.call();
    _showSnack('Loaded "${resume.title}" into active workspace.');
    Navigator.of(context).maybePop(true);
  }

  Future<void> _renameResume(int index) async {
    final current = _items[index];
    final controller = TextEditingController(text: current.title);
    final newTitle = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Rename saved resume'),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: InputDecoration(
            labelText: 'Resume title',
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(controller.text.trim()),
            child: const Text('Rename'),
          ),
        ],
      ),
    );
    controller.dispose();

    if (newTitle == null || newTitle.isEmpty) return;
    setState(() {
      _items[index] = current.copyWith(
        title: newTitle,
        updatedAtIso: DateTime.now().toIso8601String(),
      );
    });
    await _persist();
  }

  Future<void> _duplicateResume(int index) async {
    final source = _items[index];
    final copy = SavedResume(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      title: '${source.title} (Copy)',
      updatedAtIso: DateTime.now().toIso8601String(),
      templateId: source.templateId,
      atsScore: source.atsScore,
      snapshot: Map<String, dynamic>.from(source.snapshot),
    );
    setState(() => _items.insert(0, copy));
    await _persist();
    if (!mounted) return;
    _showSnack('Duplicated "${source.title}".');
  }

  Future<void> _deleteResume(int index) async {
    final removed = _items[index];
    setState(() => _items.removeAt(index));
    await _persist();
    if (!mounted) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('Deleted "${removed.title}".'),
          behavior: SnackBarBehavior.floating,
          action: SnackBarAction(
            label: 'Undo',
            onPressed: () async {
              setState(() {
                final restoreIdx = index.clamp(0, _items.length);
                _items.insert(restoreIdx, removed);
              });
              await _persist();
            },
          ),
        ),
      );
  }

  void _showSnack(String msg) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(msg), behavior: SnackBarBehavior.floating),
      );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Saved Resumes',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _items.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(28),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.folder_open_rounded,
                          size: 48,
                          color: colors.onSurfaceVariant.withValues(alpha: 0.65),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'No saved resumes yet',
                          style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Open Preview and tap "Save resume" to store named versions for different job roles.',
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colors.onSurfaceVariant,
                            height: 1.4,
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
                  itemCount: _items.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final item = _items[index];
                    final template = ResumeTemplate.byId(item.templateId);
                    final scoreColor = item.atsScore >= 80
                        ? const Color(0xFF0F766E)
                        : const Color(0xFFD97706);

                    return Card(
                      margin: EdgeInsets.zero,
                      child: Padding(
                        padding: const EdgeInsets.all(15),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  width: 42,
                                  height: 42,
                                  decoration: BoxDecoration(
                                    color: template.primaryColor.withValues(alpha: 0.14),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Icon(
                                    Icons.description_outlined,
                                    color: template.primaryColor,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        item.title,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: theme.textTheme.titleSmall?.copyWith(
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      Text(
                                        '${template.name} • ${item.formattedDate}',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: theme.textTheme.labelSmall?.copyWith(
                                          color: colors.onSurfaceVariant,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: scoreColor.withValues(alpha: 0.12),
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: Text(
                                    'ATS ${item.atsScore}%',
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
                            Row(
                              children: [
                                Expanded(
                                  child: FilledButton.tonalIcon(
                                    onPressed: () => _loadIntoWorkspace(item),
                                    icon: const Icon(Icons.upload_file_rounded, size: 17),
                                    label: const Text('Load'),
                                  ),
                                ),
                                const SizedBox(width: 6),
                                IconButton(
                                  onPressed: () => _renameResume(index),
                                  tooltip: 'Rename',
                                  icon: const Icon(Icons.drive_file_rename_outline, size: 20),
                                ),
                                IconButton(
                                  onPressed: () => _duplicateResume(index),
                                  tooltip: 'Duplicate',
                                  icon: const Icon(Icons.content_copy_rounded, size: 19),
                                ),
                                IconButton(
                                  onPressed: () => _deleteResume(index),
                                  tooltip: 'Delete',
                                  color: colors.error,
                                  icon: const Icon(Icons.delete_outline, size: 20),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
    );
  }
}
