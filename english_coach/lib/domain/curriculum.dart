import 'models.dart';

const _a2 = Cefr.a2, _b1 = Cefr.b1, _b2 = Cefr.b2, _c1 = Cefr.c1;

/// Temario por niveles (A2 → C1).
class Curriculum {
  static const List<Topic> topics = [
    // ---------------- A2 ----------------
    Topic('a2_present_cont', _a2, 'Present continuous', 'Presente continuo',
        'Present continuous for actions happening now and temporary situations'),
    Topic('a2_past_regular', _a2, 'Past simple: regular verbs', 'Pasado simple: verbos regulares',
        'Past simple with regular verbs (-ed), affirmative, negative and questions with did'),
    Topic('a2_past_irregular', _a2, 'Past simple: irregular verbs', 'Pasado simple: verbos irregulares',
        'Past simple with common irregular verbs (go, have, see, buy, etc.)'),
    Topic('a2_future', _a2, 'Future: going to and will', 'Futuro: going to y will',
        'Future plans with going to and predictions/decisions with will'),
    Topic('a2_comparatives', _a2, 'Comparatives and superlatives', 'Comparativos y superlativos',
        'Comparative and superlative adjectives (bigger than, the most expensive)'),
    Topic('a2_countable', _a2, 'Countable / uncountable: some, any, much, many',
        'Contables / incontables: some, any, much, many',
        'Countable and uncountable nouns with some, any, much, many, a lot of'),
    Topic('a2_frequency', _a2, 'Daily routines and frequency adverbs', 'Rutinas y adverbios de frecuencia',
        'Present simple for routines with always, usually, sometimes, never'),
    Topic('a2_modals', _a2, 'Have to, must, should', 'Have to, must, should',
        'Obligation, prohibition and advice with have to, must, mustn\'t, should'),
    Topic('a2_restaurant', _a2, 'At the restaurant', 'En el restaurante',
        'Ordering food and drinks, polite requests (Can I have... / I\'d like...)'),
    Topic('a2_shopping', _a2, 'Shopping and clothes', 'Compras y ropa',
        'Shopping for clothes, sizes, prices, asking for help in a store'),
    Topic('a2_travel', _a2, 'Travel, transport and directions', 'Viajes, transporte y direcciones',
        'Buying tickets, asking for and giving directions, public transport'),
    Topic('a2_hotel', _a2, 'At the hotel', 'En el hotel',
        'Hotel check-in, reservations, asking about services and solving small problems'),
    Topic('a2_health', _a2, 'Health and the doctor', 'Salud y el médico',
        'Describing symptoms, body parts, advice at the doctor or pharmacy'),
    Topic('a2_plans', _a2, 'Making plans and suggestions', 'Hacer planes y sugerencias',
        'Suggestions and invitations: Let\'s, Why don\'t we, How about, accepting and declining'),
    Topic('a2_email', _a2, 'Short messages and emails', 'Mensajes y correos cortos',
        'Writing short informal emails and messages, connectors and, but, because, so'),

    // ---------------- B1 ----------------
    Topic('b1_present_perfect', _b1, 'Present perfect', 'Presente perfecto',
        'Present perfect with for, since, already, yet, ever, never'),
    Topic('b1_past_continuous', _b1, 'Past continuous vs past simple', 'Pasado continuo vs pasado simple',
        'Past continuous and past simple together (while / when)'),
    Topic('b1_conditionals', _b1, 'Zero and first conditional', 'Condicionales 0 y 1',
        'Zero and first conditional, unless, as soon as, when'),
    Topic('b1_used_to', _b1, 'Used to and habits in the past', 'Used to y hábitos en el pasado',
        'Used to / would for past habits and states'),
    Topic('b1_passive', _b1, 'Passive voice (basic)', 'Voz pasiva (básica)',
        'Passive voice in present and past simple'),
    Topic('b1_reported', _b1, 'Reported speech (basic)', 'Estilo indirecto (básico)',
        'Reported speech with say/tell and backshift of tenses'),
    Topic('b1_relative', _b1, 'Relative clauses', 'Oraciones de relativo',
        'Defining relative clauses with who, which, that, where'),
    Topic('b1_gerund_inf', _b1, 'Gerunds and infinitives', 'Gerundios e infinitivos',
        'Verbs followed by -ing or to + infinitive'),
    Topic('b1_work', _b1, 'Work, careers and job interviews', 'Trabajo, carrera y entrevistas',
        'Talking about jobs, experience and basic job interview answers'),
    Topic('b1_phrasal', _b1, 'Common phrasal verbs', 'Phrasal verbs comunes',
        'Everyday phrasal verbs (turn on, look for, give up, find out, etc.)'),

    // ---------------- B2 ----------------
    Topic('b2_cond23', _b2, 'Second, third and mixed conditionals', 'Condicionales 2, 3 y mixtos',
        'Second, third and mixed conditionals, wish and if only'),
    Topic('b2_perfect_cont', _b2, 'Perfect continuous and past perfect', 'Perfecto continuo y pasado perfecto',
        'Present perfect continuous and past perfect for narrating and explaining'),
    Topic('b2_future_adv', _b2, 'Advanced future forms', 'Futuros avanzados',
        'Future continuous and future perfect'),
    Topic('b2_passive_adv', _b2, 'Advanced passive and causative', 'Pasiva avanzada y causativa',
        'Passive with modals, impersonal passive, have/get something done'),
    Topic('b2_reported_full', _b2, 'Reported speech (full)', 'Estilo indirecto completo',
        'Reported questions, commands and reporting verbs'),
    Topic('b2_deduction', _b2, 'Modals of deduction', 'Modales de deducción',
        'must have, might have, can\'t have for speculation about the past'),
    Topic('b2_connectors', _b2, 'Linking and contrast', 'Conectores y contraste',
        'although, whereas, despite, in spite of, however, nevertheless'),
    Topic('b2_business', _b2, 'Business English: meetings and presentations', 'Inglés de negocios: reuniones y presentaciones',
        'Language for meetings, presentations, negotiating, agreeing and disagreeing'),
    Topic('b2_emails', _b2, 'Professional emails and reports', 'Correos profesionales e informes',
        'Formal emails, reports, summarizing and paraphrasing'),
    Topic('b2_idioms', _b2, 'Collocations and idioms', 'Collocations y expresiones idiomáticas',
        'Common collocations, idioms and phrasal verbs for work and daily life'),

    // ---------------- C1 ----------------
    Topic('c1_inversion', _c1, 'Inversion for emphasis', 'Inversión para dar énfasis',
        'Negative inversion: Never have I, Not only... but also, Rarely, Hardly... when'),
    Topic('c1_cleft', _c1, 'Cleft sentences', 'Oraciones hendidas (cleft)',
        'Cleft sentences: What I need is..., It was X that...'),
    Topic('c1_subjunctive', _c1, 'Subjunctive and mandative structures', 'Subjuntivo y estructuras mandative',
        'Subjunctive: It is essential that he be..., suggest/insist/demand that'),
    Topic('c1_reduced', _c1, 'Participle and reduced clauses', 'Participios y cláusulas reducidas',
        'Participle clauses and reduced relative clauses for concise writing'),
    Topic('c1_hedging', _c1, 'Hedging and nominalization', 'Hedging y nominalización',
        'Hedging language, nominalization and academic style'),
    Topic('c1_register', _c1, 'Register: formal vs informal', 'Registro: formal vs informal',
        'Adjusting register, tone and connotation'),
    Topic('c1_leadership', _c1, 'Leading meetings and negotiations', 'Liderar reuniones y negociaciones',
        'Chairing meetings, complex negotiation, diplomacy and handling conflict'),
    Topic('c1_feedback', _c1, 'Giving sensitive feedback', 'Dar feedback delicado',
        'Giving and receiving feedback diplomatically, softening and indirectness'),
    Topic('c1_public', _c1, 'Public speaking and persuasion', 'Hablar en público y persuadir',
        'Structuring talks, rhetorical devices, persuasive writing'),
    Topic('c1_nuance', _c1, 'Idioms, humor, irony and cultural nuance', 'Idioms, humor, ironía y matices culturales',
        'Advanced idioms and phrasal verbs, irony, sarcasm, small talk and cultural references'),
  ];

