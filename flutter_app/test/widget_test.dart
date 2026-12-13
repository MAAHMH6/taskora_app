import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:taskora/models.dart';
import 'package:taskora/screens/auth_screens.dart';
import 'package:taskora/state/theme_state.dart';

void main() {
  test('parseCaptureLocally extracts clean tasks and relative dates', () {
    final now = DateTime(2026, 12, 3, 10, 0);
    final drafts = parseCaptureLocally(
      'I need to finish my website by Thursday, study Google Cloud tomorrow, and call three schools next week.',
      now: now,
    );
    expect(drafts.length, 3);
    expect(drafts[0].title, 'Finish my website by Thursday');
    expect(drafts[0].priority, 'high');
    expect(drafts[1].dueLabel, 'Tomorrow');
    expect(drafts[1].dueDate, '2026-12-04');
    expect(drafts[2].dueLabel, 'Next week');
  });

  testWidgets('WelcomeScreen renders Taskora brand, carousel controls, and auth CTAs', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final theme = ThemeState();
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: theme,
        child: MaterialApp(theme: buildTheme(theme.palette), home: const WelcomeScreen()),
      ),
    );
    await tester.pump();
    expect(find.text('TASKORA'), findsOneWidget);
    expect(find.text('Finalize Q4 product roadmap'), findsOneWidget);
    expect(find.text('Review design system tokens'), findsOneWidget);
    expect(find.text('Create account'), findsOneWidget);
    expect(find.text('Sign in'), findsOneWidget);
  });
}
