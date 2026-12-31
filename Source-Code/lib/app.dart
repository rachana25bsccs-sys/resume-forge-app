import 'package:material_ui/material_ui.dart';

import 'screens/calculator_screen.dart';
import 'screens/dashboard_screen.dart';
import 'screens/guide_screen.dart';
import 'screens/history_screen.dart';
import 'theme/app_theme.dart';

class ResumeForgeApp extends StatefulWidget {
  const ResumeForgeApp({super.key});

  @override
  State<ResumeForgeApp> createState() => _ResumeForgeAppState();
}

class _ResumeForgeAppState extends State<ResumeForgeApp> {
  ThemeMode _themeMode = ThemeMode.system;
  int _selectedIndex = 0;

  bool _isCurrentlyDark(BuildContext context) {
    final platformDark =
        (MediaQuery.maybePlatformBrightnessOf(context) ?? Brightness.light) == Brightness.dark;
    return _themeMode == ThemeMode.dark || (_themeMode == ThemeMode.system && platformDark);
  }

  void _toggleTheme(BuildContext context) {
    setState(() {
      _themeMode = _isCurrentlyDark(context) ? ThemeMode.light : ThemeMode.dark;
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDarkMode = _isCurrentlyDark(context);

    final destinations = <Widget>[
      DashboardScreen(
        onCreateResume: () => setState(() => _selectedIndex = 1),
        onOpenResumes: () => setState(() => _selectedIndex = 2),
        onOpenGuide: () => setState(() => _selectedIndex = 3),
        onToggleTheme: () => _toggleTheme(context),
        isDarkMode: isDarkMode,
      ),
      const CalculatorScreen(),
      const HistoryScreen(),
      const GuideScreen(),
    ];

    return MaterialApp(
      title: 'Resume Forge',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: _themeMode,
      home: Scaffold(
        body: IndexedStack(index: _selectedIndex, children: destinations),
        bottomNavigationBar: NavigationBar(
          selectedIndex: _selectedIndex,
          onDestinationSelected: (index) => setState(() => _selectedIndex = index),
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.home_outlined),
              selectedIcon: Icon(Icons.home),
              label: 'Home',
            ),
            NavigationDestination(
              icon: Icon(Icons.edit_document),
              selectedIcon: Icon(Icons.description),
              label: 'Builder',
            ),
            NavigationDestination(
              icon: Icon(Icons.folder_outlined),
              selectedIcon: Icon(Icons.folder),
              label: 'Resumes',
            ),
            NavigationDestination(
              icon: Icon(Icons.menu_book_outlined),
              selectedIcon: Icon(Icons.menu_book),
              label: 'Guide',
            ),
          ],
        ),
      ),
    );
  }
}
