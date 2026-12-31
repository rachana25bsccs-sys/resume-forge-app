import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'models/resume_template.dart';
import 'screens/builder_screen.dart';
import 'screens/dashboard_screen.dart';
import 'screens/guide_screen.dart';
import 'screens/login_screen.dart';
import 'screens/resume_preview_screen.dart';
import 'screens/signup_screen.dart';
import 'screens/templates_screen.dart';
import 'theme/app_theme.dart';

class ResumeForgeApp extends StatefulWidget {
  const ResumeForgeApp({super.key});

  @override
  State<ResumeForgeApp> createState() => _ResumeForgeAppState();
}

class _ResumeForgeAppState extends State<ResumeForgeApp> {
  static const _prefSignedIn = 'rf_signed_in';
  static const _prefUserName = 'rf_user_name';
  static const _prefUserEmail = 'rf_user_email';
  static const _prefUserRole = 'rf_user_role';
  static const _prefSelectedTemplate = 'rf_selected_template_id';

  ThemeMode _themeMode = ThemeMode.system;
  int _selectedIndex = 0;
  int _previewRefreshTick = 0;
  int _previewInitialSubTab = 0;
  bool _isAuthenticated = false;
  String? _userName;
  String _selectedTemplateId = ResumeTemplate.catalog.first.id;

  @override
  void initState() {
    super.initState();
    _restoreSession();
  }

  Future<void> _restoreSession() async {
    final prefs = await SharedPreferences.getInstance();
    final signedIn = prefs.getBool(_prefSignedIn) ?? false;
    final templateId = prefs.getString(_prefSelectedTemplate);
    if (!mounted) return;

    setState(() {
      if (templateId != null && templateId.isNotEmpty) {
        _selectedTemplateId = templateId;
      }
      if (signedIn) {
        _isAuthenticated = true;
        _userName = prefs.getString(_prefUserName);
      }
    });
  }

  Future<void> _handleAuthenticated({
    required String name,
    required String email,
    required bool rememberMe,
    String role = '',
  }) async {
    final prefs = await SharedPreferences.getInstance();
    if (rememberMe) {
      await prefs.setBool(_prefSignedIn, true);
      await prefs.setString(_prefUserName, name);
      await prefs.setString(_prefUserEmail, email);
      if (role.isNotEmpty) {
        await prefs.setString(_prefUserRole, role);
      } else {
        await prefs.remove(_prefUserRole);
      }
    } else {
      await prefs.remove(_prefSignedIn);
      await prefs.remove(_prefUserName);
      await prefs.remove(_prefUserEmail);
      await prefs.remove(_prefUserRole);
    }

    if (!mounted) return;
    setState(() {
      _isAuthenticated = true;
      _userName = name;
      _selectedIndex = 0;
    });
  }

  void _handleOpenSignUp(BuildContext navContext) {
    Navigator.of(navContext).push(
      MaterialPageRoute<void>(
        builder: (_) => SignupScreen(
          onAccountCreated: ({
            required String name,
            required String email,
            required String role,
          }) {
            _handleAuthenticated(
              name: name,
              email: email,
              rememberMe: true,
              role: role,
            );
          },
          onContinueAsGuest: _handleContinueAsGuest,
          onToggleTheme: () => _toggleTheme(context),
        ),
      ),
    );
  }

  void _handleOpenTemplates(BuildContext _) {
    setState(() => _selectedIndex = 2);
  }

  void _handleOpenPreview({int subTab = 0}) {
    setState(() {
      _previewInitialSubTab = subTab;
      _previewRefreshTick++;
      _selectedIndex = 3;
    });
  }

  void _handleContinueAsGuest() {
    setState(() {
      _isAuthenticated = true;
      _userName = 'Guest';
      _selectedIndex = 0;
    });
  }

  Future<void> _handleSignOut() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_prefSignedIn);
    await prefs.remove(_prefUserName);
    await prefs.remove(_prefUserEmail);
    await prefs.remove(_prefUserRole);

    if (!mounted) return;
    setState(() {
      _isAuthenticated = false;
      _userName = null;
      _selectedIndex = 0;
    });
  }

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
        onOpenResumes: () => _handleOpenPreview(subTab: 0),
        onOpenAtsCheck: () => _handleOpenPreview(subTab: 1),
        onOpenGuide: () => setState(() => _selectedIndex = 4),
        onOpenTemplates: _handleOpenTemplates,
        onToggleTheme: () => _toggleTheme(context),
        onSignOut: _handleSignOut,
        userName: _userName,
        activeTemplateName: ResumeTemplate.byId(_selectedTemplateId).name,
        templateCount: ResumeTemplate.catalog.length,
        isDarkMode: isDarkMode,
      ),
      const BuilderScreen(),
      TemplatesScreen(
        embedded: true,
        onTemplateSelected: (template) {
          setState(() {
            _selectedTemplateId = template.id;
            _previewRefreshTick++;
          });
        },
        onStartEditing: () => setState(() => _selectedIndex = 1),
      ),
      PreviewScreen(
        refreshTrigger: _previewRefreshTick,
        initialSubTab: _previewInitialSubTab,
        onOpenBuilder: () => setState(() => _selectedIndex = 1),
        onTemplateChanged: (template) {
          setState(() => _selectedTemplateId = template.id);
        },
      ),
      const GuideScreen(),
    ];

    return MaterialApp(
      title: 'Resume Forge',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: _themeMode,
      home: _isAuthenticated
          ? Scaffold(
              body: IndexedStack(index: _selectedIndex, children: destinations),
              bottomNavigationBar: NavigationBar(
                selectedIndex: _selectedIndex,
                onDestinationSelected: (index) => setState(() {
                  _selectedIndex = index;
                  if (index == 3) {
                    _previewRefreshTick++;
                  }
                }),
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
                    icon: Icon(Icons.layers_outlined),
                    selectedIcon: Icon(Icons.layers),
                    label: 'Templates',
                  ),
                  NavigationDestination(
                    icon: Icon(Icons.visibility_outlined),
                    selectedIcon: Icon(Icons.visibility),
                    label: 'Preview',
                  ),
                  NavigationDestination(
                    icon: Icon(Icons.menu_book_outlined),
                    selectedIcon: Icon(Icons.menu_book),
                    label: 'Guide',
                  ),
                ],
              ),
            )
          : LoginScreen(
              onAuthenticated: _handleAuthenticated,
              onOpenSignUp: _handleOpenSignUp,
              onContinueAsGuest: _handleContinueAsGuest,
              onToggleTheme: () => _toggleTheme(context),
              isDarkMode: isDarkMode,
            ),
    );
  }
}
