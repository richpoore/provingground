import '../models/question.dart';

/// Curated core questions spanning all 10 foundational doctrinal domains
/// (at least 2 core questions per pillar), mirroring the Supabase seed data.
const List<Question> sampleQuestions = [
  // 1. Theology Proper (Doctrine of God)
  Question(
    id: 'god_sovereignty',
    domain: DoctrinalDomain.theologyProper,
    topic: 'Divine Sovereignty & Providence',
    prompt:
        'How do God\'s sovereignty and human free will work together in history?',
    options: [
      AnswerOption(
        text:
            'God sovereignly ordains all that comes to pass while upholding real human moral responsibility.',
        weights: {
          TheologicalTradition.reformed: 4,
          TheologicalTradition.lutheran: 2,
        },
      ),
      AnswerOption(
        text:
            'God foreknows all free choices and providentially guides history without overriding human freedom.',
        weights: {
          TheologicalTradition.baptist: 3,
          TheologicalTradition.pentecostal: 3,
          TheologicalTradition.catholic: 2,
        },
      ),
      AnswerOption(
        text:
            'God\'s sovereign grace initiates and sustains all good, while humans genuinely cooperate or resist by His grace.',
        weights: {
          TheologicalTradition.catholic: 4,
          TheologicalTradition.lutheran: 3,
        },
      ),
    ],
  ),
  Question(
    id: 'trinity_character',
    domain: DoctrinalDomain.theologyProper,
    topic: 'Nature & Attributes of God',
    prompt:
        'Which emphasis best captures how you think about God\'s nature and attributes?',
    options: [
      AnswerOption(
        text:
            'God is unchanging, transcendent, and sovereign—every attribute flows from His eternal perfection and holiness.',
        weights: {
          TheologicalTradition.reformed: 4,
          TheologicalTradition.catholic: 3,
          TheologicalTradition.lutheran: 2,
        },
      ),
      AnswerOption(
        text:
            'God is deeply relational and active in real time, responding personally to prayer while remaining faithful to His promises.',
        weights: {
          TheologicalTradition.pentecostal: 4,
          TheologicalTradition.baptist: 3,
        },
      ),
      AnswerOption(
        text:
            'God reveals His heart most clearly through the mystery of the cross—both hidden in majesty and near in mercy.',
        weights: {
          TheologicalTradition.lutheran: 4,
          TheologicalTradition.catholic: 2,
          TheologicalTradition.reformed: 1,
        },
      ),
    ],
  ),

  // 2. Christology (Doctrine of Christ)
  Question(
    id: 'christ_atonement',
    domain: DoctrinalDomain.christology,
    topic: 'The Atonement of Christ',
    prompt:
        'Which understanding of Christ\'s death on the cross is most central to your faith?',
    options: [
      AnswerOption(
        text:
            'Penal substitution—Christ bore the righteous penalty for our sin in our place to satisfy God\'s justice.',
        weights: {
          TheologicalTradition.reformed: 4,
          TheologicalTradition.baptist: 4,
          TheologicalTradition.lutheran: 2,
        },
      ),
      AnswerOption(
        text:
            'Christus Victor and sacrifice—Christ triumphed over sin, death, and Satan while offering Himself to reconcile us to God.',
        weights: {
          TheologicalTradition.lutheran: 3,
          TheologicalTradition.pentecostal: 3,
          TheologicalTradition.catholic: 3,
        },
      ),
      AnswerOption(
        text:
            'Christ\'s redemptive sacrifice unites humanity back to God and is continually made present in the life and worship of the Church.',
        weights: {
          TheologicalTradition.catholic: 4,
          TheologicalTradition.lutheran: 2,
        },
      ),
    ],
  ),
  Question(
    id: 'christ_mediation',
    domain: DoctrinalDomain.christology,
    topic: 'Christ\'s Priesthood & Mediation',
    prompt: 'How do believers approach God through Jesus Christ as Mediator?',
    options: [
      AnswerOption(
        text:
            'Christ alone is our High Priest and sole Mediator; believers pray directly to God through Him without intermediaries.',
        weights: {
          TheologicalTradition.reformed: 4,
          TheologicalTradition.baptist: 4,
          TheologicalTradition.lutheran: 3,
          TheologicalTradition.pentecostal: 4,
        },
      ),
      AnswerOption(
        text:
            'Christ is the one Mediator, and within His Body we may also ask Mary and the saints in heaven to intercede with us.',
        weights: {
          TheologicalTradition.catholic: 4,
        },
      ),
      AnswerOption(
        text:
            'Christ is our sole Mediator, and the historic communion of saints encourages us as witnesses without being addressed in prayer.',
        weights: {
          TheologicalTradition.lutheran: 4,
          TheologicalTradition.reformed: 2,
        },
      ),
    ],
  ),

  // 3. Pneumatology (Doctrine of the Holy Spirit)
  Question(
    id: 'spiritual_gifts',
    domain: DoctrinalDomain.pneumatology,
    topic: 'The Holy Spirit',
    prompt:
        'How do you view spiritual gifts like prophecy, tongues, and healing today?',
    options: [
      AnswerOption(
        text: 'Actively practiced in regular church life and personal devotion today.',
        weights: {
          TheologicalTradition.pentecostal: 4,
        },
      ),
      AnswerOption(
        text:
            'God can still work miracles, though ordinary ministry centers on Word and sacraments.',
        weights: {
          TheologicalTradition.catholic: 2,
          TheologicalTradition.lutheran: 3,
          TheologicalTradition.baptist: 2,
        },
      ),
      AnswerOption(
        text:
            'Miraculous sign gifts served the apostolic era; the Spirit now works primarily through Scripture.',
        weights: {
          TheologicalTradition.reformed: 3,
          TheologicalTradition.baptist: 2,
        },
      ),
    ],
  ),
  Question(
    id: 'spirit_baptism',
    domain: DoctrinalDomain.pneumatology,
    topic: 'Baptism & Filling of the Spirit',
    prompt:
        'How does a believer receive the baptism and fullness of the Holy Spirit?',
    options: [
      AnswerOption(
        text:
            'Every believer is baptized in the Spirit at conversion and is continually filled as they walk in faith and obedience.',
        weights: {
          TheologicalTradition.reformed: 4,
          TheologicalTradition.baptist: 4,
          TheologicalTradition.lutheran: 3,
        },
      ),
      AnswerOption(
        text:
            'There is a distinct empowering baptism in the Holy Spirit after conversion, often accompanied by spiritual gifts such as tongues.',
        weights: {
          TheologicalTradition.pentecostal: 4,
        },
      ),
      AnswerOption(
        text:
            'The Spirit is received in baptism and strengthened through confirmation, Word, and the ongoing sacramental life of the Church.',
        weights: {
          TheologicalTradition.catholic: 4,
          TheologicalTradition.lutheran: 3,
        },
      ),
    ],
  ),

  // 4. Bibliology (Doctrine of Scripture)
  Question(
    id: 'authority',
    domain: DoctrinalDomain.bibliology,
    topic: 'Scripture & Authority',
    prompt:
        'How do you view the relationship between Scripture and Church tradition?',
    options: [
      AnswerOption(
        text:
            'Scripture alone is the final authority; historic confessions are helpful guides.',
        weights: {
          TheologicalTradition.reformed: 3,
          TheologicalTradition.lutheran: 3,
          TheologicalTradition.baptist: 2,
        },
      ),
      AnswerOption(
        text:
            'Scripture and Sacred Tradition work together under the teaching office of the Church.',
        weights: {
          TheologicalTradition.catholic: 4,
        },
      ),
      AnswerOption(
        text:
            'Scripture is our sole authority, read directly by each believer and local congregation.',
        weights: {
          TheologicalTradition.baptist: 3,
          TheologicalTradition.pentecostal: 3,
        },
      ),
    ],
  ),
  Question(
    id: 'scripture_inspiration',
    domain: DoctrinalDomain.bibliology,
    topic: 'Inspiration & Accuracy of Scripture',
    prompt: 'How do you understand the inspiration and accuracy of the Bible?',
    options: [
      AnswerOption(
        text:
            'Scripture is verbally inspired and completely inerrant in all that it affirms, including history and doctrine.',
        weights: {
          TheologicalTradition.reformed: 4,
          TheologicalTradition.baptist: 4,
          TheologicalTradition.lutheran: 3,
          TheologicalTradition.pentecostal: 3,
        },
      ),
      AnswerOption(
        text:
            'Scripture is inspired and completely trustworthy in teaching the truth necessary for salvation, read faithfully within the Church.',
        weights: {
          TheologicalTradition.catholic: 4,
          TheologicalTradition.lutheran: 2,
        },
      ),
      AnswerOption(
        text:
            'Scripture is divinely inspired and authoritative in faith and practice, interpreted primarily through its historical and literary genres.',
        weights: {
          TheologicalTradition.baptist: 2,
          TheologicalTradition.lutheran: 2,
          TheologicalTradition.catholic: 2,
        },
      ),
    ],
  ),

  // 5. Soteriology (Doctrine of Salvation)
  Question(
    id: 'justification',
    domain: DoctrinalDomain.soteriology,
    topic: 'Justification & Faith',
    prompt: 'How is a person declared righteous (justified) before God?',
    options: [
      AnswerOption(
        text:
            'By grace alone through faith alone—Christ\'s righteousness is credited to the believer, and good works follow as fruit.',
        weights: {
          TheologicalTradition.reformed: 4,
          TheologicalTradition.lutheran: 4,
          TheologicalTradition.baptist: 4,
          TheologicalTradition.pentecostal: 3,
        },
      ),
      AnswerOption(
        text:
            'By God\'s grace transforming the soul through faith working in love, baptism, and ongoing cooperation with grace.',
        weights: {
          TheologicalTradition.catholic: 4,
        },
      ),
      AnswerOption(
        text:
            'By personal repentance and faith in Christ, lived out through ongoing Spirit-empowered obedience and holiness.',
        weights: {
          TheologicalTradition.pentecostal: 4,
          TheologicalTradition.baptist: 3,
        },
      ),
    ],
  ),
  Question(
    id: 'assurance_perseverance',
    domain: DoctrinalDomain.soteriology,
    topic: 'Assurance & Perseverance',
    prompt: 'Can a genuinely saved Christian ever lose their salvation?',
    options: [
      AnswerOption(
        text:
            'No—all whom God truly regenerates will be kept by His power and persevere in faith to the end.',
        weights: {
          TheologicalTradition.reformed: 4,
          TheologicalTradition.baptist: 4,
        },
      ),
      AnswerOption(
        text:
            'Yes—while God\'s grace is steadfast, a believer can freely turn away from faith through persistent unbelief or unrepentant sin.',
        weights: {
          TheologicalTradition.pentecostal: 4,
          TheologicalTradition.catholic: 4,
          TheologicalTradition.lutheran: 3,
        },
      ),
      AnswerOption(
        text:
            'Believers can have real assurance in Christ\'s promises today, while taking Scripture\'s warnings seriously to abide in Him.',
        weights: {
          TheologicalTradition.lutheran: 4,
          TheologicalTradition.baptist: 2,
          TheologicalTradition.reformed: 2,
        },
      ),
    ],
  ),

  // 6. Ecclesiology (Doctrine of the Church)
  Question(
    id: 'baptism',
    domain: DoctrinalDomain.ecclesiology,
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
        text:
            'Infant or believer baptism as a covenant sign of God\'s promises.',
        weights: {
          TheologicalTradition.reformed: 4,
        },
      ),
      AnswerOption(
        text:
            'A sacrament through which God genuinely conveys grace to infants and adults alike.',
        weights: {
          TheologicalTradition.catholic: 3,
          TheologicalTradition.lutheran: 3,
        },
      ),
    ],
  ),
  Question(
    id: 'communion',
    domain: DoctrinalDomain.ecclesiology,
    topic: 'Communion',
    prompt:
        'How do you understand Christ\'s presence in Communion (the Lord\'s Supper)?',
    options: [
      AnswerOption(
        text: 'A meaningful memorial remembering Christ\'s sacrifice.',
        weights: {
          TheologicalTradition.baptist: 3,
          TheologicalTradition.pentecostal: 3,
        },
      ),
      AnswerOption(
        text:
            'Christ is truly spiritually present by the Holy Spirit to nourish believers.',
        weights: {
          TheologicalTradition.reformed: 4,
        },
      ),
      AnswerOption(
        text:
            'Christ is truly and physically present in, with, and under the bread and wine.',
        weights: {
          TheologicalTradition.lutheran: 4,
          TheologicalTradition.catholic: 3,
        },
      ),
    ],
  ),
  Question(
    id: 'worship',
    domain: DoctrinalDomain.ecclesiology,
    topic: 'Worship Style',
    prompt: 'What kind of Sunday worship environment feels most home-like to you?',
    options: [
      AnswerOption(
        text:
            'Structured historic liturgy with creeds, readings, and weekly Communion.',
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
        text:
            'Expressive, Spirit-led worship with contemporary music and active prayer.',
        weights: {
          TheologicalTradition.pentecostal: 4,
          TheologicalTradition.baptist: 1,
        },
      ),
    ],
  ),

  // 7. Angelology (Doctrine of Angels & Demons)
  Question(
    id: 'spiritual_warfare',
    domain: DoctrinalDomain.angelology,
    topic: 'Spiritual Warfare',
    prompt:
        'How should Christians understand and engage in spiritual warfare today?',
    options: [
      AnswerOption(
        text:
            'Primarily through the ordinary means of grace—Scripture, prayer, repentance, and faithful obedience—standing in Christ\'s finished victory.',
        weights: {
          TheologicalTradition.reformed: 4,
          TheologicalTradition.lutheran: 4,
          TheologicalTradition.baptist: 3,
        },
      ),
      AnswerOption(
        text:
            'Through active discernment, deliverance prayer, and exercising spiritual authority in Jesus\' name against demonic oppression.',
        weights: {
          TheologicalTradition.pentecostal: 4,
          TheologicalTradition.baptist: 2,
        },
      ),
      AnswerOption(
        text:
            'Through faithful prayer, the sacraments, and the historic pastoral authority of the Church against real spiritual evil.',
        weights: {
          TheologicalTradition.catholic: 4,
          TheologicalTradition.lutheran: 2,
        },
      ),
    ],
  ),
  Question(
    id: 'angels_and_demons',
    domain: DoctrinalDomain.angelology,
    topic: 'Angels & Demonic Influence',
    prompt:
        'How do you view the activity of angels and demons in the world today?',
    options: [
      AnswerOption(
        text:
            'Angels and demons are real created beings; believers cannot be possessed by demons, though we face real temptation and opposition.',
        weights: {
          TheologicalTradition.reformed: 4,
          TheologicalTradition.baptist: 4,
          TheologicalTradition.lutheran: 3,
        },
      ),
      AnswerOption(
        text:
            'Angels actively minister and demons actively oppress people today; believers must stay alert in the Spirit to discern both.',
        weights: {
          TheologicalTradition.pentecostal: 4,
          TheologicalTradition.baptist: 2,
        },
      ),
      AnswerOption(
        text:
            'Angels—including guardian angels—actively intercede and protect believers, while demonic influence is resisted through grace and the Church.',
        weights: {
          TheologicalTradition.catholic: 4,
          TheologicalTradition.lutheran: 2,
        },
      ),
    ],
  ),

  // 8. Anthropology (Doctrine of Man)
  Question(
    id: 'creation_humanity',
    domain: DoctrinalDomain.anthropology,
    topic: 'Creation & Image of God',
    prompt:
        'How do you understand the Genesis account of humanity\'s creation in the image of God?',
    options: [
      AnswerOption(
        text:
            'Adam and Eve were historic first parents directly created by God in a literal six-day creation.',
        weights: {
          TheologicalTradition.baptist: 3,
          TheologicalTradition.reformed: 3,
          TheologicalTradition.lutheran: 3,
          TheologicalTradition.pentecostal: 3,
        },
      ),
      AnswerOption(
        text:
            'Adam and Eve were historic first parents created in God\'s image, while the days of Genesis may represent longer epochs or a literary framework.',
        weights: {
          TheologicalTradition.reformed: 4,
          TheologicalTradition.baptist: 3,
          TheologicalTradition.catholic: 2,
        },
      ),
      AnswerOption(
        text:
            'God intentionally created humanity in His image with a spiritual soul, and evolutionary development is compatible with biblical faith.',
        weights: {
          TheologicalTradition.catholic: 4,
          TheologicalTradition.lutheran: 2,
        },
      ),
    ],
  ),
  Question(
    id: 'gender_and_calling',
    domain: DoctrinalDomain.anthropology,
    topic: 'Calling & Church Leadership',
    prompt:
        'How do you view the roles of men and women in church leadership and teaching?',
    options: [
      AnswerOption(
        text:
            'Complementarian—men and women are equal in worth, with the office of elder/pastor reserved for qualified men.',
        weights: {
          TheologicalTradition.reformed: 4,
          TheologicalTradition.baptist: 4,
          TheologicalTradition.lutheran: 3,
          TheologicalTradition.catholic: 4,
        },
      ),
      AnswerOption(
        text:
            'Egalitarian—men and women are called equally to all levels of church leadership, teaching, and pastoral ministry.',
        weights: {
          TheologicalTradition.pentecostal: 4,
          TheologicalTradition.baptist: 2,
        },
      ),
      AnswerOption(
        text:
            'Complementarian in senior pastoral/elder office, while actively encouraging women to teach, lead ministries, and serve as deacons.',
        weights: {
          TheologicalTradition.reformed: 3,
          TheologicalTradition.baptist: 3,
          TheologicalTradition.pentecostal: 2,
        },
      ),
    ],
  ),

  // 9. Hamartiology (Doctrine of Sin)
  Question(
    id: 'original_sin',
    domain: DoctrinalDomain.hamartiology,
    topic: 'Original Sin & Human Nature',
    prompt:
        'How deeply did Adam\'s fall affect human nature and our ability to choose God?',
    options: [
      AnswerOption(
        text:
            'Total inability—sin affects every part of us so deeply that no one can choose God unless He first regenerates their heart.',
        weights: {
          TheologicalTradition.reformed: 4,
          TheologicalTradition.lutheran: 4,
        },
      ),
      AnswerOption(
        text:
            'Real sin nature, yet God extends prevenient grace to all people, enabling them to freely respond to or reject the gospel.',
        weights: {
          TheologicalTradition.pentecostal: 4,
          TheologicalTradition.baptist: 3,
        },
      ),
      AnswerOption(
        text:
            'Wounded human nature—original sin weakens us and deprives us of original holiness, yet human free will remains able to cooperate with God\'s grace.',
        weights: {
          TheologicalTradition.catholic: 4,
          TheologicalTradition.baptist: 2,
        },
      ),
    ],
  ),
  Question(
    id: 'sanctification_and_sin',
    domain: DoctrinalDomain.hamartiology,
    topic: 'Ongoing Sin & Sanctification',
    prompt: 'How does a Christian experience victory over sin in this life?',
    options: [
      AnswerOption(
        text:
            'Gradual, lifelong growth in holiness—believers remain both justified and battling indwelling sin until Christ returns.',
        weights: {
          TheologicalTradition.reformed: 4,
          TheologicalTradition.lutheran: 4,
          TheologicalTradition.baptist: 3,
        },
      ),
      AnswerOption(
        text:
            'Progressive transformation by grace, sacraments, and repentance—purifying the believer to grow in charity and holiness.',
        weights: {
          TheologicalTradition.catholic: 4,
        },
      ),
      AnswerOption(
        text:
            'Empowering Spirit-filled victory—through surrender and the Spirit\'s power, believers can experience deep freedom from willful sin.',
        weights: {
          TheologicalTradition.pentecostal: 4,
          TheologicalTradition.baptist: 3,
        },
      ),
    ],
  ),

  // 10. Eschatology (Doctrine of Last Things)
  Question(
    id: 'millennium_return',
    domain: DoctrinalDomain.eschatology,
    topic: 'Christ\'s Return & the Millennium',
    prompt:
        'Which view of the Millennium and Christ\'s return aligns most closely with your understanding of Scripture?',
    options: [
      AnswerOption(
        text:
            'Amillennial—the Millennium symbolizes Christ\'s present reign between His first and second comings, followed by His final return and renewal of creation.',
        weights: {
          TheologicalTradition.reformed: 4,
          TheologicalTradition.lutheran: 4,
          TheologicalTradition.catholic: 4,
        },
      ),
      AnswerOption(
        text:
            'Premillennial—Christ will return visibly before a literal thousand-year reign on earth (whether after or before a tribulation period).',
        weights: {
          TheologicalTradition.baptist: 4,
          TheologicalTradition.pentecostal: 4,
        },
      ),
      AnswerOption(
        text:
            'Postmillennial—the gospel will steadily advance across the nations before Christ returns to consummate His kingdom.',
        weights: {
          TheologicalTradition.reformed: 3,
          TheologicalTradition.baptist: 2,
        },
      ),
    ],
  ),
  Question(
    id: 'eternal_destiny',
    domain: DoctrinalDomain.eschatology,
    topic: 'Resurrection & Eternal Destiny',
    prompt:
        'How do you view what happens after death and in the final judgment?',
    options: [
      AnswerOption(
        text:
            'Believers enter Christ\'s presence immediately at death, awaiting bodily resurrection and eternal life in the new heaven and new earth; the unrepentant face eternal conscious separation from God.',
        weights: {
          TheologicalTradition.reformed: 4,
          TheologicalTradition.baptist: 4,
          TheologicalTradition.lutheran: 4,
          TheologicalTradition.pentecostal: 4,
        },
      ),
      AnswerOption(
        text:
            'Believers enter heaven (with final purification in purgatory for those who die in grace yet imperfectly purified), awaiting bodily resurrection; the unrepentant face eternal separation.',
        weights: {
          TheologicalTradition.catholic: 4,
        },
      ),
      AnswerOption(
        text:
            'Believers receive eternal life in Christ at the resurrection, while the final judgment of the unrepentant results in ultimate destruction (conditional immortality).',
        weights: {
          TheologicalTradition.baptist: 2,
          TheologicalTradition.pentecostal: 2,
        },
      ),
    ],
  ),
];
