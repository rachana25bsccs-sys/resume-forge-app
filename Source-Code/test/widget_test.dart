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

  testWidgets('Preview supports Save resume, Edit resume, and Download PDF', (tester) async {
    await tester.pumpWidget(const ResumeForgeApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Continue as guest'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Preview'));
    await tester.pumpAndSettle();

    expect(find.text('Edit resume'), findsOneWidget);
    expect(find.text('Save resume'), findsOneWidget);
    expect(find.text('Download PDF'), findsOneWidget);

    await tester.tap(find.text('Save resume'));
    await tester.pumpAndSettle();

    expect(find.text('Save resume version'), findsOneWidget);
  });
}
