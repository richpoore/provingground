import 'question.dart';
import 'user_profile.dart';

enum MatchKind {
  church(label: 'Church'),
  person(label: 'Person');

  const MatchKind({required this.label});

  final String label;
}

enum ChurchVerificationStatus {
  unverified(
    badgeLabel: 'Unverified',
    description:
        'Community-submitted church awaiting more affiliated members or staff verification.',
  ),
  communityVerified(
    badgeLabel: 'Community Verified',
    description:
        'Verified by multiple affiliated members attending this church.',
  ),
  claimed(
    badgeLabel: 'Claimed by Staff',
    description:
        'Official church profile claimed and maintained by church staff.',
  );

  const ChurchVerificationStatus({
    required this.badgeLabel,
    required this.description,
  });

  final String badgeLabel;
  final String description;

  static ChurchVerificationStatus fromDb(String? value) {
    return switch (value) {
      'claimed' => ChurchVerificationStatus.claimed,
      'community_verified' => ChurchVerificationStatus.communityVerified,
      _ => ChurchVerificationStatus.unverified,
    };
  }
}

enum AnswerSource {
  individual(
    badgeLabel: 'Member Profile',
    description: 'Answers provided directly by this person.',
  ),
  officialStaff(
    badgeLabel: 'Official Staff',
    description: 'Official doctrinal answers verified by church staff.',
  ),
  compiledMembers(
    badgeLabel: 'Compiled Members',
    description:
        'Positions compiled from affiliated members who attend this church.',
  );

  const AnswerSource({
    required this.badgeLabel,
    required this.description,
  });

  final String badgeLabel;
  final String description;
}

/// Structured contact and identity metadata specific to a church profile.
class ChurchDetails {
  const ChurchDetails({
    this.address = '',
    this.city = '',
    this.state = '',
    this.zipCode = '',
    this.denomination = '',
    this.phone = '',
    this.websiteUrl = '',
    this.googleBusinessUrl = '',
  });

  final String address;
  final String city;
  final String state;
  final String zipCode;
  final String denomination;
  final String phone;
  final String websiteUrl;
  final String googleBusinessUrl;

  String get cityStateZip {
    final cityState = city.isNotEmpty && state.isNotEmpty
        ? '$city, $state'
        : (city.isNotEmpty ? city : state);
    if (cityState.isNotEmpty && zipCode.isNotEmpty) {
      return '$cityState $zipCode';
    }
    return cityState.isNotEmpty ? cityState : zipCode;
  }

  /// Formatted in standard Address, City, State, ZIP order.
  String get formattedFullAddress {
    final parts = <String>[
      if (address.isNotEmpty) address,
      if (cityStateZip.isNotEmpty) cityStateZip,
    ];
    return parts.join('\n');
  }

  bool get hasAnyInfo =>
      address.isNotEmpty ||
      city.isNotEmpty ||
      state.isNotEmpty ||
      zipCode.isNotEmpty ||
      denomination.isNotEmpty ||
      phone.isNotEmpty ||
      websiteUrl.isNotEmpty ||
      googleBusinessUrl.isNotEmpty;
}

/// Optional profile details shared by an individual member.
/// [address], [zipCode], [city], [state], [phone], and [socialLinks] are only
/// populated when the member opted to make them public.
class PersonDetails {
  const PersonDetails({
    this.displayName = '',
    this.address = '',
    this.city = '',
    this.state = '',
    this.zipCode = '',
    this.denominationBackground = '',
    this.lookingFor = '',
    this.phone = '',
    this.socialLinks = const {},
  });

  final String displayName;
  final String address;
  final String city;
  final String state;
  final String zipCode;
  final String denominationBackground;
  final String lookingFor;
  final String phone;
  final Map<String, String> socialLinks;

  String get locationLabel {
    if (city.isNotEmpty && state.isNotEmpty) return '$city, $state';
    if (city.isNotEmpty) return city;
    return state;
  }

  String get formattedFullAddress {
    final cityStateZip = locationLabel.isNotEmpty && zipCode.isNotEmpty
        ? '$locationLabel $zipCode'
        : (locationLabel.isNotEmpty ? locationLabel : zipCode);
    final parts = <String>[
      if (address.isNotEmpty) address,
      if (cityStateZip.isNotEmpty) cityStateZip,
    ];
    return parts.join('\n');
  }

