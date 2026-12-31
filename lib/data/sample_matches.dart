import '../models/match_profile.dart';
import '../models/question.dart';

/// Mock churches and people for Milestone 4.
/// People include full two-way [QuestionResponse]s (their own acceptable
/// answers and importance weights) so directional vs. mutual scores can be
/// calculated realistically.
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

  // --- People (two-way preferences with varied openness & importance) ---
  MatchProfile.person(
    id: 'person_hannah',
    name: 'Hannah M.',
    subtitle: 'Austin, TX · Enjoys church history & coffee',
    bio:
        'Reading through Augustine and the Reformers this year. Strong convictions on Scripture & baptism, always glad to talk theology!',
    responses: const {
      'authority': QuestionResponse(
        myAnswerIndex: 0,
        importance: QuestionImportance.essential,
      ),
      'baptism': QuestionResponse(
        myAnswerIndex: 1,
        importance: QuestionImportance.very,
      ),
      'communion': QuestionResponse(
        myAnswerIndex: 1,
        acceptableAnswerIndices: {2},
        importance: QuestionImportance.very,
      ),
      'worship': QuestionResponse(
        myAnswerIndex: 1,
        acceptableAnswerIndices: {0},
        importance: QuestionImportance.somewhat,
      ),
      'spiritual_gifts': QuestionResponse(
        myAnswerIndex: 1,
        acceptableAnswerIndices: {2},
        importance: QuestionImportance.somewhat,
      ),
    },
  ),
  MatchProfile.person(
    id: 'person_thomas',
    name: 'Thomas K.',
    subtitle: 'San Antonio, TX · Liturgy & Patristics',
    bio:
        'Passionate about early church fathers, liturgical renewal, and charitable ecumenical dialogue.',
    responses: const {
      'authority': QuestionResponse(
        myAnswerIndex: 1,
        acceptableAnswerIndices: {0},
        importance: QuestionImportance.very,
      ),
      'baptism': QuestionResponse(
        myAnswerIndex: 2,
        acceptableAnswerIndices: {1},
        importance: QuestionImportance.very,
      ),
      'communion': QuestionResponse(
        myAnswerIndex: 2,
        acceptableAnswerIndices: {1},
        importance: QuestionImportance.essential,
      ),
      'worship': QuestionResponse(
        myAnswerIndex: 0,
        acceptableAnswerIndices: {1},
        importance: QuestionImportance.somewhat,
      ),
      'spiritual_gifts': QuestionResponse(
        myAnswerIndex: 1,
        acceptableAnswerIndices: {0, 2},
        importance: QuestionImportance.irrelevant,
      ),
    },
  ),
  MatchProfile.person(
    id: 'person_caleb',
    name: 'Caleb R.',
    subtitle: 'Round Rock, TX · Small group leader',
    bio:
        'Searching for a solid Bible-teaching church after relocating—open to connecting with folks nearby.',
    // Deliberately skips 'communion' to illustrate sparse shared-question overlap.
    responses: const {
      'authority': QuestionResponse(
        myAnswerIndex: 2,
        acceptableAnswerIndices: {0},
        importance: QuestionImportance.essential,
      ),
      'baptism': QuestionResponse(
        myAnswerIndex: 0,
        acceptableAnswerIndices: {1},
        importance: QuestionImportance.very,
      ),
      'worship': QuestionResponse(
        myAnswerIndex: 1,
        acceptableAnswerIndices: {2},
        importance: QuestionImportance.somewhat,
      ),
      'spiritual_gifts': QuestionResponse(
        myAnswerIndex: 2,
        acceptableAnswerIndices: {1},
        importance: QuestionImportance.somewhat,
      ),
    },
  ),
  MatchProfile.person(
    id: 'person_miriam',
    name: 'Miriam S.',
    subtitle: 'Austin, TX · Worship & prayer ministry',
    bio:
        'Loves expressive worship, Scripture study, and meeting thoughtful believers from different backgrounds.',
    responses: const {
      'authority': QuestionResponse(
        myAnswerIndex: 2,
        acceptableAnswerIndices: {0},
        importance: QuestionImportance.very,
      ),
      'baptism': QuestionResponse(
        myAnswerIndex: 0,
        acceptableAnswerIndices: {1, 2},
        importance: QuestionImportance.somewhat,
      ),
      'communion': QuestionResponse(
        myAnswerIndex: 0,
        acceptableAnswerIndices: {1},
        importance: QuestionImportance.somewhat,
      ),
      'worship': QuestionResponse(
        myAnswerIndex: 2,
        acceptableAnswerIndices: {1},
        importance: QuestionImportance.very,
      ),
      'spiritual_gifts': QuestionResponse(
        myAnswerIndex: 0,
        acceptableAnswerIndices: {1},
        importance: QuestionImportance.essential,
      ),
    },
  ),
];
