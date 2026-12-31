import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/education_entry.dart';
import '../models/experience_entry.dart';
import '../models/project_entry.dart';
import '../models/resume_template.dart';
import '../models/skill_entry.dart';

class AtsCheckItem {
  const AtsCheckItem({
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

class AtsCheckerScreen extends StatefulWidget {
  const AtsCheckerScreen({
    super.key,
    this.embedded = false,
    this.refreshTrigger = 0,
    this.onSkillsUpdated,
    this.onOpenBuilder,
  });

  final bool embedded;
  final int refreshTrigger;
  final VoidCallback? onSkillsUpdated;
  final VoidCallback? onOpenBuilder;

  @override
  State<AtsCheckerScreen> createState() => _AtsCheckerScreenState();
}

class _AtsCheckerScreenState extends State<AtsCheckerScreen> {
  static const _prefUserName = 'rf_user_name';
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
    'UI/UX Designer':
        'Looking for a UI/UX Designer skilled in Figma, Wireframing, Prototyping, User Research, Design Systems, Accessibility, and Usability Testing.',
  };

  static const _stopWords = <String>{
    'a', 'an', 'the', 'and', 'or', 'for', 'to', 'in', 'of', 'with', 'on', 'at',
    'by', 'from', 'as', 'is', 'are', 'be', 'will', 'we', 'you', 'our', 'your',
    'seeking', 'looking', 'hiring', 'role', 'position', 'candidate', 'experience',
    'proficient', 'skilled', 'experienced', 'strong', 'ability', 'build', 'work',
    'working', 'team', 'using', 'into', 'this', 'that', 'have', 'has', 'scalable',
    'apps', 'delivery', 'who', 'can', 'good', 'great', 'must', 'should', 'years',
  };

  static const _actionVerbsPattern =
      r'\b(built|led|improved|designed|automated|launched|optimized|reduced|increased|created|developed|architected|managed|delivered)\b';

  final _jdController = TextEditingController();
  final _customKeywordsController = TextEditingController();

  bool _isLoading = true;
  String _name = '';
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
    _loadData();
  }

  @override
  void didUpdateWidget(covariant AtsCheckerScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.refreshTrigger != oldWidget.refreshTrigger) {
      _loadData();
    }
  }

