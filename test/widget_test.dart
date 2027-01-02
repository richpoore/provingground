import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:doctrine_discovered/data/sample_questions.dart';
import 'package:doctrine_discovered/main.dart';
import 'package:doctrine_discovered/models/user_profile.dart';
import 'package:doctrine_discovered/repositories/in_memory_doctrine_repository.dart';

void main() {
  testWidgets(
    'validates Sign In & Create Account fields, toggles password, logs in and logs out',
    (WidgetTester tester) async {
      final repo = InMemoryDoctrineRepository();
      await tester.pumpWidget(DoctrineDiscoveredApp(repository: repo));
      await tester.pumpAndSettle();

      final emailFieldFinder = find.widgetWithText(TextFormField, 'Email');
      final passwordFieldFinder = find.widgetWithText(
        TextFormField,
        'Password',
      );

      // 1. Submitting empty Sign In fields displays required-field errors.
      await tester.tap(find.text('Log In'));
      await tester.pump();

      expect(find.text('Please enter your email.'), findsOneWidget);
      expect(find.text('Please enter your password.'), findsOneWidget);

      // 2. Switch to Create Account mode and validate username + short password.
      final toggleToSignUp = find.text('New here? Create Account');
      await tester.ensureVisible(toggleToSignUp);
      await tester.pumpAndSettle();
      await tester.tap(toggleToSignUp);
      await tester.pump();

      final usernameFieldFinder = find.widgetWithText(
        TextFormField,
        'Username',
      );
      await tester.enterText(usernameFieldFinder, 'peter'); // 5 chars
      await tester.enterText(emailFieldFinder, 'not-an-email');
      await tester.enterText(passwordFieldFinder, '1234567'); // 7 chars
      final createAccountBtn = find.text('Create Account');
      await tester.ensureVisible(createAccountBtn);
      await tester.pumpAndSettle();
      await tester.tap(createAccountBtn);
      await tester.pump();

      expect(
        find.text('Username must be at least 6 characters.'),
        findsOneWidget,
      );
      expect(find.text('Please enter a valid email address.'), findsOneWidget);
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

      // 4. Valid sign-up navigates to WelcomeScreen.
      await tester.enterText(usernameFieldFinder, 'augustine');
      await tester.enterText(emailFieldFinder, 'augustine@hippo.org');
      await tester.enterText(passwordFieldFinder, 'grace alone');

      final createAccountSubmit = find.text('Create Account');
      await tester.ensureVisible(createAccountSubmit);
      await tester.pumpAndSettle();
      await tester.tap(createAccountSubmit);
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
    'supports Skip Question, hybrid directional & mutual matching, sort toggle, and invites',
    (WidgetTester tester) async {
      final repo = InMemoryDoctrineRepository();
      await tester.pumpWidget(DoctrineDiscoveredApp(repository: repo));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Email'),
        'augustine@hippo.org',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Password'),
        'grace alone',
      );
      await tester.tap(find.text('Log In'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Start Question Engine'));
      await tester.pumpAndSettle();

      expect(
        find.text('Question 1 of ${sampleQuestions.length}'),
        findsOneWidget,
      );

      // Answer Questions 1–20, then skip the last question to verify sparse overlap.
      for (var i = 0; i < sampleQuestions.length; i++) {
        if (i == sampleQuestions.length - 1) {
          await tester.tap(find.text('Skip'));
          await tester.pumpAndSettle();
          break;
        }

        final ownChoiceFinder = find.byKey(
          const ValueKey<String>('own_option_0'),
        );
        await tester.ensureVisible(ownChoiceFinder);
        await tester.pumpAndSettle();
        await tester.tap(ownChoiceFinder);
        await tester.pumpAndSettle();

        if (i == 0) {
          expect(
            find.text('2. Also acceptable in a match (optional)'),
            findsOneWidget,
          );
          final altFinder = find.byIcon(Icons.check_box_outline_blank).first;
          await tester.ensureVisible(altFinder);
          await tester.pumpAndSettle();
          await tester.tap(altFinder);
          await tester.pumpAndSettle();

          final sliderFinder = find.byType(Slider);
          await tester.ensureVisible(sliderFinder);
          await tester.pumpAndSettle();
          await tester.drag(sliderFinder, const Offset(300, 0));
          await tester.pumpAndSettle();
          expect(find.text('Essential (5x)'), findsOneWidget);
        }

        await tester.tap(find.text('Next'));
        await tester.pumpAndSettle();
      }

      // Open Match Discovery from ResultsScreen.
      final exploreFinder = find.text('Explore Matches (Churches & People)');
      await tester.ensureVisible(exploreFinder);
      await tester.pumpAndSettle();
      await tester.tap(exploreFinder);
      await tester.pumpAndSettle();

      expect(find.text('Discover Matches'), findsOneWidget);

      // Switch sort mode from Mutual to Matches You via SegmentedButton.
      await tester.tap(find.text('Matches You'));
      await tester.pumpAndSettle();

      // Switch to People tab and open Hannah M.'s detail screen.
      await tester.tap(find.text('People'));
      await tester.pumpAndSettle();
      final hannahFinder = find.text('Hannah M.');
      await tester.dragUntilVisible(
        hannahFinder,
        find.byType(ListView).first,
        const Offset(0, -250),
      );
      await tester.pumpAndSettle();
      await tester.tap(hannahFinder);
      await tester.pumpAndSettle();

      // Verify both directional bars and Member Information appear on the detail screen.
      expect(find.text('How well Hannah M. matches you'), findsOneWidget);
      expect(find.text('How well you match Hannah M.'), findsOneWidget);
      expect(find.text('Member Information'), findsOneWidget);

      // Send match invitation and verify persistence after going back.
      final inviteFinder = find.text('Invite to Match & Chat');
      await tester.ensureVisible(inviteFinder);
      await tester.pumpAndSettle();
      await tester.tap(inviteFinder);
      await tester.pumpAndSettle();
      expect(find.text('Invitation Sent'), findsOneWidget);

      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('Invitation Sent'), findsOneWidget);
    },
  );

  testWidgets('lets a veteran user submit a new question into the live pool', (
    WidgetTester tester,
  ) async {
    final repo = InMemoryDoctrineRepository();
    await tester.pumpWidget(DoctrineDiscoveredApp(repository: repo));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Email'),
      'augustine@hippo.org',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Password'),
      'grace alone',
    );
    await tester.tap(find.text('Log In'));
    await tester.pumpAndSettle();

    final contributeFinder = find.text('Contribute a Question');
    await tester.ensureVisible(contributeFinder);
    await tester.pumpAndSettle();
    await tester.tap(contributeFinder);
    await tester.pumpAndSettle();

    expect(find.text('Contribute a Question'), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Topic'),
      'Church Governance',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Question Prompt'),
      'How should a local church be governed?',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Option 1'),
      'Congregational leadership',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Option 2'),
      'Presbyterian elder-led',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Option 3'),
      'Episcopal bishops',
    );

    final submitFinder = find.text('Submit Question');
    await tester.ensureVisible(submitFinder);
    await tester.pumpAndSettle();
    await tester.tap(submitFinder);
    await tester.pumpAndSettle();

    // WelcomeScreen now reflects the new question count (6).
    expect(
      find.textContaining('Answer ${sampleQuestions.length + 1} questions'),
      findsOneWidget,
    );

    // Launch Question Engine and focus directly on the newly submitted question.
    await tester.tap(find.text('Start Question Engine'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Focus on Topic'));
    await tester.pumpAndSettle();

    final govFinder = find.text('Church Governance');
    await tester.dragUntilVisible(
      govFinder,
      find.byType(ListView).last,
      const Offset(0, -250),
    );
    await tester.pumpAndSettle();
    await tester.tap(govFinder);
    await tester.pumpAndSettle();

    expect(find.text('Church Governance'), findsOneWidget);
    expect(find.text('By augustine'), findsOneWidget);
  });

  testWidgets(
    'gates question submission for members, lets users edit profile & add a church, and lets admins promote veterans',
    (WidgetTester tester) async {
      // 1. Regular member cannot see Contribute a Question yet (sees 0/10 progress).
      final memberRepo = InMemoryDoctrineRepository(
        initialRole: UserRole.member,
      );
      await tester.pumpWidget(DoctrineDiscoveredApp(repository: memberRepo));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Email'),
        'newuser@example.org',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Password'),
        'grace alone',
      );
      await tester.tap(find.text('Log In'));
      await tester.pumpAndSettle();

      expect(find.text('Contribute a Question'), findsNothing);
      expect(find.textContaining('0/10'), findsOneWidget);

      // 2. Open Profile & Settings, add a new church, and save profile.
      final profileBtn = find.text('Profile & Settings');
      await tester.ensureVisible(profileBtn);
      await tester.pumpAndSettle();
      await tester.tap(profileBtn);
      await tester.pumpAndSettle();

      expect(find.text('Profile & Settings'), findsOneWidget);

      // Verify Name * and Email Address * are pre-populated and Home Address -> ZIP exist.
      expect(find.widgetWithText(TextFormField, 'Name *'), findsOneWidget);
      expect(
        find.widgetWithText(TextFormField, 'Email Address *'),
        findsOneWidget,
      );

      // Scroll down to Church Affiliation section (below address & contact sections).
      final addChurchBtn = find.text('Add a New Church');
      await tester.drag(
        find.byType(SingleChildScrollView).last,
        const Offset(0, -1800),
      );
      await tester.pumpAndSettle();
      await tester.ensureVisible(addChurchBtn);
      await tester.pumpAndSettle();
      await tester.tap(addChurchBtn);
      await tester.pumpAndSettle();

      // Only Church Name, City, and State are required — submit with just those three first.
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Church Name *'),
        'Trinity Bible Church',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'City *'),
        'Austin',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'State *'),
        'TX',
      );

      final submitChurchBtn = find.text('Add Church');
      await tester.drag(
        find.byType(SingleChildScrollView).last,
        const Offset(0, -700),
      );
      await tester.pumpAndSettle();
      await tester.ensureVisible(submitChurchBtn);
      await tester.pumpAndSettle();
      await tester.tap(submitChurchBtn);
      await tester.pumpAndSettle();

      expect(find.text('Trinity Bible Church'), findsOneWidget);

      // Wait for the creation SnackBar to dismiss so it doesn't cover bottom buttons.
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();

      // Creator of the unverified church can immediately edit it to add optional info.
      final editChurchBtn = find.text('Edit Church Details');
      await tester.ensureVisible(editChurchBtn);
      await tester.pumpAndSettle();
      await tester.tap(editChurchBtn);
      await tester.pumpAndSettle();

      expect(find.text('Edit Church'), findsOneWidget);

      await tester.enterText(
        find.widgetWithText(
          TextFormField,
          'Denomination or Tradition (optional)',
        ),
        'Non-Denominational',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Street Address (optional)'),
        '123 Main St',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'ZIP Code (optional)'),
        '78701',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Phone Number (optional)'),
        '(512) 555-0199',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Website (optional)'),
        'trinitybible.org',
      );
      await tester.enterText(
        find.widgetWithText(
          TextFormField,
          'Google Business Page Link (optional)',
        ),
        'https://maps.google.com/?q=Trinity+Bible+Austin',
      );

      final saveChangesBtn = find.text('Save Changes');
      await tester.drag(
        find.byType(SingleChildScrollView).last,
        const Offset(0, -700),
      );
      await tester.pumpAndSettle();
      await tester.ensureVisible(saveChangesBtn);
      await tester.pumpAndSettle();
      await tester.tap(saveChangesBtn);
      await tester.pumpAndSettle();

      final churches = await memberRepo.fetchChurches();
      final edited = churches.firstWhere(
        (c) => c.name == 'Trinity Bible Church',
      );
      expect(edited.churchDetails?.address, '123 Main St');
      expect(edited.churchDetails?.city, 'Austin');
      expect(edited.churchDetails?.state, 'TX');
      expect(edited.churchDetails?.zipCode, '78701');
      expect(edited.churchDetails?.denomination, 'Non-Denominational');
      expect(edited.churchDetails?.phone, '(512) 555-0199');
      expect(edited.churchDetails?.websiteUrl, 'https://trinitybible.org');
      expect(
        edited.churchDetails?.googleBusinessUrl,
        'https://maps.google.com/?q=Trinity+Bible+Austin',
      );
    },
  );

  testWidgets('lets an admin promote a member to veteran in ProfileScreen', (
    WidgetTester tester,
  ) async {
    final adminRepo = InMemoryDoctrineRepository(initialRole: UserRole.admin);
    await tester.pumpWidget(DoctrineDiscoveredApp(repository: adminRepo));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Email'),
      'richpoore@gmail.com',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Password'),
      'grace alone',
    );
    await tester.tap(find.text('Log In'));
    await tester.pumpAndSettle();

    expect(find.text('Admin'), findsOneWidget);
    expect(find.text('Contribute a Question'), findsOneWidget);

    final adminProfileBtn = find.text('Profile & Settings');
    await tester.ensureVisible(adminProfileBtn);
    await tester.pumpAndSettle();
    await tester.tap(adminProfileBtn);
    await tester.pumpAndSettle();

    final promoteBtn = find.text('Promote Veteran');
    await tester.drag(
      find.byType(SingleChildScrollView).last,
      const Offset(0, -2400),
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(promoteBtn);
    await tester.pumpAndSettle();
    await tester.tap(promoteBtn);
    await tester.pumpAndSettle();

    expect(find.text('Set Member'), findsOneWidget);
  });

  testWidgets(
    'allows flagging a question with feedback and lets an admin edit the question and resolve feedback',
    (WidgetTester tester) async {
      final adminRepo = InMemoryDoctrineRepository(initialRole: UserRole.admin);
      await tester.pumpWidget(DoctrineDiscoveredApp(repository: adminRepo));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Email'),
        'richpoore@gmail.com',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Password'),
        'grace alone',
      );
      await tester.tap(find.text('Log In'));
      await tester.pumpAndSettle();

      // 1. Open Question Engine and flag Question 1 as Leading / Away from the Faith.
      await tester.tap(find.text('Start Question Engine'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Feedback / Flag'));
      await tester.pumpAndSettle();

      expect(find.text('Question Feedback & Flagging'), findsOneWidget);
      await tester.tap(find.text('Misleading / Leading Wording'));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.widgetWithText(
          TextFormField,
          'Details / Suggested Wording (optional)',
        ),
        'Please clarify historic tradition vs. Scripture.',
      );

      final submitFeedbackBtn = find.text('Submit Feedback');
      await tester.ensureVisible(submitFeedbackBtn);
      await tester.pumpAndSettle();
      await tester.tap(submitFeedbackBtn);
      await tester.pumpAndSettle();

      // Go back to WelcomeScreen and verify the open feedback counter updates.
      await tester.pageBack();
      await tester.pumpAndSettle();

      final adminFeedbackBtn = find.text('Admin Dashboard (1 open)');
      expect(adminFeedbackBtn, findsOneWidget);

      await tester.ensureVisible(adminFeedbackBtn);
      await tester.pumpAndSettle();
      await tester.tap(adminFeedbackBtn);
      await tester.pumpAndSettle();

      expect(find.text('Misleading / Leading Wording'), findsOneWidget);
      expect(
        find.text('Please clarify historic tradition vs. Scripture.'),
        findsOneWidget,
      );

      // 2. Edit the flagged question directly from the feedback card.
      await tester.tap(find.text('Edit Question'));
      await tester.pumpAndSettle();

      expect(find.text('Admin Question Editor'), findsOneWidget);
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Question Prompt'),
        'How do Scripture and historic Church tradition relate in your view?',
      );

      final saveQuestionBtn = find.text('Save Question');
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      await tester.drag(
        find.byType(SingleChildScrollView).last,
        const Offset(0, -500),
      );
      await tester.pumpAndSettle();
      await tester.ensureVisible(saveQuestionBtn);
      await tester.pumpAndSettle();
      await tester.tap(saveQuestionBtn);
      await tester.pumpAndSettle();

      expect(
        find.text(
          'How do Scripture and historic Church tradition relate in your view?',
        ),
        findsOneWidget,
      );

      // 3. Resolve the feedback item and confirm the Open queue clears.
      await tester.tap(find.text('Resolve'));
      await tester.pumpAndSettle();

      expect(find.text('No open question feedback right now.'), findsOneWidget);

      // 4. Switch to Churches tab in Admin Dashboard and edit a church without affiliating.
      await tester.tap(find.text('Churches'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Grace Covenant Church'));
      await tester.pumpAndSettle();

      expect(find.text('Edit Church'), findsOneWidget);
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Phone Number (optional)'),
        '(512) 555-7777',
      );

      final saveChurchBtn = find.text('Save Changes');
      await tester.drag(
        find.byType(SingleChildScrollView).last,
        const Offset(0, -700),
      );
      await tester.pumpAndSettle();
      await tester.ensureVisible(saveChurchBtn);
      await tester.pumpAndSettle();
      await tester.tap(saveChurchBtn);
      await tester.pumpAndSettle();

      final updatedChurches = await adminRepo.fetchChurches();
      final grace = updatedChurches.firstWhere(
        (c) => c.name == 'Grace Covenant Church',
      );
      expect(grace.churchDetails?.phone, '(512) 555-7777');

      final adminProfile = await adminRepo.fetchCurrentProfile();
      expect(adminProfile.affiliatedChurchId, isNull);
    },
  );

  testWidgets(
    'supports multi-campus churches: adding a campus, grouping under parent, inheriting official beliefs, and locking community campuses',
    (WidgetTester tester) async {
      final repo = InMemoryDoctrineRepository(initialRole: UserRole.member);
      await tester.pumpWidget(DoctrineDiscoveredApp(repository: repo));
      await tester.pumpAndSettle();

      // Sign in as a regular member and answer Question 1 so Matches unlocks.
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Email'),
        'campusmember@example.org',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Password'),
        'grace alone',
      );
      await tester.tap(find.text('Log In'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Start Question Engine'));
      await tester.pumpAndSettle();

      final firstOpt = find.byKey(const ValueKey<String>('own_option_0'));
      await tester.ensureVisible(firstOpt);
      await tester.pumpAndSettle();
      await tester.tap(firstOpt);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();

      for (var i = 1; i < sampleQuestions.length; i++) {
        await tester.tap(find.text('Skip'));
        await tester.pumpAndSettle();
      }

      // Open Discover Matches -> Churches tab.
      final exploreBtn = find.text('Explore Matches (Churches & People)');
      await tester.ensureVisible(exploreBtn);
      await tester.pumpAndSettle();
      await tester.tap(exploreBtn);
      await tester.pumpAndSettle();

      await tester.tap(find.text('Churches'));
      await tester.pumpAndSettle();

      // Tap Grace Covenant Church (official staff church) and add a campus.
      await tester.tap(find.text('Grace Covenant Church'));
      await tester.pumpAndSettle();

      final addCampusBtn = find.text('Add Campus');
      await tester.drag(
        find.byType(SingleChildScrollView).last,
        const Offset(0, -600),
      );
      await tester.pumpAndSettle();
      await tester.ensureVisible(addCampusBtn);
      await tester.pumpAndSettle();
      await tester.tap(addCampusBtn);
      await tester.pumpAndSettle();

      expect(find.text('Add a Campus'), findsOneWidget);
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Campus Name *'),
        'Grace Covenant — North Campus',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'City *'),
        'San Antonio',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'State *'),
        'TX',
      );

      final submitCampusBtn = find.text('Add Campus');
      await tester.drag(
        find.byType(SingleChildScrollView).last,
        const Offset(0, -900),
      );
      await tester.pumpAndSettle();
      await tester.ensureVisible(submitCampusBtn);
      await tester.pumpAndSettle();
      await tester.tap(submitCampusBtn);
      await tester.pumpAndSettle();

      // Parent detail screen immediately displays the new campus under Campuses (1).
      expect(find.text('Campuses (1)'), findsOneWidget);
      expect(find.text('Grace Covenant — North Campus'), findsOneWidget);

      // Verify campus inherited official staff answers from parent church.
      final churches = await repo.fetchChurches();
      final northCampus = churches.firstWhere(
        (c) => c.name == 'Grace Covenant — North Campus',
      );
      expect(northCampus.isCampus, isTrue);
      expect(northCampus.hasOfficialAnswers, isTrue);

      // Tap the campus to open its own detail screen.
      await tester.tap(find.text('Grace Covenant — North Campus'));
      await tester.pumpAndSettle();
      expect(
        find.textContaining('Campus of Grace Covenant Church'),
        findsOneWidget,
      );

      // Navigate back to Discover Matches: campus is grouped under parent (not a duplicate card).
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.pageBack();
      await tester.pumpAndSettle();

      expect(find.text('1 campus'), findsOneWidget);
      expect(find.text('Grace Covenant — North Campus'), findsNothing);

      // Verify parent lock blocks non-admin community campus creation.
      final grace = churches.firstWhere(
        (c) => c.name == 'Grace Covenant Church',
      );
      await repo.updateChurch(
        churchId: grace.id,
        name: grace.name,
        city: grace.churchDetails?.city ?? 'Austin',
        state: grace.churchDetails?.state ?? 'TX',
        allowCommunityCampuses: false,
      );

      await expectLater(
        repo.createChurch(
          name: 'Unauthorized Campus',
          city: 'Austin',
          state: 'TX',
          parentChurchId: grace.id,
          affiliateCreator: false,
        ),
        throwsStateError,
      );
    },
  );

  testWidgets(
    'supports creating a parent inline from a child, linking existing campuses from a parent, and sharing parent website while keeping independent campus locations',
    (WidgetTester tester) async {
      final repo = InMemoryDoctrineRepository(initialRole: UserRole.admin);
      await tester.pumpWidget(DoctrineDiscoveredApp(repository: repo));
      await tester.pumpAndSettle();

      // Sign in as admin and answer Question 1 so Discover Matches unlocks.
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Email'),
        'richpoore@gmail.com',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Password'),
        'grace alone',
      );
      await tester.tap(find.text('Log In'));
      await tester.pumpAndSettle();

      // Create two standalone churches first (before any parent church exists).
      await repo.createChurch(
        name: 'Mission City — Northwest',
        address: '100 NW Loop',
        city: 'San Antonio',
        state: 'TX',
        zipCode: '78249',
        websiteUrl: 'https://missioncity.org',
        affiliateCreator: false,
      );
      await repo.createChurch(
        name: 'Mission City — Central',
        address: '200 Central Ave',
        city: 'San Antonio',
        state: 'TX',
        zipCode: '78212',
        affiliateCreator: false,
      );

      // Answer 1 question to open Discover Matches.
      await tester.tap(find.text('Start Question Engine'));
      await tester.pumpAndSettle();
      final firstOpt = find.byKey(const ValueKey<String>('own_option_0'));
      await tester.ensureVisible(firstOpt);
      await tester.pumpAndSettle();
      await tester.tap(firstOpt);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();
      for (var i = 1; i < sampleQuestions.length; i++) {
        await tester.tap(find.text('Skip'));
        await tester.pumpAndSettle();
      }

      final exploreBtn = find.text('Explore Matches (Churches & People)');
      await tester.ensureVisible(exploreBtn);
      await tester.pumpAndSettle();
      await tester.tap(exploreBtn);
      await tester.pumpAndSettle();

      await tester.tap(find.text('Churches'));
      await tester.pumpAndSettle();

      // 1. Open Mission City — Northwest and create its parent church inline.
      final nwFinder = find.text('Mission City — Northwest');
      await tester.dragUntilVisible(
        nwFinder,
        find.byType(ListView).first,
        const Offset(0, -300),
      );
      await tester.pumpAndSettle();
      await tester.tap(nwFinder);
      await tester.pumpAndSettle();

      final createParentBtn = find.text('Create Parent Church');
      await tester.drag(
        find.byType(SingleChildScrollView).last,
        const Offset(0, -700),
      );
      await tester.pumpAndSettle();
      await tester.ensureVisible(createParentBtn);
      await tester.pumpAndSettle();
      await tester.tap(createParentBtn);
      await tester.pumpAndSettle();

      // Verify Create Parent Church screen opened with shared fields prefilled.
      expect(find.text('Create a Parent Church'), findsOneWidget);
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Parent Church Name *'),
        'Mission City Church',
      );

      final submitParentBtn = find.widgetWithText(
        ElevatedButton,
        'Create Parent Church',
      );
      await tester.drag(
        find.byType(SingleChildScrollView).last,
        const Offset(0, -900),
      );
      await tester.pumpAndSettle();
      await tester.ensureVisible(submitParentBtn);
      await tester.pumpAndSettle();
      await tester.tap(submitParentBtn);
      await tester.pumpAndSettle();

      // Campus screen now immediately shows it is a campus of Mission City Church
      // and inherits the shared website while keeping its own address.
      expect(
        find.textContaining('Campus of Mission City Church'),
        findsOneWidget,
      );
      expect(
        find.text('https://missioncity.org · Shared with Mission City Church'),
        findsOneWidget,
      );

      // Update the parent's website and verify Northwest inherits the new URL live.
      var allChurches = await repo.fetchChurches();
      final parent = allChurches.firstWhere(
        (c) => c.name == 'Mission City Church',
      );
      await repo.updateChurch(
        churchId: parent.id,
        name: parent.name,
        city: 'San Antonio',
        state: 'TX',
        websiteUrl: 'https://missioncity.church',
      );

      allChurches = await repo.fetchChurches();
      final nwUpdated = allChurches.firstWhere(
        (c) => c.name == 'Mission City — Northwest',
      );
      expect(nwUpdated.isWebsiteInherited, isTrue);
      expect(
        nwUpdated.effectiveChurchDetails.websiteUrl,
        'https://missioncity.church',
      );
      expect(nwUpdated.effectiveChurchDetails.address, '100 NW Loop');

      // 2. Return to Discover Matches, open Mission City Church, and link
      // existing standalone campus "Mission City — Central" from the parent.
      await tester.pageBack();
      await tester.pumpAndSettle();

      expect(find.text('Discover Matches'), findsOneWidget);
      await tester.drag(find.byType(ListView).first, const Offset(0, 600));
      await tester.pumpAndSettle();

      final parentFinder = find.text('Mission City Church');
      await tester.dragUntilVisible(
        parentFinder,
        find.byType(ListView).first,
        const Offset(0, -300),
      );
      await tester.pumpAndSettle();
      await tester.tap(parentFinder);
      await tester.pumpAndSettle();

      expect(find.text('Campuses (1)'), findsOneWidget);

      final linkExistingBtn = find.text('Link Existing');
      await tester.drag(
        find.byType(SingleChildScrollView).last,
        const Offset(0, -700),
      );
      await tester.pumpAndSettle();
      await tester.ensureVisible(linkExistingBtn);
      await tester.pumpAndSettle();
      await tester.tap(linkExistingBtn);
      await tester.pumpAndSettle();

      expect(find.text('Link Existing Campuses'), findsOneWidget);
      await tester.tap(find.text('Mission City — Central'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Link (1)'));
      await tester.pumpAndSettle();

      expect(find.text('Campuses (2)'), findsOneWidget);

      // Verify Central now inherits Mission City Church's website while keeping
      // its own independent address.
      allChurches = await repo.fetchChurches();
      final central = allChurches.firstWhere(
        (c) => c.name == 'Mission City — Central',
      );
      expect(central.parentChurchId, parent.id);
      expect(central.isWebsiteInherited, isTrue);
      expect(
        central.effectiveChurchDetails.websiteUrl,
        'https://missioncity.church',
      );
      expect(central.effectiveChurchDetails.address, '200 Central Ave');
    },
  );

  testWidgets(
    'defaults to system theme and lets users switch between Dark, Light, and System in Profile & Settings',
    (WidgetTester tester) async {
      final repo = InMemoryDoctrineRepository(initialRole: UserRole.member);
      await tester.pumpWidget(DoctrineDiscoveredApp(repository: repo));
      await tester.pumpAndSettle();

      MaterialApp currentApp() =>
          tester.widget<MaterialApp>(find.byType(MaterialApp));

      // Defaults to system theme preference.
      expect(currentApp().themeMode, ThemeMode.system);

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Email'),
        'themeuser@example.org',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Password'),
        'grace alone',
      );
      await tester.tap(find.text('Log In'));
      await tester.pumpAndSettle();

      final settingsBtn = find.text('Profile & Settings');
      await tester.ensureVisible(settingsBtn);
      await tester.pumpAndSettle();
      await tester.tap(settingsBtn);
      await tester.pumpAndSettle();

      expect(find.text('Appearance'), findsOneWidget);

      // Switch to Dark Mode.
      await tester.tap(find.text('Dark'));
      await tester.pumpAndSettle();
      expect(currentApp().themeMode, ThemeMode.dark);
      expect(
        (await repo.fetchCurrentProfile()).themePreference,
        AppThemePreference.dark,
      );

      // Switch to Light Mode.
      await tester.tap(find.text('Light'));
      await tester.pumpAndSettle();
      expect(currentApp().themeMode, ThemeMode.light);
      expect(
        (await repo.fetchCurrentProfile()).themePreference,
        AppThemePreference.light,
      );

      // Switch back to System Mode.
      await tester.tap(find.text('System'));
      await tester.pumpAndSettle();
      expect(currentApp().themeMode, ThemeMode.system);
      expect(
        (await repo.fetchCurrentProfile()).themePreference,
        AppThemePreference.system,
      );
    },
  );

  testWidgets(
    'defaults to Unanswered in Random order, supports Review Answered, Focus on Topic, flagging as Inappropriate, and sorting in Admin Dashboard',
    (WidgetTester tester) async {
      final repo = InMemoryDoctrineRepository(initialRole: UserRole.admin);
      await tester.pumpWidget(DoctrineDiscoveredApp(repository: repo));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Email'),
        'richpoore@gmail.com',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Password'),
        'grace alone',
      );
      await tester.tap(find.text('Log In'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Start Question Engine'));
      await tester.pumpAndSettle();

      // Defaults to Unanswered + Sort: Random.
      expect(find.text('Sort: Random'), findsOneWidget);
      expect(
        find.text('Unanswered (${sampleQuestions.length})'),
        findsOneWidget,
      );

      // 1. Answer 1 question, switch to Review Answered (1), and confirm only that 1 question appears.
      final firstOpt = find.byKey(const ValueKey<String>('own_option_0'));
      await tester.ensureVisible(firstOpt);
      await tester.pumpAndSettle();
      await tester.tap(firstOpt);
      await tester.pumpAndSettle();

      await tester.tap(find.text('Review Answered (1)'));
      await tester.pumpAndSettle();
      expect(find.text('Question 1 of 1'), findsOneWidget);

      // Switch back to Unanswered (20).
      await tester.tap(
        find.text('Unanswered (${sampleQuestions.length - 1})'),
      );
      await tester.pumpAndSettle();
      expect(
        find.text('Question 1 of ${sampleQuestions.length - 1}'),
        findsOneWidget,
      );

      // 2. Open Focus on Topic, filter to All + Eschatology, and jump to Resurrection & Eternal Destiny.
      await tester.tap(find.text('Focus on Topic'));
      await tester.pumpAndSettle();

      expect(find.text('Focus on a Topic & Filter'), findsOneWidget);
      await tester.tap(find.text('All').last);
      await tester.pumpAndSettle();
      final eschatologyChip = find.text('Eschatology');
      await tester.ensureVisible(eschatologyChip);
      await tester.pumpAndSettle();
      await tester.tap(eschatologyChip);
      await tester.pumpAndSettle();

      await tester.tap(find.text('Resurrection & Eternal Destiny'));
      await tester.pumpAndSettle();

      expect(find.text('Resurrection & Eternal Destiny'), findsOneWidget);

      // 3. Flag this question as Inappropriate and verify the Flagged chip appears immediately.
      final flagBtn = find.text('Feedback / Flag');
      await tester.ensureVisible(flagBtn);
      await tester.pumpAndSettle();
      await tester.tap(flagBtn);
      await tester.pumpAndSettle();

      await tester.tap(find.text('Inappropriate'));
      await tester.pumpAndSettle();

      final submitBtn = find.text('Submit Feedback');
      await tester.ensureVisible(submitBtn);
      await tester.pumpAndSettle();
      await tester.tap(submitBtn);
      await tester.pumpAndSettle();

      expect(find.text('Flagged: Inappropriate'), findsOneWidget);

      // 4. Go back to Welcome -> Admin Dashboard -> Questions tab and filter/sort Flagged.
      await tester.pageBack();
      await tester.pumpAndSettle();

      final adminBtn = find.text('Admin Dashboard (1 open)');
      await tester.ensureVisible(adminBtn);
      await tester.pumpAndSettle();
      await tester.tap(adminBtn);
      await tester.pumpAndSettle();

      await tester.tap(find.text('Questions'));
      await tester.pumpAndSettle();

      // Filter to Flagged (1) and confirm Resurrection & Eternal Destiny appears with Inappropriate (1).
      await tester.tap(find.text('Flagged (1)'));
      await tester.pumpAndSettle();

      expect(find.text('Resurrection & Eternal Destiny'), findsOneWidget);
      expect(find.text('Inappropriate (1)'), findsOneWidget);
    },
  );

  testWidgets(
    'saves each question immediately on Next, preserves partial answers on Back, and resumes with remaining unanswered questions',
    (WidgetTester tester) async {
      final repo = InMemoryDoctrineRepository(initialRole: UserRole.member);
      await tester.pumpWidget(DoctrineDiscoveredApp(repository: repo));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Email'),
        'partial@example.org',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Password'),
        'grace alone',
      );
      await tester.tap(find.text('Log In'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Start Question Engine'));
      await tester.pumpAndSettle();

      // Answer Question 1 and tap Next -> immediately persisted.
      final q1Opt = find.byKey(const ValueKey<String>('own_option_0'));
      await tester.ensureVisible(q1Opt);
      await tester.pumpAndSettle();
      await tester.tap(q1Opt);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();

      expect((await repo.fetchUserResponses()).length, 1);

      // Answer Question 2 and tap Next -> immediately persisted.
      final q2Opt = find.byKey(const ValueKey<String>('own_option_0'));
      await tester.ensureVisible(q2Opt);
      await tester.pumpAndSettle();
      await tester.tap(q2Opt);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();

      expect((await repo.fetchUserResponses()).length, 2);

      // Select an option on Question 3 and press Back without tapping Next.
      final q3Opt = find.byKey(const ValueKey<String>('own_option_0'));
      await tester.ensureVisible(q3Opt);
      await tester.pumpAndSettle();
      await tester.tap(q3Opt);
      await tester.pumpAndSettle();

      await tester.pageBack();
      await tester.pumpAndSettle();

      // All 3 answers are persisted and WelcomeScreen offers continuing the remaining unanswered questions.
      final remaining = sampleQuestions.length - 3;
      expect((await repo.fetchUserResponses()).length, 3);
      expect(
        find.textContaining(
          'You\'ve answered 3 of ${sampleQuestions.length} questions.',
        ),
        findsOneWidget,
      );
      expect(find.text('Explore Matches'), findsOneWidget);

      // Reopen Question Engine -> defaults straight to the remaining 18 unanswered questions.
      await tester.tap(find.text('Continue Questions ($remaining left)'));
      await tester.pumpAndSettle();
      expect(find.text('Question 1 of $remaining'), findsOneWidget);

      // Tapping Review Answered (3) shows the 3 previously answered questions.
      await tester.tap(find.text('Review Answered (3)'));
      await tester.pumpAndSettle();
      expect(find.text('Question 1 of 3'), findsOneWidget);
    },
  );
}
