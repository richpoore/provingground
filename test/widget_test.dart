import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:doctrine_discovered/data/sample_questions.dart';
import 'package:doctrine_discovered/main.dart';

void main() {
  testWidgets(
    'validates empty and short fields, toggles password, logs in and logs out',
    (WidgetTester tester) async {
      await tester.pumpWidget(const DoctrineDiscoveredApp());

      final usernameFieldFinder = find.widgetWithText(
        TextFormField,
        'Username',
      );
      final passwordFieldFinder = find.widgetWithText(
        TextFormField,
        'Password',
      );

      // 1. Submitting empty fields displays required-field errors.
      await tester.tap(find.text('Log In'));
      await tester.pump();

      expect(find.text('Please enter your username.'), findsOneWidget);
      expect(find.text('Please enter your password.'), findsOneWidget);

      // 2. Submitting too-short values displays minimum-length errors.
      await tester.enterText(usernameFieldFinder, 'peter'); // 5 chars
      await tester.enterText(passwordFieldFinder, '1234567'); // 7 chars
      await tester.tap(find.text('Log In'));
      await tester.pump();

      expect(
        find.text('Username must be at least 6 characters.'),
        findsOneWidget,
      );
      expect(
        find.text('Password must be at least 8 characters.'),
        findsOneWidget,
      );

      // 3. Password starts obscured and toggles visibility on icon tap.
      EditableText passwordEditable() => tester.widget<EditableText>(
        find.descendant(
          of: passwordFieldFinder,
          matching: find.byType(EditableText),
        ),
      );

      expect(passwordEditable().obscureText, isTrue);

      await tester.tap(find.byIcon(Icons.visibility_outlined));
      await tester.pump();
      expect(passwordEditable().obscureText, isFalse);

      // 4. Valid credentials navigate to WelcomeScreen.
      await tester.enterText(usernameFieldFinder, 'augustine');
      await tester.enterText(passwordFieldFinder, 'grace alone');

      await tester.tap(find.text('Log In'));
      await tester.pumpAndSettle();

      expect(find.text('Welcome, augustine!'), findsOneWidget);
      expect(find.text('Start Question Engine'), findsOneWidget);

      // 5. Logging out returns to LoginScreen cleanly (no back button).
      final logoutFinder = find.text('Log Out');
      await tester.ensureVisible(logoutFinder);
      await tester.pumpAndSettle();
      await tester.tap(logoutFinder);
      await tester.pumpAndSettle();

      expect(find.text('Log In'), findsOneWidget);
      expect(find.byType(BackButton), findsNothing);
    },
  );

  testWidgets(
    'reveals acceptable answers and importance slider, completes assessment, and shows results',
    (WidgetTester tester) async {
      await tester.pumpWidget(const DoctrineDiscoveredApp());

      // Log in first.
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Username'),
        'augustine',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Password'),
        'grace alone',
      );
      await tester.tap(find.text('Log In'));
      await tester.pumpAndSettle();

      // Launch the Question Engine from WelcomeScreen.
      await tester.tap(find.text('Start Question Engine'));
      await tester.pumpAndSettle();

      expect(
        find.text('Question 1 of ${sampleQuestions.length}'),
        findsOneWidget,
      );

      // Progressive reveal: sections 2 & 3 are hidden until a belief is picked.
      expect(
        find.text('2. Also acceptable in a church (optional)'),
        findsNothing,
      );
      expect(find.byType(Slider), findsNothing);

      // Next is disabled until an option is selected.
      final nextButton = tester.widget<ElevatedButton>(
        find.widgetWithText(ElevatedButton, 'Next'),
      );
      expect(nextButton.onPressed, isNull);

      // Answer every question; on Question 1 also select an acceptable match
      // and interact with the importance slider.
      for (var i = 0; i < sampleQuestions.length; i++) {
        final question = sampleQuestions[i];

        // Pick the first option as "Your belief".
        final ownChoiceFinder = find.text(question.options.first.text);
        await tester.ensureVisible(ownChoiceFinder);
        await tester.pumpAndSettle();
        await tester.tap(ownChoiceFinder);
        await tester.pumpAndSettle();

        if (i == 0) {
          expect(
            find.text('2. Also acceptable in a church (optional)'),
            findsOneWidget,
          );
          expect(find.byType(Slider), findsOneWidget);
          expect(find.text('Somewhat Important (1x)'), findsOneWidget);

          // Select option 1 as also acceptable.
          final altFinder = find.byKey(
            ValueKey<String>('acceptable_${question.id}_1'),
          );
          await tester.ensureVisible(altFinder);
          await tester.pumpAndSettle();
          await tester.tap(altFinder);
          await tester.pumpAndSettle();
          expect(find.byIcon(Icons.check_box), findsOneWidget);

          // Drag slider to Essential (5x).
          final sliderFinder = find.byType(Slider);
          await tester.ensureVisible(sliderFinder);
          await tester.pumpAndSettle();
          await tester.drag(sliderFinder, const Offset(300, 0));
          await tester.pumpAndSettle();
          expect(find.text('Essential (5x)'), findsOneWidget);
        }

        final isLast = i == sampleQuestions.length - 1;
        await tester.tap(find.text(isLast ? 'See Results' : 'Next'));
        await tester.pumpAndSettle();
      }

      // Verify ResultsScreen appears and can return to WelcomeScreen.
      expect(find.text('Your Theological Profile'), findsOneWidget);
      expect(find.text('Results for augustine'), findsOneWidget);
      expect(find.text('Top Tradition Match'), findsOneWidget);

      final backHomeFinder = find.text('Back to Home');
      await tester.ensureVisible(backHomeFinder);
      await tester.pumpAndSettle();
      await tester.tap(backHomeFinder);
      await tester.pumpAndSettle();
      expect(find.text('Welcome, augustine!'), findsOneWidget);
    },
  );
}
