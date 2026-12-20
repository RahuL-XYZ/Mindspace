enum CheckInPeriod {
  morning('Morning check-in'),
  evening('Evening check-in');

  const CheckInPeriod(this.label);

  final String label;
}

enum DayMetric {
  energy('Energy', '/ 10', 10),
  stress('Stress', '/ 10', 10),
  sunlight('Morning sunlight', 'min', 1440),
  activity('Physical activity', 'min', 1440),
  focus('Focus', 'min', 1440),
  screenTime('Screen time', 'min', 1440);

  const DayMetric(this.label, this.unit, this.maximum);

  final String label;
  final String unit;
  final int maximum;
}

class WaterEntry {
  const WaterEntry(this.id, this.millilitres, this.recordedAt);

  final String id;
  final int millilitres;
  final DateTime recordedAt;

  factory WaterEntry.fromMap(Map map) =>
      WaterEntry(map['id'] as String, map['ml'] as int, map['at'] as DateTime);

  Map<String, Object> toMap() => {
    'id': id,
    'ml': millilitres,
    'at': recordedAt,
  };
}

class DailyPriority {
  const DailyPriority(this.id, this.title, {this.completed = false});

  final String id;
  final String title;
  final bool completed;

  factory DailyPriority.fromMap(Map map) => DailyPriority(
    map['id'] as String,
    map['title'] as String,
    completed: map['done'] as bool,
  );

  Map<String, Object> toMap() => {'id': id, 'title': title, 'done': completed};
}

class CheckInDraft {
  const CheckInDraft({
    this.answers = const {},
    this.skipped = const {},
    this.completed = false,
    this.opened = false,
  });

  final Map<String, String> answers;
  final Set<String> skipped;
  final bool completed;
  final bool opened;

  factory CheckInDraft.fromMap(Map map) => CheckInDraft(
    answers: Map.unmodifiable((map['answers'] as Map).cast<String, String>()),
    skipped: Set.unmodifiable((map['skipped'] as List).cast<String>()),
    completed: map['completed'] as bool,
    opened: map['opened'] as bool? ?? false,
  );

  Map<String, Object> toMap() => {
    'answers': answers,
    'skipped': skipped.toList(),
    'completed': completed,
    'opened': opened,
  };

  bool get started => opened || answers.isNotEmpty || skipped.isNotEmpty;
}

class LifeDay {
  const LifeDay({
    this.water = const [],
    this.priorities = const [],
    this.metrics = const {},
    this.checkIns = const {},
    this.events = const {},
  });

  final List<WaterEntry> water;
  final List<DailyPriority> priorities;
  final Map<DayMetric, int> metrics;
  final Map<CheckInPeriod, CheckInDraft> checkIns;
  final Map<String, String> events;

  int? get waterMl => water.isEmpty
      ? null
      : water.fold<int>(0, (sum, entry) => sum + entry.millilitres);

  int get completedPriorities =>
      priorities.where((item) => item.completed).length;

  CheckInDraft checkIn(CheckInPeriod period) =>
      checkIns[period] ?? const CheckInDraft();

  factory LifeDay.fromMap(Map map) {
    if (map['version'] != 1) throw const FormatException('Unknown day version');
    return LifeDay(
      water: List.unmodifiable(
        (map['water'] as List).map((item) => WaterEntry.fromMap(item as Map)),
      ),
      priorities: List.unmodifiable(
        (map['priorities'] as List).map(
          (item) => DailyPriority.fromMap(item as Map),
        ),
      ),
      metrics: Map.unmodifiable({
        for (final item in (map['metrics'] as Map).entries)
          DayMetric.values.byName(item.key as String): item.value as int,
      }),
      checkIns: Map.unmodifiable({
        for (final item in (map['checkIns'] as Map).entries)
          CheckInPeriod.values.byName(item.key as String): CheckInDraft.fromMap(
            item.value as Map,
          ),
      }),
      events: Map.unmodifiable(
        (map['events'] as Map? ?? const {}).cast<String, String>(),
      ),
    );
  }

  Map<String, Object> toMap() => {
    'version': 1,
    'water': water.map((entry) => entry.toMap()).toList(),
    'priorities': priorities.map((entry) => entry.toMap()).toList(),
    'metrics': metrics.map((metric, value) => MapEntry(metric.name, value)),
    'checkIns': checkIns.map(
      (period, draft) => MapEntry(period.name, draft.toMap()),
    ),
    'events': events,
  };

  LifeDay copyWith({
    List<WaterEntry>? water,
    List<DailyPriority>? priorities,
    Map<DayMetric, int>? metrics,
    Map<CheckInPeriod, CheckInDraft>? checkIns,
    Map<String, String>? events,
  }) => LifeDay(
    water: water ?? this.water,
    priorities: priorities ?? this.priorities,
    metrics: metrics ?? this.metrics,
    checkIns: checkIns ?? this.checkIns,
    events: events ?? this.events,
  );
}
