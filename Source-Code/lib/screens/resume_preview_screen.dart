import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/education_entry.dart';
import '../models/experience_entry.dart';
import '../models/project_entry.dart';
import '../models/resume_template.dart';
import '../models/saved_resume.dart';
import '../models/skill_entry.dart';
import '../services/pdf_saver.dart';
import '../services/resume_pdf_service.dart';
import 'ats_checker_screen.dart';
import 'resume_editor_screen.dart';
import 'saved_resumes_screen.dart';

class PreviewScreen extends StatefulWidget {
  const PreviewScreen({
    super.key,
    this.refreshTrigger = 0,
    this.initialSubTab = 0,
    this.onOpenBuilder,
    this.onTemplateChanged,
  });

  final int refreshTrigger;
  final int initialSubTab;
  final VoidCallback? onOpenBuilder;
  final ValueChanged<ResumeTemplate>? onTemplateChanged;

  @override
  State<PreviewScreen> createState() => _PreviewScreenState();
}

class _PreviewScreenState extends State<PreviewScreen> {
  static const _prefUserName = 'rf_user_name';
  static const _prefUserEmail = 'rf_user_email';
  static const _prefUserRole = 'rf_user_role';
  static const _prefUserPhone = 'rf_user_phone';
  static const _prefUserLocation = 'rf_user_location';
  static const _prefUserLink = 'rf_user_link';
  static const _prefSections = 'rf_resume_sections';
  static const _prefObjective = 'rf_career_objective';
  static const _prefEducation = 'rf_education_entries';
  static const _prefSkills = 'rf_skill_entries';
  static const _prefExperience = 'rf_experience_entries';
  static const _prefProjects = 'rf_project_entries';
  static const _prefTemplate = 'rf_selected_template_id';

  bool _isLoading = true;
  int _subTab = 0;
  String _name = '';
  String _email = '';
  String _role = '';
  String _phone = '';
  String _location = '';
  String _portfolioLink = '';
  String _objective = '';
  String _templateId = ResumeTemplate.catalog.first.id;
  List<ResumeSectionConfig> _sections = List.of(ResumeSectionConfig.defaults);
  List<EducationEntry> _education = [];
  List<SkillEntry> _skills = [];
  List<ExperienceEntry> _experience = [];
  List<ProjectEntry> _projects = [];

  @override
  void initState() {
    super.initState();
    _subTab = widget.initialSubTab;
    _loadResumeData();
  }

