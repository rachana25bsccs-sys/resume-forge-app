import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/education_entry.dart';
import '../models/experience_entry.dart';
import '../models/project_entry.dart';
import '../models/skill_entry.dart';

class _BulletSuggestion {
  const _BulletSuggestion({
    required this.sourceTitle,
    required this.original,
    required this.improved,
    required this.reason,
  });

  final String sourceTitle;
  final String original;
  final String improved;
  final String reason;
}

class _CoachTip {
  const _CoachTip({
    required this.priority,
    required this.title,
    required this.detail,
    required this.color,
  });

  final String priority;
  final String title;
  final String detail;
  final Color color;
}

class AiSuggestionsScreen extends StatefulWidget {
  const AiSuggestionsScreen({super.key, this.embedded = false});

  final bool embedded;

  @override
  State<AiSuggestionsScreen> createState() => _AiSuggestionsScreenState();
}

class _AiSuggestionsScreenState extends State<AiSuggestionsScreen> {
  static const _prefRole = 'rf_user_role';
  static const _prefObjective = 'rf_career_objective';
  static const _prefEducation = 'rf_education_entries';
  static const _prefSkills = 'rf_skill_entries';
  static const _prefExperience = 'rf_experience_entries';
  static const _prefProjects = 'rf_project_entries';

  static const _roleSkillMap = <String, List<String>>{
    'flutter': ['Dart', 'Provider', 'Riverpod', 'REST APIs', 'Firebase', 'Unit Testing', 'Git'],
    'mobile': ['Flutter', 'Dart', 'Android', 'REST APIs', 'SQLite', 'Push Notifications', 'Git'],
    'full': ['JavaScript', 'TypeScript', 'React', 'Node.js', 'SQL', 'Docker', 'REST APIs'],
    'backend': ['Node.js', 'Python', 'SQL', 'PostgreSQL', 'REST APIs', 'Docker', 'Redis'],
    'data': ['Python', 'SQL', 'Excel', 'Power BI', 'Tableau', 'Statistics', 'ETL'],
    'design': ['Figma', 'Wireframing', 'Prototyping', 'Design Systems', 'User Research', 'Accessibility'],
    'default': ['Git', 'Problem Solving', 'REST APIs', 'SQL', 'Communication', 'Agile'],
  };

  static const _weakOpeners = <String, String>{
    'worked on': 'Engineered',
    'helped with': 'Collaborated to deliver',
    'responsible for': 'Owned and executed',
    'did': 'Executed',
    'made': 'Built',
    'assisted with': 'Supported delivery of',
    'handled': 'Managed',
  };

  final _bulletInputController = TextEditingController();

