import 'package:material_ui/material_ui.dart';

import 'ai_suggestions_screen.dart';
import 'education_screen.dart';
import 'experience_screen.dart';
import 'objective_screen.dart';
import 'projects_screen.dart';
import 'skills_screen.dart';

class BuilderScreen extends StatelessWidget {
  const BuilderScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return DefaultTabController(
      length: 6,
      child: Scaffold(
        appBar: AppBar(
          title: const Text(
            'Resume Builder',
            style: TextStyle(fontWeight: FontWeight.w800),
          ),
          bottom: TabBar(
            isScrollable: true,
            tabAlignment: TabAlignment.start,
            indicatorColor: colors.primary,
            labelColor: colors.primary,
            unselectedLabelColor: colors.onSurfaceVariant,
            tabs: const [
              Tab(
                icon: Icon(Icons.school_outlined, size: 20),
                text: 'Education',
              ),
              Tab(
                icon: Icon(Icons.bolt_outlined, size: 20),
                text: 'Skills',
              ),
              Tab(
                icon: Icon(Icons.work_outline, size: 20),
                text: 'Experience',
              ),
              Tab(
                icon: Icon(Icons.rocket_launch_outlined, size: 20),
                text: 'Projects',
              ),
              Tab(
                icon: Icon(Icons.auto_awesome_outlined, size: 20),
                text: 'Objective',
              ),
              Tab(
                icon: Icon(Icons.psychology_outlined, size: 20),
                text: 'AI Coach',
              ),
            ],
          ),
        ),
        body: const TabBarView(
          children: [
            EducationScreen(embedded: true),
            SkillsScreen(embedded: true),
            ExperienceScreen(embedded: true),
            ProjectsScreen(embedded: true),
            ObjectiveScreen(embedded: true),
            AiSuggestionsScreen(embedded: true),
          ],
        ),
      ),
    );
  }
}