  @override
  void didUpdateWidget(covariant PreviewScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.refreshTrigger != oldWidget.refreshTrigger) {
      _loadResumeData();
    }
    if (widget.initialSubTab != oldWidget.initialSubTab) {
      setState(() => _subTab = widget.initialSubTab);
    }
  }

  Future<void> _loadResumeData() async {
    final prefs = await SharedPreferences.getInstance();
    final name = prefs.getString(_prefUserName) ?? '';
    final email = prefs.getString(_prefUserEmail) ?? '';
    final role = prefs.getString(_prefUserRole) ?? '';
    final phone = prefs.getString(_prefUserPhone) ?? '';
    final location = prefs.getString(_prefUserLocation) ?? '';
    final portfolioLink = prefs.getString(_prefUserLink) ?? '';
    final objective = prefs.getString(_prefObjective) ?? '';
    final templateId = prefs.getString(_prefTemplate) ?? ResumeTemplate.catalog.first.id;
    final sections = _decodeList(prefs.getString(_prefSections), ResumeSectionConfig.fromJson);

    final education = _decodeList(prefs.getString(_prefEducation), EducationEntry.fromJson);
    final skills = _decodeList(prefs.getString(_prefSkills), SkillEntry.fromJson);
    final experience = _decodeList(prefs.getString(_prefExperience), ExperienceEntry.fromJson);
    final projects = _decodeList(prefs.getString(_prefProjects), ProjectEntry.fromJson);

    if (!mounted) return;
    setState(() {
      _name = name;
      _email = email;
      _role = role;
      _phone = phone;
      _location = location;
      _portfolioLink = portfolioLink;
      _objective = objective;
      _templateId = templateId;
      _sections = sections.isNotEmpty ? sections : List.of(ResumeSectionConfig.defaults);
      _education = education;
      _skills = skills;
      _experience = experience;
      _projects = projects;
      _isLoading = false;
    });
  }

  List<T> _decodeList<T>(String? raw, T Function(Map<String, dynamic>) fromJson) {
    if (raw == null || raw.isEmpty) return [];
    try {
      final decoded = jsonDecode(raw) as List<dynamic>;
      return decoded.whereType<Map<String, dynamic>>().map(fromJson).toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> _selectTemplate(ResumeTemplate template) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefTemplate, template.id);
    if (!mounted) return;
    setState(() => _templateId = template.id);
    widget.onTemplateChanged?.call(template);
  }

  int _computeQuickAtsScore() {
    var score = 0;
    if (_name.trim().isNotEmpty && _name != 'Guest') score += 10;
    final objWords = _objective.trim().isEmpty
        ? 0
        : _objective.trim().split(RegExp(r'\s+')).length;
    if (objWords >= 15 && objWords <= 75) {
      score += 15;
    } else if (objWords > 0) {
      score += 8;
    }
    if (_education.isNotEmpty) score += 15;
    score += (_skills.length * 4).clamp(0, 20);
    if (_experience.isNotEmpty) {
      score += 15;
      final hasMetrics = _experience.any(
        (e) => RegExp(r'\d+|built|led|improved|designed|automated', caseSensitive: false)
            .hasMatch(e.achievements),
      );
      if (hasMetrics) score += 10;
    }
    if (_projects.isNotEmpty) score += 15;
    return score;
  }

  Future<void> _copyPlainTextResume() async {
    final displayName = (_name.isEmpty || _name == 'Guest') ? 'Your Name' : _name;
    final buf = StringBuffer()
      ..writeln(displayName.toUpperCase())
      ..writeln([if (_role.isNotEmpty) _role, if (_email.isNotEmpty) _email].join(' | '))
      ..writeln();

    if (_objective.isNotEmpty) {
      buf
        ..writeln('CAREER OBJECTIVE')
        ..writeln(_objective)
        ..writeln();
    }
    if (_skills.isNotEmpty) {
      buf
        ..writeln('SKILLS')
        ..writeln(_skills.map((s) => s.name).join(' • '))
        ..writeln();
    }
    if (_experience.isNotEmpty) {
      buf.writeln('EXPERIENCE');
      for (final x in _experience) {
        buf.writeln('${x.jobTitle} — ${x.company} (${x.formattedDuration})');
        for (final b in x.bulletLines) {
          buf.writeln('  • $b');
        }
      }
      buf.writeln();
    }
    if (_projects.isNotEmpty) {
      buf.writeln('PROJECTS');
      for (final p in _projects) {
        final stack = p.techStack.isNotEmpty ? ' [${p.techStack.join(', ')}]' : '';
        buf.writeln('${p.title}$stack');
        for (final b in p.bulletLines) {
          buf.writeln('  • $b');
        }
      }
      buf.writeln();
    }
    if (_education.isNotEmpty) {
      buf.writeln('EDUCATION');
      for (final e in _education) {
        final grade = e.formattedGrade.isNotEmpty ? ' | ${e.formattedGrade}' : '';
        buf.writeln('${e.degree} in ${e.fieldOfStudy} — ${e.institution} (${e.formattedDuration})$grade');
      }
    }

    await Clipboard.setData(ClipboardData(text: buf.toString().trim()));
    if (!mounted) return;
    _showSnack('Copied plain-text resume to clipboard.');
  }

  Future<void> _saveCurrentResume() async {
    final defaultTitle = _role.trim().isNotEmpty
        ? '$_role Resume'
        : ((_name.trim().isNotEmpty && _name != 'Guest') ? '$_name Resume' : 'My Resume');
    final titleController = TextEditingController(text: defaultTitle);

    final chosenTitle = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Save resume version'),
        content: TextField(
          controller: titleController,
          autofocus: true,
          decoration: InputDecoration(
            labelText: 'Resume name',
            hintText: 'e.g. Flutter Developer v1',
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(titleController.text.trim()),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    titleController.dispose();

    if (chosenTitle == null || chosenTitle.isEmpty) return;

    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('rf_saved_resumes');
    final list = <SavedResume>[];
    if (raw != null && raw.isNotEmpty) {
      try {
        final decoded = jsonDecode(raw) as List<dynamic>;
        list.addAll(decoded.whereType<Map<String, dynamic>>().map(SavedResume.fromJson));
      } catch (_) {}
    }

    final entry = SavedResume(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      title: chosenTitle,
      updatedAtIso: DateTime.now().toIso8601String(),
      templateId: _templateId,
      atsScore: _computeQuickAtsScore(),
      snapshot: {
        'name': _name,
        'role': _role,
        'email': _email,
        'phone': _phone,
        'location': _location,
        'portfolioLink': _portfolioLink,
        'objective': _objective,
        'sections': jsonEncode(_sections.map((s) => s.toJson()).toList()),
        'education': jsonEncode(_education.map((e) => e.toJson()).toList()),
        'skills': jsonEncode(_skills.map((s) => s.toJson()).toList()),
        'experience': jsonEncode(_experience.map((e) => e.toJson()).toList()),
        'projects': jsonEncode(_projects.map((p) => p.toJson()).toList()),
      },
    );

    list.insert(0, entry);
    await prefs.setString('rf_saved_resumes', jsonEncode(list.map((e) => e.toJson()).toList()));
    if (!mounted) return;
    _showSnack('Saved "$chosenTitle" (${list.length} total).');
  }

  Future<void> _openSavedResumes() async {
    await Navigator.of(context).push(
      MaterialPageRoute<bool>(
        builder: (_) => SavedResumesScreen(onResumeLoaded: _loadResumeData),
      ),
    );
    if (mounted) _loadResumeData();
  }

  Future<void> _downloadPdf() async {
    final activeTemplate = ResumeTemplate.byId(_templateId);
    final pdfBytes = ResumePdfService.buildResumePdf(
      template: activeTemplate,
      name: _name,
      role: _role,
      email: _email,
      phone: _phone,
      location: _location,
      portfolioLink: _portfolioLink,
      objective: _objective,
      sections: _sections,
      education: _education,
      skills: _skills,
      experience: _experience,
      projects: _projects,
    );

    final safeName = (_name.trim().isEmpty || _name == 'Guest' ? 'Resume_Forge' : _name.trim())
        .replaceAll(RegExp(r'[^a-zA-Z0-9_\-]+'), '_');
    final fileName = '${safeName}_Resume.pdf';

    try {
      final result = await savePdfBytes(pdfBytes, fileName);
      if (!mounted) return;
      _showSnack(result);
    } catch (_) {
      if (!mounted) return;
      _showSnack('Generated $fileName (${(pdfBytes.length / 1024).toStringAsFixed(1)} KB).');
    }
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
    final activeTemplate = ResumeTemplate.byId(_templateId);
    final atsScore = _computeQuickAtsScore();

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Resume Preview',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        actions: [
          IconButton(
            onPressed: () async {
              await Navigator.of(context).push(
                MaterialPageRoute<bool>(
                  builder: (_) => ResumeEditorScreen(
                    onSaved: _loadResumeData,
                  ),
                ),
              );
              if (mounted) _loadResumeData();
            },
            tooltip: 'Edit resume header & sections',
            icon: const Icon(Icons.edit_note_rounded),
          ),
          IconButton(
            onPressed: _loadResumeData,
            tooltip: 'Refresh preview',
            icon: const Icon(Icons.refresh_rounded),
          ),
          IconButton(
            onPressed: _openSavedResumes,
            tooltip: 'Saved resumes',
            icon: const Icon(Icons.folder_outlined),
          ),
          IconButton(
            onPressed: _saveCurrentResume,
            tooltip: 'Save resume version',
            icon: const Icon(Icons.bookmark_add_outlined),
          ),
          IconButton(
            onPressed: _downloadPdf,
            tooltip: 'Download PDF',
            icon: const Icon(Icons.picture_as_pdf_outlined),
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
              children: [
                SegmentedButton<int>(
                  showSelectedIcon: false,
                  segments: [
                    const ButtonSegment(
                      value: 0,
                      icon: Icon(Icons.description_outlined, size: 18),
                      label: Text('Live Resume'),
                    ),
                    ButtonSegment(
                      value: 1,
                      icon: const Icon(Icons.fact_check_outlined, size: 18),
                      label: Text('ATS ($atsScore%)'),
                    ),
                  ],
                  selected: {_subTab},
                  onSelectionChanged: (sel) => setState(() => _subTab = sel.first),
                ),
                const SizedBox(height: 16),
                if (_subTab == 0) ...[
                  _buildTemplateSwitcher(activeTemplate, theme, colors),
                  const SizedBox(height: 14),
                  _ResumePaperSheet(
                    template: activeTemplate,
                    name: (_name.isEmpty || _name == 'Guest') ? 'Your Name' : _name,
                    email: _email.isEmpty ? 'you@example.com' : _email,
                    role: _role.isEmpty ? 'Target Role' : _role,
                    phone: _phone,
                    location: _location,
                    portfolioLink: _portfolioLink,
                    sections: _sections,
                    objective: _objective,
                    education: _education,
                    skills: _skills,
                    experience: _experience,
                    projects: _projects,
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () async {
                            await Navigator.of(context).push(
                              MaterialPageRoute<bool>(
                                builder: (_) => ResumeEditorScreen(
                                  onSaved: _loadResumeData,
                                ),
                              ),
                            );
                            if (mounted) _loadResumeData();
                          },
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 13),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          icon: const Icon(Icons.tune_rounded, size: 18),
                          label: const Text('Edit resume'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _copyPlainTextResume,
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 13),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          icon: const Icon(Icons.copy_rounded, size: 18),
                          label: const Text('Copy text'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: FilledButton.tonalIcon(
                          onPressed: _saveCurrentResume,
                          style: FilledButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          icon: const Icon(Icons.bookmark_add_outlined, size: 20),
                          label: const Text(
                            'Save resume',
                            style: TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: _downloadPdf,
                          style: FilledButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          icon: const Icon(Icons.download_rounded, size: 20),
                          label: const Text(
                            'Download PDF',
                            style: TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                      ),
                    ],
                  ),
                ] else ...[
                  AtsCheckerScreen(
                    embedded: true,
                    refreshTrigger: widget.refreshTrigger,
                    onSkillsUpdated: _loadResumeData,
                    onOpenBuilder: widget.onOpenBuilder,
                  ),
                ],
              ],
            ),
    );
  }

  Widget _buildTemplateSwitcher(
    ResumeTemplate activeTemplate,
    ThemeData theme,
    ColorScheme colors,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Template: ${activeTemplate.name}',
              style: theme.textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w700),
            ),
            Text(
              '${activeTemplate.layoutLabel} • ATS ${activeTemplate.atsScore}%',
              style: theme.textTheme.labelSmall?.copyWith(color: colors.onSurfaceVariant),
            ),
          ],
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: 36,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: ResumeTemplate.catalog.length,
            separatorBuilder: (_, _) => const SizedBox(width: 8),
            itemBuilder: (context, index) {
              final tpl = ResumeTemplate.catalog[index];
              final selected = tpl.id == activeTemplate.id;
              return ChoiceChip(
                avatar: Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(color: tpl.primaryColor, shape: BoxShape.circle),
                ),
                label: Text(tpl.name),
                selected: selected,
                onSelected: (_) => _selectTemplate(tpl),
              );
            },
          ),
        ),
      ],
    );
  }

