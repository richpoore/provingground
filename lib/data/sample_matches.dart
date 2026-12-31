import '../models/match_profile.dart';

/// Mock churches and people for Milestone 3.
/// Later, these can be fetched from a backend API and matched on the server.
final List<MatchProfile> sampleMatchProfiles = [
  // --- Churches ---
  MatchProfile.fromSingleAnswers(
    id: 'church_grace_covenant',
    name: 'Grace Covenant Church',
    kind: MatchKind.church,
    subtitle: 'Austin, TX · Reformed',
    bio:
        'A confessional Reformed congregation focused on expository preaching, historic hymns, and covenant community.',
    answerSource: AnswerSource.officialStaff,
    answers: const {
      'authority': 0,
      'baptism': 1,
      'communion': 1,
      'worship': 1,
      'spiritual_gifts': 2,
    },
  ),
  MatchProfile.fromSingleAnswers(
    id: 'church_st_augustine',
    name: 'St. Augustine Parish',
    kind: MatchKind.church,
    subtitle: 'Austin, TX · Catholic',
    bio:
        'Historic liturgical parish rooted in Scripture, Sacred Tradition, and weekly Eucharist.',
    answerSource: AnswerSource.officialStaff,
    answers: const {
      'authority': 1,
      'baptism': 2,
      'communion': 2,
      'worship': 0,
      'spiritual_gifts': 1,
    },
  ),
  MatchProfile.compiledFromMembers(
    id: 'church_new_hope',
    name: 'New Hope Community Fellowship',
    subtitle: 'Round Rock, TX · Non-Denominational',
    bio:
        'A welcoming local church with Bible-centered teaching, contemporary worship, and active neighborhood groups.',
    memberAnswers: const [
      // 4 affiliated members with slightly varied views (compiled into consensus)
      {
        'authority': 2,
        'baptism': 0,
        'communion': 0,
        'worship': 2,
        'spiritual_gifts': 0,
      },
      {
        'authority': 2,
        'baptism': 0,
        'communion': 0,
        'worship': 2,
        'spiritual_gifts': 1,
      },
      {
        'authority': 0,
        'baptism': 0,
        'communion': 0,
        'worship': 1,
        'spiritual_gifts': 1,
      },
      {
        'authority': 2,
        'baptism': 0,
        'communion': 0,
        'worship': 2,
        'spiritual_gifts': 0,
      },
    ],
  ),
  MatchProfile.compiledFromMembers(
    id: 'church_redeemer_lutheran',
    name: 'Redeemer Lutheran Church',
    subtitle: 'Cedar Park, TX · Lutheran',
    bio:
        'Word-and-sacrament congregation celebrating historic liturgy, Law & Gospel preaching, and community service.',
    memberAnswers: const [
      {
        'authority': 0,
        'baptism': 2,
        'communion': 2,
        'worship': 0,
        'spiritual_gifts': 1,
      },
      {
        'authority': 0,
        'baptism': 2,
        'communion': 2,
        'worship': 0,
        'spiritual_gifts': 1,
      },
      {
        'authority': 0,
        'baptism': 2,
        'communion': 2,
        'worship': 1,
        'spiritual_gifts': 2,
      },
    ],
  ),

  // --- People (open to theological matching & conversation) ---
  MatchProfile.fromSingleAnswers(
    id: 'person_hannah',
    name: 'Hannah M.',
    kind: MatchKind.person,
    subtitle: 'Austin, TX · Enjoys church history & coffee',
    bio:
        'Reading through Augustine and the Reformers this year. Always happy to compare notes and talk theology!',
    answerSource: AnswerSource.individual,
    answers: const {
      'authority': 0,
      'baptism': 1,
      'communion': 1,
      'worship': 1,
      'spiritual_gifts': 1,
    },
  ),
  MatchProfile.fromSingleAnswers(
    id: 'person_thomas',
    name: 'Thomas K.',
    kind: MatchKind.person,
    subtitle: 'San Antonio, TX · Liturgy & Patristics',
    bio:
        'Passionate about early church fathers, liturgical renewal, and charitable ecumenical dialogue.',
    answerSource: AnswerSource.individual,
    answers: const {
      'authority': 1,
      'baptism': 2,
      'communion': 2,
      'worship': 0,
      'spiritual_gifts': 1,
    },
  ),
  MatchProfile.fromSingleAnswers(
    id: 'person_caleb',
    name: 'Caleb R.',
    kind: MatchKind.person,
    subtitle: 'Round Rock, TX · Small group leader',
    bio:
        'Searching for a solid Bible-teaching church after relocating—open to connecting with folks nearby.',
    answerSource: AnswerSource.individual,
    answers: const {
      'authority': 2,
      'baptism': 0,
      'communion': 0,
      'worship': 1,
      'spiritual_gifts': 2,
    },
  ),
  MatchProfile.fromSingleAnswers(
    id: 'person_miriam',
    name: 'Miriam S.',
    kind: MatchKind.person,
    subtitle: 'Austin, TX · Worship & prayer ministry',
    bio:
        'Loves expressive worship, Scripture study, and meeting thoughtful believers from different backgrounds.',
    answerSource: AnswerSource.individual,
    answers: const {
      'authority': 2,
      'baptism': 0,
      'communion': 0,
      'worship': 2,
      'spiritual_gifts': 0,
    },
  ),
];
