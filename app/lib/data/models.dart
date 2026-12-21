// Plain data classes mirroring the FastAPI schemas (backend/app/schemas).

typedef Json = Map<String, dynamic>;

class Stats {
  const Stats({
    required this.xpTotal,
    required this.gems,
    required this.hearts,
    required this.maxHearts,
    required this.streak,
    required this.practicedToday,
  });

  final int xpTotal;
  final int gems;
  final int hearts;
  final int maxHearts;
  final int streak;
  final bool practicedToday;

  factory Stats.fromJson(Json j) => Stats(
    xpTotal: j['xp_total'] as int,
    gems: j['gems'] as int,
    hearts: j['hearts'] as int,
    maxHearts: j['max_hearts'] as int,
    streak: j['streak'] as int,
    practicedToday: j['practiced_today'] as bool,
  );
}

class AppUser {
  const AppUser({
    required this.id,
    required this.email,
    required this.name,
    required this.avatarColor,
  });

  final int id;
  final String email;
  final String name;
  final String avatarColor;

  factory AppUser.fromJson(Json j) => AppUser(
    id: j['id'] as int,
    email: j['email'] as String,
    name: j['name'] as String,
    avatarColor: j['avatar_color'] as String,
  );
}

class Me {
  const Me({
    required this.user,
    required this.stats,
    required this.dailyGoalMin,
  });

  final AppUser user;
  final Stats stats;
  final int dailyGoalMin;

  Me copyWith({Stats? stats}) =>
      Me(user: user, stats: stats ?? this.stats, dailyGoalMin: dailyGoalMin);

  factory Me.fromJson(Json j) => Me(
    user: AppUser.fromJson(j['user'] as Json),
    stats: Stats.fromJson(j['stats'] as Json),
    dailyGoalMin: j['daily_goal_min'] as int,
  );
}

enum NodeStatus { locked, current, completed }

class LessonNode {
  const LessonNode({
    required this.id,
    required this.order,
    required this.kind,
    required this.title,
    required this.xpReward,
    required this.status,
    this.sessions = 1,
    this.sessionsDone = 0,
  });

  final int id;
  final int order;
  final String kind; // lesson | practice | chest | review
  final String title;
  final int xpReward;
  final NodeStatus status;

  /// Plays needed to complete the node ("Session 1 of 4"), and plays done.
  final int sessions;
  final int sessionsDone;

  factory LessonNode.fromJson(Json j) => LessonNode(
    id: j['id'] as int,
    order: j['order'] as int,
    kind: j['kind'] as String,
    title: j['title'] as String,
    xpReward: j['xp_reward'] as int,
    status: NodeStatus.values.byName(j['status'] as String),
    sessions: j['sessions'] as int? ?? 1,
    sessionsDone: j['sessions_done'] as int? ?? 0,
  );
}

class GuideItem {
  const GuideItem({required this.tibetan, required this.english, this.wylie});

  final String tibetan;
  final String english;
  final String? wylie;

  factory GuideItem.fromJson(Json j) => GuideItem(
    tibetan: j['tibetan'] as String,
    english: j['english'] as String,
    wylie: j['wylie'] as String?,
  );
}

class GuideSection {
  const GuideSection({required this.title, required this.items});

  final String title;
  final List<GuideItem> items;

  factory GuideSection.fromJson(Json j) => GuideSection(
    title: j['title'] as String,
    items: (j['items'] as List)
        .map((e) => GuideItem.fromJson(e as Json))
        .toList(),
  );
}

class CourseUnit {
  const CourseUnit({
    required this.id,
    required this.order,
    required this.title,
    required this.color,
    required this.characterKey,
    required this.guidebook,
    required this.lessons,
  });

  final int id;
  final int order;
  final String title;
  final String color;
  final String characterKey;
  final List<GuideSection> guidebook;
  final List<LessonNode> lessons;

  factory CourseUnit.fromJson(Json j) => CourseUnit(
    id: j['id'] as int,
    order: j['order'] as int,
    title: j['title'] as String,
    color: j['color'] as String,
    characterKey: j['character_key'] as String,
    guidebook: (j['guidebook'] as List)
        .map((e) => GuideSection.fromJson(e as Json))
        .toList(),
    lessons: (j['lessons'] as List)
        .map((e) => LessonNode.fromJson(e as Json))
        .toList(),
  );
}