  bool _isLoading = true;
  String _role = '';
  String _objective = '';
  List<EducationEntry> _education = [];
  List<SkillEntry> _skills = [];
  List<ExperienceEntry> _experience = [];
  List<ProjectEntry> _projects = [];
  String _rewrittenPreview = '';

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  void dispose() {
    _bulletInputController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    final prefs = await SharedPreferences.getInstance();
    final role = prefs.getString(_prefRole) ?? '';
    final objective = prefs.getString(_prefObjective) ?? '';
    final education = _decodeList(prefs.getString(_prefEducation), EducationEntry.fromJson);
    final skills = _decodeList(prefs.getString(_prefSkills), SkillEntry.fromJson);
    final experience = _decodeList(prefs.getString(_prefExperience), ExperienceEntry.fromJson);
    final projects = _decodeList(prefs.getString(_prefProjects), ProjectEntry.fromJson);

    if (!mounted) return;
    setState(() {
      _role = role;
      _objective = objective;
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

  String _rewriteBulletText(String raw) {
    var text = raw.trim().replaceFirst(RegExp(r'^[•\-\*]\s*'), '');
    if (text.isEmpty) return '';

    final lower = text.toLowerCase();
    var replacedOpener = false;
    for (final entry in _weakOpeners.entries) {
      if (lower.startsWith(entry.key)) {
        final rest = text.substring(entry.key.length).trimLeft();
        text = '${entry.value} $rest';
        replacedOpener = true;
        break;
      }
    }

    if (!replacedOpener && text.isNotEmpty) {
      final startsWithStrong = RegExp(
        r'^(built|led|improved|designed|automated|launched|optimized|reduced|increased|engineered|architected|delivered|owned|managed)\b',
        caseSensitive: false,
      ).hasMatch(text);
      if (!startsWithStrong) {
        final loweredFirst = text[0].toLowerCase() + text.substring(1);
        text = 'Delivered $loweredFirst';
      } else {
        text = text[0].toUpperCase() + text.substring(1);
      }
    }

    final hasMetric = RegExp(r'\d+%?').hasMatch(text);
    if (!hasMetric) {
      text = text.replaceFirst(RegExp(r'\.+$'), '');
      text = '$text, improving reliability and user efficiency by 25%.';
    } else if (!text.endsWith('.')) {
      text = '$text.';
    }

    return text;
  }

  List<_BulletSuggestion> _analyzeSavedBullets() {
    final suggestions = <_BulletSuggestion>[];

    for (final exp in _experience) {
      for (final line in exp.bulletLines) {
        final improved = _rewriteBulletText(line);
        if (improved.isNotEmpty && improved != line) {
          final hasMetric = RegExp(r'\d+%?').hasMatch(line);
          suggestions.add(
            _BulletSuggestion(
              sourceTitle: '${exp.jobTitle} • ${exp.company}',
              original: line,
              improved: improved,
              reason: hasMetric
                  ? 'Stronger action-verb phrasing'
                  : 'Added stronger action verb + measurable impact',
            ),
          );
        }
        if (suggestions.length >= 4) return suggestions;
      }
    }

    for (final proj in _projects) {
      for (final line in proj.bulletLines) {
        final improved = _rewriteBulletText(line);
        if (improved.isNotEmpty && improved != line) {
          suggestions.add(
            _BulletSuggestion(
              sourceTitle: proj.title,
              original: line,
              improved: improved,
              reason: 'Quantified project outcome',
            ),
          );
        }
        if (suggestions.length >= 4) return suggestions;
      }
    }

    return suggestions;
  }

  List<String> _recommendedSkills() {
    final roleLower = _role.toLowerCase();
    var key = 'default';
    for (final candidate in _roleSkillMap.keys) {
      if (candidate != 'default' && roleLower.contains(candidate)) {
        key = candidate;
        break;
      }
    }
    final existingLower = _skills.map((s) => s.name.trim().toLowerCase()).toSet();
    return (_roleSkillMap[key] ?? _roleSkillMap['default']!)
        .where((s) => !existingLower.contains(s.toLowerCase()))
        .toList();
  }

  List<_CoachTip> _buildCoachTips() {
    final tips = <_CoachTip>[];
    if (_objective.trim().isEmpty) {
      tips.add(
        const _CoachTip(
          priority: 'High Impact',
          title: 'Add a tailored Career Objective',
          detail: 'Use the Objective tab to generate a 25–45 word summary matched to your target role.',
          color: Color(0xFFDC2626),
        ),
      );
    }
    if (_skills.length < 5) {
      tips.add(
        _CoachTip(
          priority: 'Quick Win',
          title: 'Add ${5 - _skills.length} more ATS skills',
          detail: 'Recruiters filter by 5+ core skills. Tap a suggested skill below to add it in one tap.',
          color: const Color(0xFFD97706),
        ),
      );
    }
    if (_experience.isEmpty && _projects.isEmpty) {
      tips.add(
        const _CoachTip(
          priority: 'High Impact',
          title: 'Showcase Experience or Projects',
          detail: 'Add at least 1 internship, job, or project with measurable outcomes (numbers or %).',
          color: Color(0xFFDC2626),
        ),
      );
    }
    if (_education.isEmpty) {
      tips.add(
        const _CoachTip(
          priority: 'Quick Win',
          title: 'Complete your Education section',
          detail: 'Include your degree, institution, and graduation year for entry-level & ATS filters.',
          color: Color(0xFFD97706),
        ),
      );
    }
    if (tips.isEmpty) {
      tips.add(
        const _CoachTip(
          priority: 'Looking Great',
          title: 'Core sections are complete!',
          detail: 'Fine-tune bullets with the AI Bullet Rewriter below and test against a Job Description in Preview → ATS.',
          color: Color(0xFF0F766E),
        ),
      );
    }
    return tips;
  }

  Future<void> _addSkill(String skillName) async {
    final prefs = await SharedPreferences.getInstance();
    final updated = List<SkillEntry>.from(_skills)
      ..insert(
        0,
        SkillEntry(
          id: DateTime.now().microsecondsSinceEpoch.toString(),
          name: skillName,
          category: 'Technical',
          proficiency: 3,
        ),
      );
    await prefs.setString(_prefSkills, jsonEncode(updated.map((s) => s.toJson()).toList()));
    if (!mounted) return;
    setState(() => _skills = updated);
    _showSnack('Added $skillName to Skills.');
  }

  Future<void> _copyText(String text) async {
    await Clipboard.setData(ClipboardData(text: text));
    if (!mounted) return;
    _showSnack('Copied improved bullet to clipboard.');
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
    final tips = _buildCoachTips();
    final recommendedSkills = _recommendedSkills();
    final bulletSuggestions = _analyzeSavedBullets();

    final bodyContent = _isLoading
        ? const Center(child: CircularProgressIndicator())
        : ListView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
            children: [
              _AiBanner(tipCount: tips.length, role: _role),
              const SizedBox(height: 16),
              Text(
                'Smart recommendations',
                style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 10),
              for (final tip in tips) ...[
                Card(
                  margin: EdgeInsets.zero,
                  child: Padding(
                    padding: const EdgeInsets.all(15),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: tip.color.withValues(alpha: 0.13),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            tip.priority,
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w800,
                              color: tip.color,
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          tip.title,
                          style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          tip.detail,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colors.onSurfaceVariant,
                            height: 1.4,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 10),
              ],
              const SizedBox(height: 12),
              Card(
                margin: EdgeInsets.zero,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.auto_fix_high_rounded, color: colors.primary, size: 20),
                          const SizedBox(width: 8),
                          Text(
                            'AI Bullet Rewriter',
                            style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Paste a rough draft bullet to upgrade it with strong action verbs and impact framing.',
                        style: theme.textTheme.bodySmall?.copyWith(color: colors.onSurfaceVariant),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: _bulletInputController,
                        minLines: 2,
                        maxLines: 4,
                        decoration: InputDecoration(
                          hintText: 'e.g. Worked on building the login screen for the app',
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                        ),
                      ),
                      const SizedBox(height: 10),
                      FilledButton.icon(
                        onPressed: () {
                          final rewritten = _rewriteBulletText(_bulletInputController.text);
                          if (rewritten.isEmpty) {
                            _showSnack('Enter a resume bullet first.');
                            return;
                          }
                          setState(() => _rewrittenPreview = rewritten);
                        },
                        icon: const Icon(Icons.auto_awesome_rounded, size: 18),
                        label: const Text('Enhance bullet'),
                      ),
                      if (_rewrittenPreview.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: const Color(0xFF0F766E).withValues(alpha: 0.08),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: const Color(0xFF0F766E).withValues(alpha: 0.3),
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Suggested upgrade',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                  color: Color(0xFF0F766E),
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '• $_rewrittenPreview',
                                style: theme.textTheme.bodySmall?.copyWith(height: 1.4),
                              ),
                              const SizedBox(height: 6),
                              Align(
                                alignment: Alignment.centerRight,
                                child: TextButton.icon(
                                  onPressed: () => _copyText(_rewrittenPreview),
                                  icon: const Icon(Icons.copy_rounded, size: 15),
                                  label: const Text('Copy'),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              if (bulletSuggestions.isNotEmpty) ...[
                const SizedBox(height: 18),
                Text(
                  'Suggested upgrades for your bullets',
                  style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                for (final item in bulletSuggestions) ...[
                  Card(
                    margin: EdgeInsets.zero,
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${item.sourceTitle} • ${item.reason}',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: colors.primary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Before: ${item.original}',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: colors.onSurfaceVariant,
                              decoration: TextDecoration.lineThrough,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'After: ${item.improved}',
                            style: theme.textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w600),
                          ),
                          Align(
                            alignment: Alignment.centerRight,
                            child: TextButton.icon(
                              onPressed: () => _copyText(item.improved),
                              icon: const Icon(Icons.copy_rounded, size: 15),
                              label: const Text('Copy upgrade'),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                ],
              ],
              if (recommendedSkills.isNotEmpty) ...[
                const SizedBox(height: 16),
                Card(
                  margin: EdgeInsets.zero,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _role.isNotEmpty
                              ? 'Recommended skills for $_role'
                              : 'Recommended high-demand skills',
                          style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          children: [
                            for (final skill in recommendedSkills)
                              ActionChip(
                                avatar: Icon(Icons.add_rounded, size: 16, color: colors.primary),
                                label: Text(skill),
                                onPressed: () => _addSkill(skill),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          );

    if (widget.embedded) {
      return bodyContent;
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'AI Suggestions',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        actions: [
          IconButton(
            onPressed: _loadData,
            tooltip: 'Refresh suggestions',
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: bodyContent,
    );
  }
}

class _AiBanner extends StatelessWidget {
  const _AiBanner({required this.tipCount, required this.role});

  final int tipCount;
  final String role;

  @override
  Widget build(BuildContext context) {
    final subtitle = role.isNotEmpty
        ? '$tipCount tailored insights for $role'
        : '$tipCount offline AI coaching insights ready';

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF172554), Color(0xFF4338CA), Color(0xFF0F766E)],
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
            child: const Icon(Icons.psychology_rounded, color: Color(0xFFFCD34D), size: 25),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'AI Resume Coach',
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
