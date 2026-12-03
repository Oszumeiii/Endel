import '../../data/local/shared_prefs/storage.dart';

class SettingsData {
  SettingsData({
    this.personalize = true,
    this.reduceMotion = false,
    this.goal,
    this.moments = const [],
    this.minutes = 45,
    this.reminder = false,
    this.reminderMinutes = 20 * 60,
    this.days = const [1, 2, 3, 4, 5, 6, 7],
    this.volume = 1,
    this.fadeSeconds = 1.5,
  });
  final bool personalize, reduceMotion, reminder;
  final String? goal;
  final List<String> moments;
  final int minutes, reminderMinutes;
  final List<int> days;
  final double volume, fadeSeconds;

  factory SettingsData.load() {
    final map = {...Storage.onboardingPreferences, ...Storage.appSettings};
    final goal = map['goal'];
    final moments = map['listeningTimes'];
    final days = map['days'];
    return SettingsData(
      personalize: map['personalize'] != false,
      reduceMotion: map['reduceMotion'] == true,
      goal: const ['relax', 'focus', 'sleep', 'activity', 'adhd'].contains(goal)
          ? goal as String
          : null,
      moments: moments is List
          ? moments
                .whereType<String>()
                .where(const ['morning', 'work', 'evening', 'bedtime'].contains)
                .toList()
          : [],
      minutes: const [15, 25, 45, 60].contains(map['sessionMinutes'])
          ? map['sessionMinutes'] as int
          : 45,
      reminder: map['reminder'] == true,
      reminderMinutes: map['reminderMinutes'] is int
          ? (map['reminderMinutes'] as int).clamp(0, 1439)
          : 1200,
      days: days is List
          ? days
                .whereType<int>()
                .where((d) => d >= 1 && d <= 7)
                .toSet()
                .toList()
          : [1, 2, 3, 4, 5, 6, 7],
      volume: map['volume'] is num
          ? (map['volume'] as num).toDouble().clamp(0, 1)
          : 1,
      fadeSeconds: map['fadeSeconds'] is num
          ? (map['fadeSeconds'] as num).toDouble().clamp(0, 5)
          : 1.5,
    );
  }
  Map<String, dynamic> toJson() => {
    'personalize': personalize,
    'reduceMotion': reduceMotion,
    'goal': goal,
    'listeningTimes': moments,
    'sessionMinutes': minutes,
    'reminder': reminder,
    'reminderMinutes': reminderMinutes,
    'days': days,
    'volume': volume,
    'fadeSeconds': fadeSeconds,
  };
  SettingsData copyWith({
    bool? personalize,
    bool? reduceMotion,
    String? goal,
    List<String>? moments,
    int? minutes,
    bool? reminder,
    int? reminderMinutes,
    List<int>? days,
    double? volume,
    double? fadeSeconds,
  }) => SettingsData(
    personalize: personalize ?? this.personalize,
    reduceMotion: reduceMotion ?? this.reduceMotion,
    goal: goal ?? this.goal,
    moments: moments ?? this.moments,
    minutes: minutes ?? this.minutes,
    reminder: reminder ?? this.reminder,
    reminderMinutes: reminderMinutes ?? this.reminderMinutes,
    days: days ?? this.days,
    volume: volume ?? this.volume,
    fadeSeconds: fadeSeconds ?? this.fadeSeconds,
  );
}