class CourseSection {
  const CourseSection({
    required this.id,
    required this.order,
    required this.title,
    required this.description,
    required this.locked,
    required this.units,
  });

  final int id;
  final int order;
  final String title;
  final String description;
  final bool locked;
  final List<CourseUnit> units;

  bool get hasContent => units.any((u) => u.lessons.isNotEmpty);

  factory CourseSection.fromJson(Json j) => CourseSection(
    id: j['id'] as int,
    order: j['order'] as int,
    title: j['title'] as String,
    description: j['description'] as String,
    locked: j['locked'] as bool,
    units: (j['units'] as List)
        .map((e) => CourseUnit.fromJson(e as Json))
        .toList(),
  );
}

class Course {
  const Course({required this.sections, required this.currentLessonId});

  final List<CourseSection> sections;
  final int? currentLessonId;

  factory Course.fromJson(Json j) => Course(
    sections: (j['sections'] as List)
        .map((e) => CourseSection.fromJson(e as Json))
        .toList(),
    currentLessonId: j['current_lesson_id'] as int?,
  );
}

class Exercise {
  const Exercise({
    required this.id,
    required this.type,
    required this.prompt,
    required this.payload,
  });

  final int id;
  // select_meaning | select_tibetan | translate | select_image | listen_tap |
  // translate_tap | translate_to_bo | select_translation | fill_blank |
  // match | listen_match | letter_match | listen_select
  final String type;
  final String prompt;
  final Json payload;

  factory Exercise.fromJson(Json j) => Exercise(
    id: j['id'] as int,
    type: j['type'] as String,
    prompt: j['prompt'] as String,
    payload: (j['payload'] as Map).cast<String, dynamic>(),
  );

  /// Human readable correct answer, shown in the "Correct answer" banner.
  String get solutionText {
    // A filled-in blank reads best as the whole sentence.
    if (type == 'fill_blank' && payload['sentence'] != null) {
      return payload['sentence'] as String;
    }
    final answer = payload['answer'];
    if (answer is List) {
      return solutionIsTibetan ? answer.join() : answer.join(' ');
    }
    return answer.toString();
  }

  /// English meaning shown under the praise after a correct answer
  /// (only exercises whose answer is Tibetan the learner heard).
  String? get meaningText =>
      type == 'listen_tap' ? payload['english'] as String? : null;

  bool get solutionIsTibetan =>
      type == 'select_tibetan' ||
      type == 'select_translation' ||
      type == 'fill_blank' ||
      type == 'listen_tap' ||
      type == 'translate_to_bo' ||
      (type == 'translate' && payload['direction'] == 'en_bo');
}

class LessonDetail {
  const LessonDetail({
    required this.id,
    required this.kind,
    required this.title,
    required this.xpReward,
    required this.unitTitle,
    required this.characterKey,
    required this.exercises,
  });

  final int id;
  final String kind;
  final String title;
  final int xpReward;
  final String unitTitle;
  final String characterKey;
  final List<Exercise> exercises;

  factory LessonDetail.fromJson(Json j) => LessonDetail(
    id: j['id'] as int,
    kind: j['kind'] as String,
    title: j['title'] as String,
    xpReward: j['xp_reward'] as int,
    unitTitle: j['unit_title'] as String,
    characterKey: j['character_key'] as String,
    exercises: (j['exercises'] as List)
        .map((e) => Exercise.fromJson(e as Json))
        .toList(),
  );
}

class Reward {
  const Reward({
    required this.xpEarned,
    required this.gemsEarned,
    required this.stats,
  });

  final int xpEarned;
  final int gemsEarned;
  final Stats stats;

  factory Reward.fromJson(Json j) => Reward(
    xpEarned: j['xp_earned'] as int,
    gemsEarned: j['gems_earned'] as int,
    stats: Stats.fromJson(j['stats'] as Json),
  );
}