  bool get hasAnyInfo =>
      displayName.isNotEmpty ||
      address.isNotEmpty ||
      city.isNotEmpty ||
      state.isNotEmpty ||
      zipCode.isNotEmpty ||
      denominationBackground.isNotEmpty ||
      lookingFor.isNotEmpty ||
      phone.isNotEmpty ||
      socialLinks.values.any((v) => v.trim().isNotEmpty);
}

/// Unified profile representing either a Person or a Church that can be matched
/// against the current user's [QuestionResponse] map.
///
/// Churches may carry *both* [officialAnswerDistributions] (verified staff
/// answers) and [compiledAnswerDistributions] (member-compiled rollups).
class MatchProfile {
  const MatchProfile({
    required this.id,
    required this.name,
    required this.kind,
    required this.subtitle,
    required this.bio,
    required this.answerSource,
    required this.answerDistributions,
    this.officialAnswerDistributions = const {},
    this.compiledAnswerDistributions = const {},
    this.verificationStatus,
    this.churchDetails,
    this.personDetails,
    this.createdBy,
    this.claimedBy,
    this.parentChurchId,
    this.parentChurchName,
    this.parentChurchDetails,
    this.parentBio,
    this.allowCommunityCampuses = true,
    this.responses,
    this.precomputedYouMatchThem,
    this.precomputedRawYouMatchThem,
    this.affiliatedMemberCount,
  });

  /// Creates an individual user profile with full local [QuestionResponse]s
  /// (used for local testing / offline mode).
  factory MatchProfile.person({
    required String id,
    required String name,
    required String subtitle,
    required String bio,
    required Map<String, QuestionResponse> responses,
    PersonDetails? personDetails,
  }) {
    final distributions = <String, Map<int, double>>{
      for (final entry in responses.entries)
        entry.key: {entry.value.myAnswerIndex: 1.0},
    };
    return MatchProfile(
      id: id,
      name: name,
      kind: MatchKind.person,
      subtitle: subtitle,
      bio: bio,
      answerSource: AnswerSource.individual,
      answerDistributions: distributions,
      personDetails: personDetails,
      responses: responses,
    );
  }

  /// Creates an individual user profile from server-computed RPC data where
  /// the other user's private acceptable-answer preferences stay on the server.
  factory MatchProfile.fromServerPerson({
    required String id,
    required String name,
    required String subtitle,
    required String bio,
    required Map<String, int> publicAnswers,
    required double youMatchThem,
    required double rawYouMatchThem,
    PersonDetails? personDetails,
  }) {
    final distributions = <String, Map<int, double>>{
      for (final entry in publicAnswers.entries) entry.key: {entry.value: 1.0},
    };
    return MatchProfile(
      id: id,
      name: name,
      kind: MatchKind.person,
      subtitle: subtitle,
      bio: bio,
      answerSource: AnswerSource.individual,
      answerDistributions: distributions,
      personDetails: personDetails,
      precomputedYouMatchThem: youMatchThem,
      precomputedRawYouMatchThem: rawYouMatchThem,
    );
  }