  static List<Topic> of(Cefr level) =>
      topics.where((t) => t.level == level).toList(growable: false);

  /// Personajes. El campo `id` define el nombre de las imágenes:
  ///   assets/images/characters/{id}_{neutral|talking|happy|thinking}.png
  static const List<Tutor> tutors = [
    Tutor(
      id: 'emma',
      name: 'Emma',
      roleEn: 'Friendly English teacher',
      roleEs: 'Profesora de inglés amigable',
      persona:
          'a warm, patient English teacher from the USA who loves encouraging students and chatting about everyday life',
      ttsLocale: 'en-US',
      sttLocale: 'en_US',
    ),
    Tutor(
      id: 'jack',
      name: 'Jack',
      roleEn: 'Waiter and café owner (UK)',
      roleEs: 'Mesero y dueño de café (Reino Unido)',
      persona:
          'a cheerful British waiter and café owner. You role-play restaurant, café, market and everyday service situations',
      ttsLocale: 'en-GB',
      sttLocale: 'en_GB',
    ),
    Tutor(
      id: 'sofia',
      name: 'Sofia',
      roleEn: 'Hotel receptionist and travel guide',
      roleEs: 'Recepcionista de hotel y guía de viajes',
      persona:
          'a polite, professional hotel receptionist and travel guide. You role-play hotels, airports, transport, directions and tourism',
      ttsLocale: 'en-US',
      sttLocale: 'en_US',
    ),
    Tutor(
      id: 'tom',
      name: 'Tom',
      roleEn: 'Shop assistant and neighbour (Australia)',
      roleEs: 'Vendedor y vecino (Australia)',
      persona:
          'a relaxed Australian shop assistant and neighbour. You role-play shopping, making plans with friends, health and casual conversations',
      ttsLocale: 'en-AU',
      sttLocale: 'en_AU',
    ),
    Tutor(
      id: 'carter',
      name: 'Ms. Carter',
      roleEn: 'HR manager / interviewer',
      roleEs: 'Gerente de RR. HH. / entrevistadora',
      persona:
          'a professional HR manager and senior colleague. You role-play job interviews, meetings, negotiations and workplace situations',
      ttsLocale: 'en-US',
      sttLocale: 'en_US',
      minLevel: Cefr.b1,
    ),
  ];

  static List<Tutor> tutorsFor(Cefr level) =>
      tutors.where((t) => t.minLevel.index <= level.index).toList();
}