class Letter {
  const Letter({
    required this.id,
    required this.char,
    required this.wylie,
    required this.category,
    required this.strength,
    required this.audio,
  });

  final int id;
  final String char;
  final String wylie;
  final String category; // consonant | vowel
  final double strength;
  final String audio; // recording, for Media.audio, e.g. letters/ka

  factory Letter.fromJson(Json j) => Letter(
    id: j['id'] as int,
    char: j['char'] as String,
    wylie: j['wylie'] as String,
    category: j['category'] as String,
    strength: (j['strength'] as num).toDouble(),
    audio: j['audio'] as String,
  );
}

class Session {
  const Session({
    required this.title,
    required this.exercises,
    this.maxMistakes,
  });

  final String title;
  final List<Exercise> exercises;

  /// Tests only (jump ahead): the session fails at this many mistakes and
  /// missed questions are not re-asked.
  final int? maxMistakes;

  factory Session.fromJson(Json j) => Session(
    title: j['title'] as String,
    exercises: (j['exercises'] as List)
        .map((e) => Exercise.fromJson(e as Json))
        .toList(),
    maxMistakes: j['max_mistakes'] as int?,
  );
}

class JumpResult {
  const JumpResult({
    required this.passed,
    required this.xpEarned,
    required this.stats,
  });

  final bool passed;
  final int xpEarned;
  final Stats stats;

  factory JumpResult.fromJson(Json j) => JumpResult(
    passed: j['passed'] as bool,
    xpEarned: j['xp_earned'] as int,
    stats: Stats.fromJson(j['stats'] as Json),
  );
}

class Word {
  const Word({
    required this.tibetan,
    required this.wylie,
    required this.english,
    required this.unitTitle,
  });

  final String tibetan;
  final String wylie;
  final String english;
  final String unitTitle;

  factory Word.fromJson(Json j) => Word(
    tibetan: j['tibetan'] as String,
    wylie: j['wylie'] as String,
    english: j['english'] as String,
    unitTitle: j['unit_title'] as String,
  );
}

class LeaderboardEntry {
  const LeaderboardEntry({
    required this.rank,
    required this.userId,
    required this.name,
    required this.avatarColor,
    required this.xp,
    required this.isMe,
  });

  final int rank;
  final int userId;
  final String name;
  final String avatarColor;
  final int xp;
  final bool isMe;

  factory LeaderboardEntry.fromJson(Json j) => LeaderboardEntry(
    rank: j['rank'] as int,
    userId: j['user_id'] as int,
    name: j['name'] as String,
    avatarColor: j['avatar_color'] as String,
    xp: j['xp'] as int,
    isMe: j['is_me'] as bool,
  );
}

class Leaderboard {
  const Leaderboard({
    required this.locked,
    required this.lessonsNeeded,
    required this.tier,
    required this.tierName,
    required this.tiers,
    required this.daysLeft,
    required this.promotionCount,
    required this.demotionCount,
    required this.entries,
  });

  final bool locked;
  final int lessonsNeeded;
  final int tier;
  final String tierName;
  final List<String> tiers;
  final int daysLeft;
  final int promotionCount;
  final int demotionCount;
  final List<LeaderboardEntry> entries;

  factory Leaderboard.fromJson(Json j) => Leaderboard(
    locked: j['locked'] as bool,
    lessonsNeeded: j['lessons_needed'] as int,
    tier: j['tier'] as int,
    tierName: j['tier_name'] as String,
    tiers: (j['tiers'] as List).cast<String>(),
    daysLeft: j['days_left'] as int,
    promotionCount: j['promotion_count'] as int,
    demotionCount: j['demotion_count'] as int,
    entries: (j['entries'] as List)
        .map((e) => LeaderboardEntry.fromJson(e as Json))
        .toList(),
  );
}

class OnboardingAnswers {
  String? source;
  String? motivation;
  int? proficiency;
  int? dailyGoalMin;
  bool notifications = false;

  Json toJson() => {
    'source': source,
    'motivation': motivation,
    'proficiency': proficiency ?? 0,
    'daily_goal_min': dailyGoalMin ?? 10,
    'notifications': notifications,
  };
}