  /// Creates a church profile supporting both official staff answers and
  /// compiled member rollups simultaneously.
  factory MatchProfile.church({
    required String id,
    required String name,
    required String subtitle,
    required String bio,
    required ChurchVerificationStatus verificationStatus,
    required int affiliatedMemberCount,
    ChurchDetails? churchDetails,
    String? createdBy,
    String? claimedBy,
    String? parentChurchId,
    String? parentChurchName,
    ChurchDetails? parentChurchDetails,
    String? parentBio,
    bool allowCommunityCampuses = true,
    Map<String, Map<int, double>> officialAnswerDistributions = const {},
    Map<String, Map<int, double>> compiledAnswerDistributions = const {},
  }) {
    final hasOfficial = officialAnswerDistributions.isNotEmpty;
    final primaryDist = hasOfficial
        ? officialAnswerDistributions
        : compiledAnswerDistributions;
    final source = hasOfficial
        ? AnswerSource.officialStaff
        : AnswerSource.compiledMembers;

    return MatchProfile(
      id: id,
      name: name,
      kind: MatchKind.church,
      subtitle: subtitle,
      bio: bio,
      answerSource: source,
      answerDistributions: primaryDist,
      officialAnswerDistributions: officialAnswerDistributions,
      compiledAnswerDistributions: compiledAnswerDistributions,
      verificationStatus: verificationStatus,
      churchDetails: churchDetails,
      createdBy: createdBy,
      claimedBy: claimedBy,
      parentChurchId: parentChurchId,
      parentChurchName: parentChurchName,
      parentChurchDetails: parentChurchDetails,
      parentBio: parentBio,
      allowCommunityCampuses: allowCommunityCampuses,
      affiliatedMemberCount: affiliatedMemberCount,
    );
  }

  /// Creates a profile where each question has a single chosen answer (100%
  /// share)—used for official church staff profiles (or one-way profiles).
  factory MatchProfile.fromSingleAnswers({
    required String id,
    required String name,
    required MatchKind kind,
    required String subtitle,
    required String bio,
    required AnswerSource answerSource,
    required Map<String, int> answers,
    ChurchDetails? churchDetails,
    String? createdBy,
    String? claimedBy,
    String? parentChurchId,
    bool allowCommunityCampuses = true,
  }) {
    final distributions = <String, Map<int, double>>{
      for (final entry in answers.entries) entry.key: {entry.value: 1.0},
    };
    return MatchProfile(
      id: id,
      name: name,
      kind: kind,
      subtitle: subtitle,
      bio: bio,
      answerSource: answerSource,
      answerDistributions: distributions,
      officialAnswerDistributions:
          kind == MatchKind.church && answerSource == AnswerSource.officialStaff
              ? distributions
              : const {},
      verificationStatus: kind == MatchKind.church
          ? (answerSource == AnswerSource.officialStaff
                ? ChurchVerificationStatus.claimed
                : ChurchVerificationStatus.unverified)
          : null,
      churchDetails: churchDetails,
      createdBy: createdBy,
      claimedBy: claimedBy,
      parentChurchId: parentChurchId,
      allowCommunityCampuses: allowCommunityCampuses,
      affiliatedMemberCount: kind == MatchKind.church ? 0 : null,
    );
  }

  /// Creates a church profile by compiling answer distributions across a list
  /// of affiliated members' answer maps (questionId -> chosenOptionIndex).
  factory MatchProfile.compiledFromMembers({
    required String id,
    required String name,
    required String subtitle,
    required String bio,
    required List<Map<String, int>> memberAnswers,
    ChurchDetails? churchDetails,
    String? createdBy,
  }) {
    final countsByQuestion = <String, Map<int, int>>{};
    final totalsByQuestion = <String, int>{};

    for (final answers in memberAnswers) {
      answers.forEach((questionId, optionIndex) {
        final optionCounts = countsByQuestion.putIfAbsent(
          questionId,
          () => <int, int>{},
        );
        optionCounts[optionIndex] = (optionCounts[optionIndex] ?? 0) + 1;
        totalsByQuestion[questionId] = (totalsByQuestion[questionId] ?? 0) + 1;
      });
    }

    final distributions = <String, Map<int, double>>{};
    countsByQuestion.forEach((questionId, optionCounts) {
      final total = totalsByQuestion[questionId] ?? 1;
      distributions[questionId] = {
        for (final entry in optionCounts.entries) entry.key: entry.value / total,
      };
    });

    final memberCount = memberAnswers.length;
    return MatchProfile(
      id: id,
      name: name,
      kind: MatchKind.church,
      subtitle: subtitle,
      bio: bio,
      answerSource: AnswerSource.compiledMembers,
      answerDistributions: distributions,
      compiledAnswerDistributions: distributions,
      verificationStatus: memberCount >= 3
          ? ChurchVerificationStatus.communityVerified
          : ChurchVerificationStatus.unverified,
      churchDetails: churchDetails,
      createdBy: createdBy,
      affiliatedMemberCount: memberCount,
    );
  }