class _ResumePaperSheet extends StatelessWidget {
  const _ResumePaperSheet({
    required this.template,
    required this.name,
    required this.email,
    required this.role,
    required this.phone,
    required this.location,
    required this.portfolioLink,
    required this.sections,
    required this.objective,
    required this.education,
    required this.skills,
    required this.experience,
    required this.projects,
  });

  final ResumeTemplate template;
  final String name;
  final String email;
  final String role;
  final String phone;
  final String location;
  final String portfolioLink;
  final List<ResumeSectionConfig> sections;
  final String objective;
  final List<EducationEntry> education;
  final List<SkillEntry> skills;
  final List<ExperienceEntry> experience;
  final List<ProjectEntry> projects;

  String get _contactLine => [
        role,
        email,
        if (phone.isNotEmpty) phone,
        if (location.isNotEmpty) location,
        if (portfolioLink.isNotEmpty) portfolioLink,
      ].join('  •  ');

  @override
  Widget build(BuildContext context) {
    final p = template.primaryColor;
    final a = template.accentColor;
    final hasAnyBody = objective.isNotEmpty ||
        education.isNotEmpty ||
        skills.isNotEmpty ||
        experience.isNotEmpty ||
        projects.isNotEmpty;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.black.withValues(alpha: 0.08)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: DefaultTextStyle(
        style: const TextStyle(color: Color(0xFF0F172A), fontSize: 12, height: 1.4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildHeader(p, a),
            const SizedBox(height: 14),
            if (!hasAnyBody)
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: const Text(
                  'Your resume sections are currently empty. Add Education, Skills, Experience, Projects, or an Objective in the Builder tab to see them formatted here.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Color(0xFF64748B), fontSize: 11.5),
                ),
              )
            else if (template.layout == TemplateLayout.sidebarLeft ||
                template.layout == TemplateLayout.sidebarRight)
              _buildSidebarLayout(p, a, right: template.layout == TemplateLayout.sidebarRight)
            else
              _buildSingleFlow(p, a),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(Color p, Color a) {
    if (template.layout == TemplateLayout.splitHeader) {
      return Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: p, borderRadius: BorderRadius.circular(10)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              name,
              style: const TextStyle(color: Colors.white, fontSize: 19, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 2),
            Text(
              _contactLine,
              style: TextStyle(color: Colors.white.withValues(alpha: 0.88), fontSize: 11),
            ),
          ],
        ),
      );
    }