  @override
  void dispose() {
    _jdController.dispose();
    _customKeywordsController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    final prefs = await SharedPreferences.getInstance();
    final name = prefs.getString(_prefUserName) ?? '';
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
      _role = role;
      _objective = objective;
      _templateId = templateId;
      _education = education;
      _skills = skills;
      _experience = experience;
      _projects = projects;
      _isLoading = false;
    });

    if (_jdController.text.trim().isNotEmpty ||
        _customKeywordsController.text.trim().isNotEmpty) {
      _runKeywordMatch();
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

  void _runKeywordMatch() {
    final keywords = <String>[];
    final seen = <String>{};

    void addCandidate(String rawWord) {
      final cleaned = rawWord.trim().replaceAll(RegExp(r'^[.\-/]+|[.\-/]+$'), '');
      if (cleaned.length < 2) return;
      final lower = cleaned.toLowerCase();
      if (_stopWords.contains(lower)) return;
      if (seen.add(lower)) {
        keywords.add(cleaned);
      }
    }

    for (final part in _customKeywordsController.text.split(',')) {
      addCandidate(part);
    }

    final jdTokens = _jdController.text
        .replaceAll(RegExp(r'[^a-zA-Z0-9+#./\-\s]'), ' ')
        .split(RegExp(r'\s+'));
    for (final token in jdTokens) {
      addCandidate(token);
      if (keywords.length >= 22) break;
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
    _runKeywordMatch();
    widget.onSkillsUpdated?.call();
    _showSnack('Added $addedCount keyword${addedCount == 1 ? '' : 's'} to Skills.');
  }

  Future<void> _copyMissingKeywords() async {
    if (_missingKeywords.isEmpty) return;
    await Clipboard.setData(ClipboardData(text: _missingKeywords.join(', ')));
    if (!mounted) return;
    _showSnack('Copied ${_missingKeywords.length} missing keywords.');
  }

  List<AtsCheckItem> _computeAtsChecks() {
    final hasIdentity = _name.trim().isNotEmpty && _name != 'Guest';
    final objWords = _objective.trim().isEmpty
        ? 0
        : _objective.trim().split(RegExp(r'\s+')).length;
    final goodObjective = objWords >= 15 && objWords <= 75;
    final hasEducation = _education.isNotEmpty;
    final hasEnoughSkills = _skills.length >= 5;
    final hasExperience = _experience.isNotEmpty;

    final combinedBullets = [
      ..._experience.map((e) => e.achievements),
      ..._projects.map((p) => p.highlights),
    ].join('\n');

    final hasActionVerbs = RegExp(_actionVerbsPattern, caseSensitive: false).hasMatch(combinedBullets);
    final hasNumbers = RegExp(r'\d+%?').hasMatch(combinedBullets);
    final hasImpact = hasActionVerbs && hasNumbers;
    final hasProjects = _projects.isNotEmpty;

    return [
      AtsCheckItem(
        title: 'Profile & contact header',
        detail: hasIdentity ? 'Name & contact present' : 'Sign in with your name & email',
        passed: hasIdentity,
        points: hasIdentity ? 10 : 0,
        maxPoints: 10,
      ),
      AtsCheckItem(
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
      AtsCheckItem(
        title: 'Education history',
        detail: hasEducation
            ? '${_education.length} qualification${_education.length == 1 ? '' : 's'} listed'
            : 'Add at least 1 degree or qualification',
        passed: hasEducation,
        points: hasEducation ? 15 : 0,
        maxPoints: 15,
      ),
      AtsCheckItem(
        title: 'Relevant skills (5+ recommended)',
        detail: hasEnoughSkills
            ? '${_skills.length} skills indexed for ATS'
            : '${_skills.length}/5 skills added',
        passed: hasEnoughSkills,
        points: (_skills.length * 4).clamp(0, 20),
        maxPoints: 20,
      ),
      AtsCheckItem(
        title: 'Experience & quantified impact',
        detail: hasExperience && hasImpact
            ? 'Action verbs & metrics detected'
            : hasExperience
                ? 'Include strong action verbs and numbers (e.g. 35%)'
                : 'Add internships, jobs, or freelance work',
        passed: hasExperience && hasImpact,
        points: (hasExperience ? 12 : 0) + (hasActionVerbs ? 7 : 0) + (hasNumbers ? 6 : 0),
        maxPoints: 25,
      ),
      AtsCheckItem(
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
    final checks = _computeAtsChecks();
    final atsScore = checks.fold<int>(0, (sum, item) => sum + item.points);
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

    final content = _isLoading
        ? const Center(child: CircularProgressIndicator())
        : ListView(
            padding: widget.embedded
                ? EdgeInsets.zero
                : const EdgeInsets.fromLTRB(20, 10, 20, 28),
            shrinkWrap: widget.embedded,
            physics: widget.embedded ? const NeverScrollableScrollPhysics() : null,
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
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.45),
                          width: 2.5,
                        ),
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
                          Expanded(
                            child: Text(
                              'ATS Audit Checklist',
                              style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                            ),
                          ),
                          if (widget.onOpenBuilder != null)
                            TextButton(
                              onPressed: widget.onOpenBuilder,
                              child: const Text('Fix in Builder'),
                            ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      for (final item in checks) ...[
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                              item.passed
                                  ? Icons.check_circle_rounded
                                  : Icons.error_outline_rounded,
                              size: 18,
                              color: item.passed
                                  ? const Color(0xFF0F766E)
                                  : const Color(0xFFD97706),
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
                                color: item.passed
                                    ? const Color(0xFF0F766E)
                                    : colors.onSurfaceVariant,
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
                                _runKeywordMatch();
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
                          labelText: 'Job description',
                          hintText: 'Paste a job description here to compare keywords...',
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: _customKeywordsController,
                        decoration: InputDecoration(
                          labelText: 'Extra target keywords (optional)',
                          hintText: 'e.g. GraphQL, Kubernetes, CI/CD',
                          prefixIcon: const Icon(Icons.tag_rounded, size: 19),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                        ),
                      ),
                      const SizedBox(height: 12),
                      FilledButton.icon(
                        onPressed: _runKeywordMatch,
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
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: colors.onSurfaceVariant,
                              ),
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
                              kwPercent >= 65
                                  ? const Color(0xFF0F766E)
                                  : const Color(0xFFD97706),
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
                                  backgroundColor:
                                      const Color(0xFF0F766E).withValues(alpha: 0.12),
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
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  TextButton(
                                    onPressed: _copyMissingKeywords,
                                    child: const Text('Copy'),
                                  ),
                                  TextButton.icon(
                                    onPressed: () =>
                                        _addMissingToSkills(_missingKeywords.take(5).toList()),
                                    icon: const Icon(Icons.add_rounded, size: 16),
                                    label: const Text('Add top 5'),
                                  ),
                                ],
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
                                  backgroundColor:
                                      const Color(0xFFD97706).withValues(alpha: 0.12),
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

    if (widget.embedded) {
      return content;
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'ATS & Keyword Check',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        actions: [
          IconButton(
            onPressed: _loadData,
            tooltip: 'Refresh analysis',
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: content,
    );
  }
}