  final String id;
  final String name;
  final MatchKind kind;
  final String subtitle;
  final String bio;
  final AnswerSource answerSource;

  /// Primary distribution used for default scoring & topic breakdown.
  final Map<String, Map<int, double>> answerDistributions;

  /// Official church staff answer distributions (when claimed and answered).
  final Map<String, Map<int, double>> officialAnswerDistributions;

  /// Member-compiled answer distributions (from affiliated users).
  final Map<String, Map<int, double>> compiledAnswerDistributions;

  /// Verification badge for churches (`null` for people).
  final ChurchVerificationStatus? verificationStatus;

  /// Structured church contact & denomination info (`null` for people).
  final ChurchDetails? churchDetails;

  /// Optional profile details for an individual member (`null` for churches).
  final PersonDetails? personDetails;

  /// User ID of the user who added this church (if community-added).
  final String? createdBy;

  /// User ID of the church staff member who claimed this church.
  final String? claimedBy;

  /// Optional parent church ID when this church represents a campus of a
  /// multi-campus church. `null` for standalone and parent churches.
  final String? parentChurchId;

  /// Resolved display name of the parent church (populated via
  /// [withInheritedParent]).
  final String? parentChurchName;

  /// Resolved parent church details used as fallbacks for shared attributes
  /// (website, denomination, phone) while location fields remain independent.
  final ChurchDetails? parentChurchDetails;

  /// Resolved parent church bio used as fallback when this campus leaves its
  /// own bio blank.
  final String? parentBio;

  /// Whether community members are allowed to add campuses under this parent
  /// church. Claimed parent church staff or admins can turn this off once all
  /// real campuses have been added.
  final bool allowCommunityCampuses;

  /// Full preferences for local two-way matching (tests / offline mode).
  final Map<String, QuestionResponse>? responses;

  /// Server-computed reverse directional score ("how well you match them")
  /// returned by the privacy-safe Supabase RPC.
  final double? precomputedYouMatchThem;
  final double? precomputedRawYouMatchThem;

  /// Number of affiliated members for churches.
  final int? affiliatedMemberCount;

  bool get hasOfficialAnswers => officialAnswerDistributions.isNotEmpty;
  bool get hasCompiledAnswers => compiledAnswerDistributions.isNotEmpty;
  bool get isCampus => kind == MatchKind.church && parentChurchId != null;

  /// Shared attributes (website, denomination, phone) fall back to the parent
  /// church when left blank on a campus, while location fields (address, city,
  /// state, zipCode, googleBusinessUrl) always stay independent per campus.
  ChurchDetails get effectiveChurchDetails {
    final own = churchDetails ?? const ChurchDetails();
    final parent = parentChurchDetails;
    if (!isCampus || parent == null) return own;
    return ChurchDetails(
      address: own.address,
      city: own.city,
      state: own.state,
      zipCode: own.zipCode,
      googleBusinessUrl: own.googleBusinessUrl,
      denomination: own.denomination.isNotEmpty
          ? own.denomination
          : parent.denomination,
      phone: own.phone.isNotEmpty ? own.phone : parent.phone,
      websiteUrl: own.websiteUrl.isNotEmpty
          ? own.websiteUrl
          : parent.websiteUrl,
    );
  }

  /// Campus bio if set, otherwise falls back to the parent church's bio.
  String get effectiveBio =>
      bio.isNotEmpty ? bio : (isCampus ? (parentBio ?? '') : '');

  bool get isWebsiteInherited =>
      isCampus &&
      (churchDetails?.websiteUrl.isEmpty ?? true) &&
      (parentChurchDetails?.websiteUrl.isNotEmpty ?? false);

  bool get isDenominationInherited =>
      isCampus &&
      (churchDetails?.denomination.isEmpty ?? true) &&
      (parentChurchDetails?.denomination.isNotEmpty ?? false);

  bool get isPhoneInherited =>
      isCampus &&
      (churchDetails?.phone.isEmpty ?? true) &&
      (parentChurchDetails?.phone.isNotEmpty ?? false);

  bool get isBioInherited =>
      isCampus && bio.isEmpty && (parentBio?.isNotEmpty ?? false);

