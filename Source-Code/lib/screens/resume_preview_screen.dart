import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/education_entry.dart';
import '../models/experience_entry.dart';
import '../models/project_entry.dart';
import '../models/resume_template.dart';
import '../models/skill_entry.dart';
import 'ats_checker_screen.dart';

class _AtsCheckItem {
  const _AtsCheckItem({
    required this.title,
    required this.detail,
    required this.passed,
    required this.points,
    required this.maxPoints,
  });

  final String title;
  final String detail;
  final bool passed;
  final int points;
  final int maxPoints;
}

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
  static const _prefObjective = 'rf_career_objective';
  static const _prefEducation = 'rf_education_entries';
  static const _prefSkills = 'rf_skill_entries';
  static const _prefExperience = 'rf_experience_entries';
  static const _prefProjects = 'rf_project_entries';
  static const _prefTemplate = 'rf_selected_template_id';

  static const _sampleJds = <String, String>{
    'Flutter Dev':
        'Seeking a Flutter Developer proficient in Dart, State Management, REST APIs, Firebase, Git, UI/UX, Unit Testing, and Agile delivery to build scalable cross-platform mobile apps.',
    'Full-Stack':
        'Looking for a Full-Stack Engineer skilled in JavaScript, TypeScript, React, Node.js, SQL, PostgreSQL, Docker, REST APIs, Git, and CI/CD pipelines.',
    'Data Analyst':
        'Hiring a Data Analyst experienced in Python, SQL, Excel, Power BI, Tableau, Data Visualization, Statistics, ETL, and Communication.',
  };

  static const _stopWords = <String>{
    'a', 'an', 'the', 'and', 'or', 'for', 'to', 'in', 'of', 'with', 'on', 'at',
    'by', 'from', 'as', 'is', 'are', 'be', 'will', 'we', 'you', 'our', 'your',
    'seeking', 'looking', 'hiring', 'role', 'position', 'candidate', 'experience',
    'proficient', 'skilled', 'experienced', 'strong', 'ability', 'build', 'work',
    'working', 'team', 'using', 'into', 'this', 'that', 'have', 'has', 'scalable',
    'apps', 'delivery', 'who', 'can', 'good', 'great', 'must', 'should', 'years',
  };

  final _jdController = TextEditingController();

  bool _isLoading = true;
  int _subTab = 0;
  String _name = '';
  String _email = '';
  String _role = '';
  String _objective = '';
  String _templateId = ResumeTemplate.catalog.first.id;
  List<EducationEntry> _education = [];
  List<SkillEntry> _skills = [];
  List<ExperienceEntry> _experience = [];
  List<ProjectEntry> _projects = [];

  List<String> _matchedKeywords = [];
  List<String> _missingKeywords = [];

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

  @override
  void dispose() {
    _jdController.dispose();
    super.dispose();
  }

  Future<void> _loadResumeData() async {
    final prefs = await SharedPreferences.getInstance();
    final name = prefs.getString(_prefUserName) ?? '';
    final email = prefs.getString(_prefUserEmail) ?? '';
    final role = prefs.getString(_prefUserRole) ?? '';
    final objective = prefs.getString(_prefObjective) ?? '';
    final templateId = prefs.getString(_prefTemplate) ?? ResumeTemplate.catalog.first.id;

    final education = _decodeList(prefs.getString(_prefEducation), EducationEntry.fromJson);
    final skills = _decodeList(prefs.getString(_prefSkills), SkillEntry.fromJson);
    final experience = _decodeList(prefs.getString(_prefExperience), ExperienceEntry.fromJson);
    final projects = _decodeList(prefs.getString(_prefProjects), ProjectEntry.fromJson);

    if (!mounted) return;
    setState(() {
      _name = name;
      _email = email;
      _role = role;
      _objective = objective;
      _templateId = templateId;
      _education = education;
      _skills = skills;
      _experience = experience;
      _projects = projects;
      _isLoading = false;
    });

    if (_jdController.text.trim().isNotEmpty) {
      _runKeywordMatch(_jdController.text);
    }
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

  String _resumeCorpus() {
    final buf = StringBuffer()
      ..writeln(_name)
      ..writeln(_role)
      ..writeln(_objective);
    for (final s in _skills) {
      buf.writeln('${s.name} ${s.category}');
    }
    for (final e in _education) {
      buf.writeln('${e.degree} ${e.fieldOfStudy} ${e.institution} ${e.highlights}');
    }
    for (final x in _experience) {
      buf.writeln('${x.jobTitle} ${x.company} ${x.achievements}');
    }
    for (final p in _projects) {
      buf.writeln('${p.title} ${p.role} ${p.techStack.join(' ')} ${p.highlights}');
    }
    return buf.toString().toLowerCase();
  }

  void _runKeywordMatch(String jdText) {
    final cleaned = jdText
        .replaceAll(RegExp(r'[^a-zA-Z0-9+#./\-\s]'), ' ')
        .split(RegExp(r'\s+'))
        .map((w) => w.trim().replaceAll(RegExp(r'^[.\-/]+|[.\-/]+$'), ''))
        .where((w) => w.length >= 2 && !_stopWords.contains(w.toLowerCase()))
        .toList();

    final seen = <String>{};
    final keywords = <String>[];
    for (final word in cleaned) {
      final lower = word.toLowerCase();
      if (seen.add(lower)) {
        keywords.add(word);
      }
      if (keywords.length >= 18) break;
    }

    final corpus = _resumeCorpus();
    final matched = <String>[];
    final missing = <String>[];
    for (final kw in keywords) {
      if (corpus.contains(kw.toLowerCase())) {
        matched.add(kw);
      } else {
        missing.add(kw);
      }
    }

    setState(() {
      _matchedKeywords = matched;
      _missingKeywords = missing;
    });
  }

  Future<void> _addMissingToSkills(List<String> toAdd) async {
    if (toAdd.isEmpty) return;
    final prefs = await SharedPreferences.getInstance();
    final existingLower = _skills.map((s) => s.name.trim().toLowerCase()).toSet();
    final updated = List<SkillEntry>.from(_skills);
    var addedCount = 0;

    for (final kw in toAdd) {
      if (existingLower.add(kw.toLowerCase())) {
        updated.insert(
          0,
          SkillEntry(
            id: '${DateTime.now().microsecondsSinceEpoch}_$addedCount',
            name: kw,
            category: 'Technical',
            proficiency: 3,
          ),
        );
        addedCount++;
      }
    }

    await prefs.setString(_prefSkills, jsonEncode(updated.map((s) => s.toJson()).toList()));
    if (!mounted) return;
    setState(() => _skills = updated);
    _runKeywordMatch(_jdController.text);
    _showSnack('Added $addedCount keyword${addedCount == 1 ? '' : 's'} to Skills.');
  }

  List<_AtsCheckItem> _computeAtsChecks() {
    final hasIdentity = _name.trim().isNotEmpty && _name != 'Guest';
    final objWords = _objective.trim().isEmpty
        ? 0
        : _objective.trim().split(RegExp(r'\s+')).length;
    final goodObjective = objWords >= 15 && objWords <= 75;
    final hasEducation = _education.isNotEmpty;
    final hasEnoughSkills = _skills.length >= 5;
    final hasExperience = _experience.isNotEmpty;
    final hasActionMetrics = _experience.any(
          (e) => RegExp(r'\d+|built|led|improved|designed|automated', caseSensitive: false)
              .hasMatch(e.achievements),
        ) ||
        _projects.any(
          (p) => RegExp(r'\d+|built|led|improved|designed|automated', caseSensitive: false)
              .hasMatch(p.highlights),
        );
    final hasProjects = _projects.isNotEmpty;

    return [
      _AtsCheckItem(
        title: 'Profile & contact header',
        detail: hasIdentity ? 'Name & contact present' : 'Sign in with your name & email',
        passed: hasIdentity,
        points: hasIdentity ? 10 : 0,
        maxPoints: 10,
      ),
      _AtsCheckItem(
        title: 'Tailored career objective',
        detail: goodObjective
            ? '$objWords words (ideal 15–75)'
            : objWords == 0
                ? 'Generate an objective in Builder'
                : '$objWords words (aim for 15–75)',
        passed: goodObjective,
        points: goodObjective ? 15 : (objWords > 0 ? 8 : 0),
        maxPoints: 15,
      ),
      _AtsCheckItem(
        title: 'Education history',
        detail: hasEducation
            ? '${_education.length} qualification${_education.length == 1 ? '' : 's'} listed'
            : 'Add at least 1 degree or qualification',
        passed: hasEducation,
        points: hasEducation ? 15 : 0,
        maxPoints: 15,
      ),
      _AtsCheckItem(
        title: 'Relevant skills (5+ recommended)',
        detail: hasEnoughSkills
            ? '${_skills.length} skills indexed for ATS'
            : '${_skills.length}/5 skills added',
        passed: hasEnoughSkills,
        points: (_skills.length * 4).clamp(0, 20),
        maxPoints: 20,
      ),
      _AtsCheckItem(
        title: 'Experience & measurable impact',
        detail: hasExperience && hasActionMetrics
            ? 'Action verbs & metrics detected'
            : hasExperience
                ? 'Add numbers or action verbs to bullets'
                : 'Add internships, jobs, or freelance work',
        passed: hasExperience && hasActionMetrics,
        points: (hasExperience ? 15 : 0) + (hasActionMetrics ? 10 : 0),
        maxPoints: 25,
      ),
      _AtsCheckItem(
        title: 'Featured projects',
        detail: hasProjects
            ? '${_projects.length} project${_projects.length == 1 ? '' : 's'} with tech stack'
            : 'Add at least 1 project to stand out',
        passed: hasProjects,
        points: hasProjects ? 15 : 0,
        maxPoints: 15,
      ),
    ];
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
    final atsChecks = _computeAtsChecks();
    final atsScore = atsChecks.fold<int>(0, (sum, item) => sum + item.points);

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Resume Preview',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        actions: [
          IconButton(
            onPressed: _loadResumeData,
            tooltip: 'Refresh preview',
            icon: const Icon(Icons.refresh_rounded),
          ),
          IconButton(
            onPressed: _copyPlainTextResume,
            tooltip: 'Copy plain-text resume',
            icon: const Icon(Icons.copy_all_rounded),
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
                    objective: _objective,
                    education: _education,
                    skills: _skills,
                    experience: _experience,
                    projects: _projects,
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      if (widget.onOpenBuilder != null) ...[
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: widget.onOpenBuilder,
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 13),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            icon: const Icon(Icons.edit_outlined, size: 18),
                            label: const Text('Edit sections'),
                          ),
                        ),
                        const SizedBox(width: 10),
                      ],
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: _copyPlainTextResume,
                          style: FilledButton.styleFrom(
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

  Widget _buildAtsTab(
    int atsScore,
    List<_AtsCheckItem> checks,
    ResumeTemplate activeTemplate,
    ThemeData theme,
    ColorScheme colors,
  ) {
    final scoreColor = atsScore >= 80
        ? const Color(0xFF0F766E)
        : atsScore >= 55
            ? const Color(0xFFD97706)
            : const Color(0xFFDC2626);
    final scoreLabel = atsScore >= 80
        ? 'ATS Ready'
        : atsScore >= 55
            ? 'Good Progress'
            : 'Needs Content';

    final totalKw = _matchedKeywords.length + _missingKeywords.length;
    final kwPercent = totalKw == 0 ? 0 : ((_matchedKeywords.length / totalKw) * 100).round();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF172554), Color(0xFF1E40AF), Color(0xFF0F766E)],
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 66,
                height: 66,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.16),
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white.withValues(alpha: 0.45), width: 2.5),
                ),
                alignment: Alignment.center,
                child: Text(
                  '$atsScore%',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 19,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'ATS Readiness: $scoreLabel',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'Template "${activeTemplate.name}" (${activeTemplate.atsScore}% parser score)',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.85),
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Card(
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.checklist_rounded, color: scoreColor, size: 20),
                    const SizedBox(width: 8),
                    Text(
                      'ATS Audit Checklist',
                      style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                for (final item in checks) ...[
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        item.passed ? Icons.check_circle_rounded : Icons.error_outline_rounded,
                        size: 18,
                        color: item.passed ? const Color(0xFF0F766E) : const Color(0xFFD97706),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item.title,
                              style: theme.textTheme.bodySmall?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              item.detail,
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: colors.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Text(
                        '${item.points}/${item.maxPoints}',
                        style: theme.textTheme.labelSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: item.passed ? const Color(0xFF0F766E) : colors.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        Card(
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Icon(Icons.manage_search_rounded, color: colors.primary, size: 21),
                    const SizedBox(width: 8),
                    Text(
                      'Job Description Keyword Match',
                      style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    for (final entry in _sampleJds.entries)
                      ActionChip(
                        label: Text('Sample: ${entry.key}'),
                        onPressed: () {
                          _jdController.text = entry.value;
                          _runKeywordMatch(entry.value);
                        },
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _jdController,
                  minLines: 3,
                  maxLines: 5,
                  decoration: InputDecoration(
                    hintText: 'Paste a job description here to compare keywords...',
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                ),
                const SizedBox(height: 10),
                FilledButton.icon(
                  onPressed: () => _runKeywordMatch(_jdController.text),
                  icon: const Icon(Icons.analytics_outlined, size: 18),
                  label: const Text('Match keywords'),
                ),
                if (totalKw > 0) ...[
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Keyword match: $kwPercent%',
                        style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800),
                      ),
                      Text(
                        '${_matchedKeywords.length}/$totalKw matched',
                        style: theme.textTheme.labelSmall?.copyWith(color: colors.onSurfaceVariant),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(999),
                    child: LinearProgressIndicator(
                      value: totalKw == 0 ? 0 : _matchedKeywords.length / totalKw,
                      minHeight: 7,
                      backgroundColor: colors.surfaceContainerHighest,
                      valueColor: AlwaysStoppedAnimation<Color>(
                        kwPercent >= 65 ? const Color(0xFF0F766E) : const Color(0xFFD97706),
                      ),
                    ),
                  ),
                  if (_matchedKeywords.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Text(
                      'Matched (${_matchedKeywords.length})',
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: const Color(0xFF0F766E),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        for (final kw in _matchedKeywords)
                          Chip(
                            visualDensity: VisualDensity.compact,
                            backgroundColor: const Color(0xFF0F766E).withValues(alpha: 0.12),
                            side: BorderSide.none,
                            label: Text(
                              '✓ $kw',
                              style: const TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF0F766E),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                  if (_missingKeywords.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Missing (${_missingKeywords.length})',
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: const Color(0xFFD97706),
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        TextButton.icon(
                          onPressed: () => _addMissingToSkills(_missingKeywords.take(5).toList()),
                          icon: const Icon(Icons.add_rounded, size: 16),
                          label: const Text('Add top 5 to Skills'),
                        ),
                      ],
                    ),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        for (final kw in _missingKeywords)
                          ActionChip(
                            visualDensity: VisualDensity.compact,
                            backgroundColor: const Color(0xFFD97706).withValues(alpha: 0.12),
                            side: BorderSide.none,
                            label: Text(
                              '+ $kw',
                              style: const TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFFD97706),
                              ),
                            ),
                            onPressed: () => _addMissingToSkills([kw]),
                          ),
                      ],
                    ),
                  ],
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _ResumePaperSheet extends StatelessWidget {
  const _ResumePaperSheet({
    required this.template,
    required this.name,
    required this.email,
    required this.role,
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
  final String objective;
  final List<EducationEntry> education;
  final List<SkillEntry> skills;
  final List<ExperienceEntry> experience;
  final List<ProjectEntry> projects;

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
              '$role  •  $email',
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
            '$role • $email',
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
          '$role  •  $email',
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (objective.isNotEmpty) ...[
          _SectionHeading('CAREER OBJECTIVE', p),
          Text(objective, style: const TextStyle(fontSize: 11)),
          const SizedBox(height: 12),
        ],
        if (skills.isNotEmpty) ...[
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
        ],
        if (experience.isNotEmpty) ...[
          _SectionHeading('WORK EXPERIENCE', p),
          for (final x in experience) _ExperienceBlock(entry: x, accent: a),
        ],
        if (projects.isNotEmpty) ...[
          _SectionHeading('PROJECTS', p),
          for (final pr in projects) _ProjectBlock(entry: pr, accent: a),
        ],
        if (education.isNotEmpty) ...[
          _SectionHeading('EDUCATION', p),
          for (final e in education)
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
        ],
      ],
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
