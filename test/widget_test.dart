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
    'completes assessment, explores Churches & People matches, and invites a person',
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
        find.text('2. Also acceptable in a match (optional)'),
        findsNothing,
      );
      expect(find.byType(Slider), findsNothing);

      // Answer every question; on Question 1 also select an acceptable match
      // and interact with the importance slider.
      for (var i = 0; i < sampleQuestions.length; i++) {
        final question = sampleQuestions[i];

        final ownChoiceFinder = find.text(question.options.first.text);
        await tester.ensureVisible(ownChoiceFinder);
        await tester.pumpAndSettle();
        await tester.tap(ownChoiceFinder);
        await tester.pumpAndSettle();

        if (i == 0) {
          expect(
            find.text('2. Also acceptable in a match (optional)'),
            findsOneWidget,
          );
          expect(find.byType(Slider), findsOneWidget);

          final altFinder = find.byKey(
            ValueKey<String>('acceptable_${question.id}_1'),
          );
          await tester.ensureVisible(altFinder);
          await tester.pumpAndSettle();
          await tester.tap(altFinder);
          await tester.pumpAndSettle();
          expect(find.byIcon(Icons.check_box), findsOneWidget);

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

      // Open Match Discovery from ResultsScreen.
      expect(find.text('Your Theological Profile'), findsOneWidget);
      final exploreFinder = find.text('Explore Matches (Churches & People)');
      await tester.ensureVisible(exploreFinder);
      await tester.pumpAndSettle();
      await tester.tap(exploreFinder);
      await tester.pumpAndSettle();

      expect(find.text('Discover Matches'), findsOneWidget);

      // Switch to Churches tab and verify both official and compiled churches exist.
      await tester.tap(find.text('Churches'));
      await tester.pumpAndSettle();
      expect(find.text('Official Staff'), findsWidgets);

      // Switch to People tab, open a person's detail screen, and send an invite.
      await tester.tap(find.text('People'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Hannah M.'));
      await tester.pumpAndSettle();

      expect(find.text('Topic-by-Topic Comparison'), findsOneWidget);
      final inviteFinder = find.text('Invite to Match & Chat');
      await tester.ensureVisible(inviteFinder);
      await tester.pumpAndSettle();
      await tester.tap(inviteFinder);
      await tester.pumpAndSettle();

      expect(find.text('Invitation Sent'), findsOneWidget);

      // Navigate back to Match Discovery and verify the Invitation Sent chip persisted.
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('Invitation Sent'), findsOneWidget);
    },
  );
}