    if (template.layout == TemplateLayout.editorial) {
      return Column(
        children: [
          Text(
            name.toUpperCase(),
            textAlign: TextAlign.center,
            style: TextStyle(
              color: p,
              fontSize: 18,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.1,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            _contactLine,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Color(0xFF475569), fontSize: 11),
          ),
          const SizedBox(height: 10),
          Divider(height: 1, thickness: 1.4, color: p),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (template.layout == TemplateLayout.accentTop) ...[
          Container(
            height: 6,
            decoration: BoxDecoration(color: p, borderRadius: BorderRadius.circular(3)),
          ),
          const SizedBox(height: 10),
        ],
        Text(
          name,
          style: TextStyle(color: p, fontSize: 20, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 2),
        Text(
          _contactLine,
          style: const TextStyle(color: Color(0xFF475569), fontSize: 11),
        ),
        const SizedBox(height: 8),
        Divider(height: 1, color: a.withValues(alpha: 0.45)),
      ],
    );
  }

  Widget _buildSidebarLayout(Color p, Color a, {required bool right}) {
    final rail = Container(
      width: 112,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: p.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (skills.isNotEmpty) ...[
            _SectionHeading('SKILLS', p),
            for (final s in skills.take(10))
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text('• ${s.name}', style: const TextStyle(fontSize: 10.5)),
              ),
            const SizedBox(height: 10),
          ],
          if (education.isNotEmpty) ...[
            _SectionHeading('EDUCATION', p),
            for (final e in education)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      e.degree,
                      style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700),
                    ),
                    Text(
                      e.institution,
                      style: const TextStyle(fontSize: 10, color: Color(0xFF475569)),
                    ),
                    Text(
                      e.formattedDuration,
                      style: const TextStyle(fontSize: 9.5, color: Color(0xFF64748B)),
                    ),
                  ],
                ),
              ),
          ],
        ],
      ),
    );

    final main = Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (objective.isNotEmpty) ...[
            _SectionHeading('SUMMARY', p),
            Text(objective, style: const TextStyle(fontSize: 11)),
            const SizedBox(height: 10),
          ],
          if (experience.isNotEmpty) ...[
            _SectionHeading('EXPERIENCE', p),
            for (final x in experience) _ExperienceBlock(entry: x, accent: a),
          ],
          if (projects.isNotEmpty) ...[
            _SectionHeading('PROJECTS', p),
            for (final pr in projects) _ProjectBlock(entry: pr, accent: a),
          ],
        ],
      ),
    );

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: right ? [main, const SizedBox(width: 12), rail] : [rail, const SizedBox(width: 12), main],
    );
  }

  Widget _buildSingleFlow(Color p, Color a) {
    final blocks = <Widget>[];
    for (final section in sections) {
      if (!section.visible) continue;
      if (section.id == 'objective' && objective.isNotEmpty) {
        blocks.addAll([
          _SectionHeading('CAREER OBJECTIVE', p),
          Text(objective, style: const TextStyle(fontSize: 11)),
          const SizedBox(height: 12),
        ]);
      } else if (section.id == 'skills' && skills.isNotEmpty) {
        blocks.addAll([
          _SectionHeading('SKILLS', p),
          Wrap(
            spacing: 6,
            runSpacing: 5,
            children: [
              for (final s in skills)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: p.withValues(alpha: 0.09),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    s.name,
                    style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: p),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
        ]);
      } else if (section.id == 'experience' && experience.isNotEmpty) {
        blocks.add(_SectionHeading('WORK EXPERIENCE', p));
        for (final x in experience) {
          blocks.add(_ExperienceBlock(entry: x, accent: a));
        }
      } else if (section.id == 'projects' && projects.isNotEmpty) {
        blocks.add(_SectionHeading('PROJECTS', p));
        for (final pr in projects) {
          blocks.add(_ProjectBlock(entry: pr, accent: a));
        }
      } else if (section.id == 'education' && education.isNotEmpty) {
        blocks.add(_SectionHeading('EDUCATION', p));
        for (final e in education) {
          blocks.add(
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${e.degree} — ${e.fieldOfStudy}',
                          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 11.5),
                        ),
                        Text(
                          e.institution,
                          style: const TextStyle(color: Color(0xFF475569), fontSize: 10.5),
                        ),
                      ],
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        e.formattedDuration,
                        style: const TextStyle(color: Color(0xFF64748B), fontSize: 10),
                      ),
                      if (e.formattedGrade.isNotEmpty)
                        Text(
                          e.formattedGrade,
                          style: TextStyle(color: p, fontWeight: FontWeight.w700, fontSize: 10.5),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          );
        }
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: blocks,
    );
  }
}

