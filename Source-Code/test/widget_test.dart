import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:rainwater_calculator/app.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('Login screen renders and guest enters homepage', (tester) async {
    await tester.pumpWidget(const ResumeForgeApp());
    await tester.pumpAndSettle();

    expect(find.text('Resume Forge'), findsOneWidget);
    expect(find.text('Welcome back'), findsOneWidget);
    expect(find.text('Continue as guest'), findsOneWidget);

    await tester.tap(find.text('Continue as guest'));
    await tester.pumpAndSettle();

    expect(find.text('Build a resume that gets shortlisted'), findsOneWidget);
    expect(find.text('Builder'), findsOneWidget);
    expect(find.text('Resumes'), findsOneWidget);
    expect(find.text('Guide'), findsOneWidget);
  });
}
