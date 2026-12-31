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

  testWidgets('Guest can open Builder and see Education form', (tester) async {
    await tester.pumpWidget(const ResumeForgeApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Continue as guest'));
    await tester.pumpAndSettle();

    expect(find.text('Build a resume that gets shortlisted'), findsOneWidget);

    await tester.tap(find.text('Builder'));
    await tester.pumpAndSettle();

    expect(find.text('Academic Background'), findsOneWidget);
    expect(find.text('Add education details'), findsOneWidget);
    expect(find.text('Institution / University'), findsOneWidget);
    expect(find.text('Save education'), findsOneWidget);
  });
}