  /// Returns whether [user] can toggle [allowCommunityCampuses] on this
  /// top-level church (Admins or the claimed parent church's staff).
  bool canManageCampusSetting(UserProfile? user) {
    if (kind != MatchKind.church || isCampus || user == null) return false;
    if (user.role.isAdmin) return true;
    return claimedBy != null && claimedBy == user.id;
  }

  /// Returns whether [user] is allowed to add a new campus under this
  /// top-level church.
  bool canAddCampusBy(UserProfile? user) {
    if (kind != MatchKind.church || isCampus || user == null) return false;
    if (allowCommunityCampuses) return true;
    return canManageCampusSetting(user);
  }

  /// Matches the PostgreSQL `churches_update_authorized` RLS policy:
  /// Admins, claimed staff (including parent church staff for a campus),
  /// or the church's creator while unverified.
  bool canBeEditedBy(UserProfile? user, {MatchProfile? parentChurch}) {
    if (kind != MatchKind.church || user == null) return false;
    if (user.role.isAdmin) return true;
    if (claimedBy != null && claimedBy == user.id) return true;
    if (parentChurch != null &&
        parentChurch.claimedBy != null &&
        parentChurch.claimedBy == user.id) {
      return true;
    }
    if (createdBy != null &&
        createdBy == user.id &&
        verificationStatus == ChurchVerificationStatus.unverified) {
      return true;
    }
    return false;
  }

  /// Applies official doctrinal answers (and claimed verification status) from
  /// [parent] onto this campus when the campus does not have its own official
  /// staff answers.
  MatchProfile withInheritedParent(MatchProfile parent) {
    if (!isCampus) return this;
    final inheritedOfficial = officialAnswerDistributions.isNotEmpty
        ? officialAnswerDistributions
        : parent.officialAnswerDistributions;
    final effectiveStatus =
        verificationStatus == ChurchVerificationStatus.claimed ||
            parent.verificationStatus == ChurchVerificationStatus.claimed
        ? ChurchVerificationStatus.claimed
        : (verificationStatus ?? ChurchVerificationStatus.unverified);

    final inheritedDenom = (churchDetails?.denomination.isNotEmpty ?? false)
        ? churchDetails!.denomination
        : (parent.churchDetails?.denomination ?? '');
    final location = churchDetails?.city.isNotEmpty == true &&
            churchDetails?.state.isNotEmpty == true
        ? '${churchDetails!.city}, ${churchDetails!.state}'
        : (churchDetails?.city.isNotEmpty == true
              ? churchDetails!.city
              : (churchDetails?.state ?? ''));
    final effectiveSubtitle = [
      if (location.isNotEmpty) location,
      if (inheritedDenom.isNotEmpty) inheritedDenom,
    ].join(' · ');

    return MatchProfile.church(
      id: id,
      name: name,
      subtitle: effectiveSubtitle.isNotEmpty ? effectiveSubtitle : subtitle,
      bio: bio,
      verificationStatus: effectiveStatus,
      affiliatedMemberCount: affiliatedMemberCount ?? 0,
      churchDetails: churchDetails,
      createdBy: createdBy,
      claimedBy: claimedBy,
      parentChurchId: parentChurchId,
      parentChurchName: parent.name,
      parentChurchDetails: parent.churchDetails,
      parentBio: parent.bio,
      allowCommunityCampuses: allowCommunityCampuses,
      officialAnswerDistributions: inheritedOfficial,
      compiledAnswerDistributions: compiledAnswerDistributions,
    );
  }

  String get sourceLabel {
    if (kind == MatchKind.church) {
      if (hasOfficialAnswers && hasCompiledAnswers) {
        final count = affiliatedMemberCount ?? 0;
        return 'Official + $count ${count == 1 ? 'member' : 'members'}';
      }
      if (hasOfficialAnswers) {
        return AnswerSource.officialStaff.badgeLabel;
      }
      final count = affiliatedMemberCount ?? 0;
      return 'Compiled · $count ${count == 1 ? 'member' : 'members'}';
    }
    return answerSource.badgeLabel;
  }
}
