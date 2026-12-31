import 'package:material_ui/material_ui.dart';

import 'education_screen.dart';
import 'skills_screen.dart';

class BuilderScreen extends StatelessWidget {
  const BuilderScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text(
            'Resume Builder',
            style: TextStyle(fontWeight: FontWeight.w800),
          ),
          bottom: TabBar(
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
            ],
          ),
        ),
        body: const TabBarView(
          children: [
            EducationScreen(embedded: true),
            SkillsScreen(embedded: true),
          ],
        ),
      ),
    );
  }
}
