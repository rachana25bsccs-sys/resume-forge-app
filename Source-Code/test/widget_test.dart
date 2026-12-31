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

  testWidgets('Templates tab displays 18 designs across 8 layouts', (tester) async {
    await tester.pumpWidget(const ResumeForgeApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Continue as guest'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Templates').last);
    await tester.pumpAndSettle();

    expect(find.text('18 Designs • 8 Layouts'), findsOneWidget);
    expect(find.text('Executive Classic'), findsOneWidget);
    expect(find.text('Chrono Timeline'), findsOneWidget);
    expect(find.text('Editorial Serif'), findsOneWidget);
  });
}
