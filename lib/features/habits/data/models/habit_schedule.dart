import '../../../day/data/life_category.dart';

enum HabitMeasure {
  check('Yes / no', ''),
  count('Count', 'times'),
  duration('Duration', 'min'),
  quantity('Quantity', 'units'),
  percentage('Percentage', '%'),
  custom('Custom', 'units');

  const HabitMeasure(this.label, this.unit);

  final String label;
  final String unit;
}

enum HabitStatus { active, paused, archived }

enum HabitMetric {
  water('Water', 'mL'),
  activity('Physical activity', 'min'),
  sunlight('Morning sunlight', 'min'),
  focus('Focus', 'min'),
  screenTime('Screen time', 'min'),
  priorities('Completed priorities', 'tasks'),
  journal('Daily journal', 'entries'),
  sleep('Sleep', 'h');

  const HabitMetric(this.label, this.unit);

  final String label;
  final String unit;
}

class HabitSchedule {
  const HabitSchedule({
    required this.effectiveDay,
    required this.startDay,
    required this.category,
    this.endDay,
    this.weekdays = const {1, 2, 3, 4, 5, 6, 7},
    this.measure = HabitMeasure.check,
    this.target = 1,
    this.unit = '',
    this.maximum = false,
    this.metric,
    this.status = HabitStatus.active,
  });

  final String effectiveDay;
  final String startDay;
  final String? endDay;
  final LifeCategory category;
  final Set<int> weekdays;
  final HabitMeasure measure;
  final double target;
  final String unit;
  final bool maximum;
  final HabitMetric? metric;
  final HabitStatus status;

  factory HabitSchedule.fromMap(Map map) => HabitSchedule(
    effectiveDay: map['effective'] as String,
    startDay: map['start'] as String,
    endDay: map['end'] as String?,
    category: LifeCategory.values.byName(map['category'] as String),
    weekdays: Set<int>.unmodifiable((map['weekdays'] as List).cast<int>()),
    measure: HabitMeasure.values.byName(map['measure'] as String),
    target: (map['target'] as num).toDouble(),
    unit: map['unit'] as String,
    maximum: map['maximum'] as bool,
    metric: map['metric'] == null
        ? null
        : HabitMetric.values.byName(map['metric'] as String),
    status: HabitStatus.values.byName(map['status'] as String),
  );

  Map<String, Object?> toMap() => {
    'effective': effectiveDay,
    'start': startDay,
    'end': endDay,
    'category': category.name,
    'weekdays': weekdays.toList(),
    'measure': measure.name,
    'target': target,
    'unit': unit,
    'maximum': maximum,
    'metric': metric?.name,
    'status': status.name,
  };
}
