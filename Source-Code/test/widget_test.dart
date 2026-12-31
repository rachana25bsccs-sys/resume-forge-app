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
    expect(find.text('Target role (optional)'), findsOneWidget);
  });

  testWidgets('Builder tab includes Education, Skills, Experience, Projects, and Objective',
      (tester) async {
    await tester.pumpWidget(const ResumeForgeApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Continue as guest'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Builder'));
    await tester.pumpAndSettle();

    expect(find.text('Resume Builder'), findsOneWidget);
    expect(find.text('Academic Background'), findsOneWidget);

    await tester.tap(find.text('Objective'));
    await tester.pumpAndSettle();

    expect(find.text('Objective Generator'), findsOneWidget);
    expect(find.text('Generate 3 objectives'), findsOneWidget);
  });
}
