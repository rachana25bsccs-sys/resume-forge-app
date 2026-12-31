import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ResumeSectionConfig {
  const ResumeSectionConfig({
    required this.id,
    required this.label,
    required this.visible,
  });

  final String id;
  final String label;
  final bool visible;

  static const List<ResumeSectionConfig> defaults = <ResumeSectionConfig>[
    ResumeSectionConfig(id: 'objective', label: 'Career Objective', visible: true),
    ResumeSectionConfig(id: 'skills', label: 'Skills', visible: true),
    ResumeSectionConfig(id: 'experience', label: 'Work Experience', visible: true),
    ResumeSectionConfig(id: 'projects', label: 'Projects', visible: true),
    ResumeSectionConfig(id: 'education', label: 'Education', visible: true),
  ];

  ResumeSectionConfig copyWith({bool? visible}) {
    return ResumeSectionConfig(
      id: id,
      label: label,
      visible: visible ?? this.visible,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'label': label,
        'visible': visible,
      };

  factory ResumeSectionConfig.fromJson(Map<String, dynamic> json) {
    return ResumeSectionConfig(
      id: json['id'] as String? ?? 'objective',
      label: json['label'] as String? ?? 'Section',
      visible: json['visible'] as bool? ?? true,
    );
  }
}

class ResumeEditorScreen extends StatefulWidget {
  const ResumeEditorScreen({
    super.key,
    this.onJumpToBuilderTab,
    this.onSaved,
  });

  final ValueChanged<int>? onJumpToBuilderTab;
  final VoidCallback? onSaved;

  @override
  State<ResumeEditorScreen> createState() => _ResumeEditorScreenState();
}

class _ResumeEditorScreenState extends State<ResumeEditorScreen> {
  static const _prefName = 'rf_user_name';
  static const _prefRole = 'rf_user_role';
  static const _prefEmail = 'rf_user_email';
  static const _prefPhone = 'rf_user_phone';
  static const _prefLocation = 'rf_user_location';
  static const _prefLink = 'rf_user_link';
  static const _prefSections = 'rf_resume_sections';

  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _roleController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _locationController = TextEditingController();
  final _linkController = TextEditingController();

  bool _isLoading = true;
  bool _isSaving = false;
  List<ResumeSectionConfig> _sections = List.of(ResumeSectionConfig.defaults);

  @override
  void initState() {
    super.initState();
    _loadEditorData();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _roleController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _locationController.dispose();
    _linkController.dispose();
    super.dispose();
  }

  Future<void> _loadEditorData() async {
    final prefs = await SharedPreferences.getInstance();
    final name = prefs.getString(_prefName) ?? '';
    _nameController.text = name == 'Guest' ? '' : name;
    _roleController.text = prefs.getString(_prefRole) ?? '';
    _emailController.text = prefs.getString(_prefEmail) ?? '';
    _phoneController.text = prefs.getString(_prefPhone) ?? '';
    _locationController.text = prefs.getString(_prefLocation) ?? '';
    _linkController.text = prefs.getString(_prefLink) ?? '';

    final rawSections = prefs.getString(_prefSections);
    if (rawSections != null && rawSections.isNotEmpty) {
      try {
        final decoded = jsonDecode(rawSections) as List<dynamic>;
        final parsed = decoded
            .whereType<Map<String, dynamic>>()
            .map(ResumeSectionConfig.fromJson)
            .toList();
        if (parsed.isNotEmpty) {
          _sections = parsed;
        }
      } catch (_) {
        _sections = List.of(ResumeSectionConfig.defaults);
      }
    }

    if (!mounted) return;
    setState(() => _isLoading = false);
  }

  Future<void> _saveChanges() async {
    final form = _formKey.currentState;
    if (form == null || !form.validate()) return;

    setState(() => _isSaving = true);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefName, _nameController.text.trim());
    await prefs.setString(_prefRole, _roleController.text.trim());
    await prefs.setString(_prefEmail, _emailController.text.trim());
    await prefs.setString(_prefPhone, _phoneController.text.trim());
    await prefs.setString(_prefLocation, _locationController.text.trim());
    await prefs.setString(_prefLink, _linkController.text.trim());
    await prefs.setString(
      _prefSections,
      jsonEncode(_sections.map((s) => s.toJson()).toList()),
    );

    if (!mounted) return;
    setState(() => _isSaving = false);
    widget.onSaved?.call();

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(
          content: Text('Resume header & section layout saved.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    Navigator.of(context).maybePop(true);
  }

  void _moveSection(int index, int delta) {
    final target = index + delta;
    if (target < 0 || target >= _sections.length) return;
    setState(() {
      final item = _sections.removeAt(index);
      _sections.insert(target, item);
    });
  }

  int _builderTabForSection(String id) => switch (id) {
        'education' => 0,
        'skills' => 1,
        'experience' => 2,
        'projects' => 3,
        'objective' => 4,
        _ => 0,
      };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Edit Resume',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: FilledButton.icon(
              onPressed: _isSaving ? null : _saveChanges,
              icon: const Icon(Icons.check_rounded, size: 18),
              label: const Text('Save'),
            ),
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 28),
              children: [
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
                              Icon(Icons.person_pin_outlined, color: colors.primary),
                              const SizedBox(width: 8),
                              Text(
                                'Header & Contact Details',
                                style: theme.textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          TextFormField(
                            controller: _nameController,
                            textInputAction: TextInputAction.next,
                            textCapitalization: TextCapitalization.words,
                            decoration: InputDecoration(
                              labelText: 'Full name',
                              hintText: 'e.g. Aarav Kumar',
                              prefixIcon: const Icon(Icons.person_outline),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            validator: (value) {
                              if (value == null || value.trim().length < 2) {
                                return 'Enter your full name';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: _roleController,
                            textInputAction: TextInputAction.next,
                            textCapitalization: TextCapitalization.words,
                            decoration: InputDecoration(
                              labelText: 'Headline / Target role',
                              hintText: 'e.g. Flutter Developer',
                              prefixIcon: const Icon(Icons.work_outline),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: _emailController,
                            keyboardType: TextInputType.emailAddress,
                            textInputAction: TextInputAction.next,
                            decoration: InputDecoration(
                              labelText: 'Email address',
                              hintText: 'you@example.com',
                              prefixIcon: const Icon(Icons.mail_outline),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                child: TextFormField(
                                  controller: _phoneController,
                                  keyboardType: TextInputType.phone,
                                  textInputAction: TextInputAction.next,
                                  decoration: InputDecoration(
                                    labelText: 'Phone',
                                    hintText: '+91 98765...',
                                    prefixIcon: const Icon(Icons.phone_outlined, size: 19),
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: TextFormField(
                                  controller: _locationController,
                                  textInputAction: TextInputAction.next,
                                  textCapitalization: TextCapitalization.words,
                                  decoration: InputDecoration(
                                    labelText: 'City / Location',
                                    hintText: 'Coimbatore',
                                    prefixIcon: const Icon(Icons.location_on_outlined, size: 19),
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: _linkController,
                            keyboardType: TextInputType.url,
                            textInputAction: TextInputAction.done,
                            decoration: InputDecoration(
                              labelText: 'LinkedIn / Portfolio URL (optional)',
                              hintText: 'https://linkedin.com/in/username',
                              prefixIcon: const Icon(Icons.link_rounded),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Section Order & Visibility',
                      style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                    ),
                    TextButton(
                      onPressed: () {
                        setState(() => _sections = List.of(ResumeSectionConfig.defaults));
                      },
                      child: const Text('Reset order'),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                for (var i = 0; i < _sections.length; i++) ...[
                  Card(
                    margin: EdgeInsets.zero,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      child: Row(
                        children: [
                          IconButton(
                            onPressed: i > 0 ? () => _moveSection(i, -1) : null,
                            tooltip: 'Move up',
                            visualDensity: VisualDensity.compact,
                            icon: const Icon(Icons.arrow_upward_rounded, size: 19),
                          ),
                          IconButton(
                            onPressed: i < _sections.length - 1 ? () => _moveSection(i, 1) : null,
                            tooltip: 'Move down',
                            visualDensity: VisualDensity.compact,
                            icon: const Icon(Icons.arrow_downward_rounded, size: 19),
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              _sections[i].label,
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w700,
                                color: _sections[i].visible
                                    ? colors.onSurface
                                    : colors.onSurfaceVariant,
                              ),
                            ),
                          ),
                          if (widget.onJumpToBuilderTab != null)
                            IconButton(
                              onPressed: () {
                                Navigator.of(context).maybePop();
                                widget.onJumpToBuilderTab!(_builderTabForSection(_sections[i].id));
                              },
                              tooltip: 'Edit ${_sections[i].label}',
                              icon: const Icon(Icons.edit_outlined, size: 18),
                            ),
                          Switch(
                            value: _sections[i].visible,
                            onChanged: (value) {
                              setState(() {
                                _sections[i] = _sections[i].copyWith(visible: value);
                              });
                            },
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
                const SizedBox(height: 12),
                FilledButton.icon(
                  onPressed: _isSaving ? null : _saveChanges,
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  icon: const Icon(Icons.save_outlined),
                  label: const Text(
                    'Save resume changes',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
    );
  }
}
