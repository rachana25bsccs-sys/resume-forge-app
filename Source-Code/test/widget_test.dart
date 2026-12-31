import 'package:flutter_test/flutter_test.dart';

import 'package:rainwater_calculator/app.dart';

void main() {
  testWidgets('Resume Forge homepage and navigation render', (tester) async {
    await tester.pumpWidget(const ResumeForgeApp());
    expect(find.text('Resume Forge'), findsOneWidget);
    expect(find.text('Build a resume that gets shortlisted'), findsOneWidget);
    expect(find.text('Builder'), findsOneWidget);
    expect(find.text('Resumes'), findsOneWidget);
    expect(find.text('Guide'), findsOneWidget);
  });
}