class _SectionHeading extends StatelessWidget {
  const _SectionHeading(this.title, this.color);

  final String title;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 5),
      child: Text(
        title,
        style: TextStyle(
          color: color,
          fontSize: 10.5,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.9,
        ),
      ),
    );
  }
}

class _ExperienceBlock extends StatelessWidget {
  const _ExperienceBlock({required this.entry, required this.accent});

  final ExperienceEntry entry;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '${entry.jobTitle} • ${entry.company}',
                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 11.5),
                ),
              ),
              Text(
                entry.formattedDuration,
                style: TextStyle(color: accent, fontSize: 10, fontWeight: FontWeight.w600),
              ),
            ],
          ),
          for (final line in entry.bulletLines)
            Padding(
              padding: const EdgeInsets.only(top: 2, left: 6),
              child: Text('• $line', style: const TextStyle(fontSize: 10.5, color: Color(0xFF334155))),
            ),
        ],
      ),
    );
  }
}

class _ProjectBlock extends StatelessWidget {
  const _ProjectBlock({required this.entry, required this.accent});

  final ProjectEntry entry;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  entry.title,
                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 11.5),
                ),
              ),
              if (entry.techStack.isNotEmpty)
                Text(
                  entry.techStack.take(3).join(', '),
                  style: TextStyle(color: accent, fontSize: 10, fontWeight: FontWeight.w600),
                ),
            ],
          ),
          for (final line in entry.bulletLines)
            Padding(
              padding: const EdgeInsets.only(top: 2, left: 6),
              child: Text('• $line', style: const TextStyle(fontSize: 10.5, color: Color(0xFF334155))),
            ),
        ],
      ),
    );
  }
}
