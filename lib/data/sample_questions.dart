import '../models/question.dart';

/// Mock questions for Milestone 2.
/// Later, these can be fetched from a backend API without changing the UI.
const List<Question> sampleQuestions = [
  Question(
    id: 'authority',
    topic: 'Scripture & Authority',
    prompt: 'How do you view the relationship between Scripture and Church tradition?',
    options: [
      AnswerOption(
        text: 'Scripture alone is the final authority; historic confessions are helpful guides.',
        weights: {
          TheologicalTradition.reformed: 3,
          TheologicalTradition.lutheran: 3,
          TheologicalTradition.baptist: 2,
        },
      ),
      AnswerOption(
        text: 'Scripture and Sacred Tradition work together under the teaching office of the Church.',
        weights: {
          TheologicalTradition.catholic: 4,
        },
      ),
      AnswerOption(
        text: 'Scripture is our sole authority, read directly by each believer and local congregation.',
        weights: {
          TheologicalTradition.baptist: 3,
          TheologicalTradition.pentecostal: 3,
        },
      ),
    ],
  ),
  Question(
    id: 'baptism',
    topic: 'Baptism',
    prompt: 'Which view of baptism resonates most with you?',
    options: [
      AnswerOption(
        text: 'Believer\'s baptism—an outward profession of personal faith.',
        weights: {
          TheologicalTradition.baptist: 4,
          TheologicalTradition.pentecostal: 3,
        },
      ),
      AnswerOption(
        text: 'Infant or believer baptism as a covenant sign of God\'s promises.',
        weights: {
          TheologicalTradition.reformed: 4,
        },
      ),
      AnswerOption(
        text: 'A sacrament through which God genuinely conveys grace to infants and adults alike.',
        weights: {
          TheologicalTradition.catholic: 3,
          TheologicalTradition.lutheran: 3,
        },
      ),
    ],
  ),
  Question(
    id: 'communion',
    topic: 'Communion',
    prompt: 'How do you understand Christ\'s presence in Communion (the Lord\'s Supper)?',
    options: [
      AnswerOption(
        text: 'A meaningful memorial remembering Christ\'s sacrifice.',
        weights: {
          TheologicalTradition.baptist: 3,
          TheologicalTradition.pentecostal: 3,
        },
      ),
      AnswerOption(
        text: 'Christ is truly spiritually present by the Holy Spirit to nourish believers.',
        weights: {
          TheologicalTradition.reformed: 4,
        },
      ),
      AnswerOption(
        text: 'Christ is truly and physically present in, with, and under the bread and wine.',
        weights: {
          TheologicalTradition.lutheran: 4,
          TheologicalTradition.catholic: 3,
        },
      ),
    ],
  ),
  Question(
    id: 'worship',
    topic: 'Worship Style',
    prompt: 'What kind of Sunday worship environment feels most home-like to you?',
    options: [
      AnswerOption(
        text: 'Structured historic liturgy with creeds, readings, and weekly Communion.',
        weights: {
          TheologicalTradition.catholic: 3,
          TheologicalTradition.lutheran: 3,
        },
      ),
      AnswerOption(
        text: 'Reverent, sermon-centered service with classic hymns or psalms.',
        weights: {
          TheologicalTradition.reformed: 3,
          TheologicalTradition.baptist: 2,
        },
      ),
      AnswerOption(
        text: 'Expressive, Spirit-led worship with contemporary music and active prayer.',
        weights: {
          TheologicalTradition.pentecostal: 4,
          TheologicalTradition.baptist: 1,
        },
      ),
    ],
  ),
  Question(
    id: 'spiritual_gifts',
    topic: 'The Holy Spirit',
    prompt: 'How do you view spiritual gifts like prophecy, tongues, and healing today?',
    options: [
      AnswerOption(
        text: 'Actively practiced in regular church life and personal devotion today.',
        weights: {
          TheologicalTradition.pentecostal: 4,
        },
      ),
      AnswerOption(
        text: 'God can still work miracles, though ordinary ministry centers on Word and sacraments.',
        weights: {
          TheologicalTradition.catholic: 2,
          TheologicalTradition.lutheran: 3,
          TheologicalTradition.baptist: 2,
        },
      ),
      AnswerOption(
        text: 'Miraculous sign gifts served the apostolic era; the Spirit now works primarily through Scripture.',
        weights: {
          TheologicalTradition.reformed: 3,
          TheologicalTradition.baptist: 2,
        },
      ),
    ],
  ),
];
