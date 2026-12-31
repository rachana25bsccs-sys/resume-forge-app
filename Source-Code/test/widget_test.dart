import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:rainwater_calculator/app.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('Login navigates to dedicated Sign up page', (tester) async {
    await tester.pumpWidget(const ResumeForgeApp());
    await tester.pumpAndSettle();

    expect(find.text('Welcome back'), findsOneWidget);
    expect(find.text('Sign up'), findsOneWidget);

    await tester.tap(find.text('Sign up'));
    await tester.pumpAndSettle();

    expect(find.text('Create your account'), findsOneWidget);
    expect(find.text('Confirm password'), findsOneWidget);
  });

  testWidgets('Preview tab opens ATS & Keyword Checker with custom keywords', (tester) async {
    await tester.pumpWidget(const ResumeForgeApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Continue as guest'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Preview'));
    await tester.pumpAndSettle();

    expect(find.text('Resume Preview'), findsOneWidget);
    expect(find.text('Live Resume'), findsOneWidget);

    await tester.tap(find.textContaining('ATS ('));
    await tester.pumpAndSettle();

    expect(find.text('ATS Audit Checklist'), findsOneWidget);
    expect(find.text('Job Description Keyword Match'), findsOneWidget);
    expect(find.text('Extra target keywords (optional)'), findsOneWidget);
  });
}
