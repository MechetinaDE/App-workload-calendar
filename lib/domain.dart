import 'dart:convert';

enum CategoryKind { work, study, personal, other }

String kindLabel(CategoryKind value) => switch (value) {
  CategoryKind.work => 'Работа',
  CategoryKind.study => 'Учёба',
  CategoryKind.personal => 'Личные дела',
  CategoryKind.other => 'Другое',
};

class EventCategory {
  const EventCategory({
    required this.id,
    required this.name,
    required this.color,
    required this.kind,
    this.hourlyRate = 0,
    this.defaultBreakMinutes = 0,
    this.breakCountsAsWork = false,
  });

  final String id;
  final String name;
  final int color;
  final CategoryKind kind;
  final double hourlyRate;
  final int defaultBreakMinutes;
  final bool breakCountsAsWork;

  EventCategory copyWith({
    String? name,
    int? color,
    CategoryKind? kind,
    double? hourlyRate,
    int? defaultBreakMinutes,
    bool? breakCountsAsWork,
  }) => EventCategory(
    id: id,
    name: name ?? this.name,
    color: color ?? this.color,
    kind: kind ?? this.kind,
    hourlyRate: hourlyRate ?? this.hourlyRate,
    defaultBreakMinutes: defaultBreakMinutes ?? this.defaultBreakMinutes,
    breakCountsAsWork: breakCountsAsWork ?? this.breakCountsAsWork,
  );

  Map<String, Object?> toJson() => {
    'id': id,
    'name': name,
    'color': color,
    'kind': kind.name,
    'rate': hourlyRate,
    'break': defaultBreakMinutes,
    'breakCounts': breakCountsAsWork,
  };
  factory EventCategory.fromJson(Map<String, dynamic> json) => EventCategory(
    id: json['id'] as String,
    name: json['name'] as String,
    color: json['color'] as int,
    kind: CategoryKind.values.firstWhere(
      (e) => e.name == json['kind'],
      orElse: () => CategoryKind.other,
    ),
    hourlyRate: (json['rate'] as num?)?.toDouble() ?? 0,
    defaultBreakMinutes: json['break'] as int? ?? 0,
    breakCountsAsWork: json['breakCounts'] as bool? ?? false,
  );
}

class CalendarEvent {
  const CalendarEvent({
    required this.id,
    required this.start,
    required this.end,
    required this.categoryId,
    this.title = '',
    this.notes = '',
    this.allDay = false,
    this.fixed = true,
    this.reminderMinutes = -1,
    this.breakMinutes = 0,
    this.taskId,
    this.excludedDates = const [],
  });

  final String id;
  final DateTime start;
  final DateTime end;
  final String categoryId;
  final String title;
  final String notes;
  final bool allDay;
  final bool fixed;

  /// -1 means no reminder, 0 means at event start.
  final int reminderMinutes;
  final int breakMinutes;
  final String? taskId;

  /// Calendar days explicitly removed from a multi-day event.
  final List<DateTime> excludedDates;

  int get durationMinutes => allDay ? 0 : end.difference(start).inMinutes;
  bool occursOn(DateTime day) {
    final date = DateUtilsCompat.dateOnly(day);
    if (excludedDates.any(
      (excluded) => DateUtilsCompat.dateOnly(excluded) == date,
    )) {
      return false;
    }
    final nextDate = date.add(const Duration(days: 1));
    return start.isBefore(nextDate) && end.isAfter(date);
  }

  CalendarEvent copyWith({
    String? id,
    DateTime? start,
    DateTime? end,
    String? categoryId,
    String? title,
    String? notes,
    bool? allDay,
    bool? fixed,
    int? reminderMinutes,
    int? breakMinutes,
    String? taskId,
    List<DateTime>? excludedDates,
  }) => CalendarEvent(
    id: id ?? this.id,
    start: start ?? this.start,
    end: end ?? this.end,
    categoryId: categoryId ?? this.categoryId,
    title: title ?? this.title,
    notes: notes ?? this.notes,
    allDay: allDay ?? this.allDay,
    fixed: fixed ?? this.fixed,
    reminderMinutes: reminderMinutes ?? this.reminderMinutes,
    breakMinutes: breakMinutes ?? this.breakMinutes,
    taskId: taskId ?? this.taskId,
    excludedDates: excludedDates ?? this.excludedDates,
  );

  Map<String, Object?> toJson() => {
    'id': id,
    'start': start.toIso8601String(),
    'end': end.toIso8601String(),
    'categoryId': categoryId,
    'title': title,
    'notes': notes,
    'allDay': allDay,
    'fixed': fixed,
    'reminder': reminderMinutes,
    'break': breakMinutes,
    'taskId': taskId,
    'excludedDates': excludedDates
        .map((date) => date.toIso8601String())
        .toList(),
  };
  factory CalendarEvent.fromJson(Map<String, dynamic> json) => CalendarEvent(
    id: json['id'] as String,
    start: DateTime.parse(json['start'] as String),
    end: DateTime.parse(json['end'] as String),
    categoryId: json['categoryId'] as String,
    title: json['title'] as String? ?? '',
    notes: json['notes'] as String? ?? '',
    allDay: json['allDay'] as bool? ?? false,
    fixed: json['fixed'] as bool? ?? true,
    reminderMinutes: json['reminder'] as int? ?? -1,
    breakMinutes: json['break'] as int? ?? 0,
    taskId: json['taskId'] as String?,
    excludedDates: (json['excludedDates'] as List? ?? [])
        .map((date) => DateTime.parse(date as String))
        .toList(),
  );
}

class FlexibleTask {
  const FlexibleTask({
    required this.id,
    required this.title,
    required this.deadline,
    required this.durationMinutes,
    this.notes = '',
    this.allowReschedule = true,
    this.completed = false,
    this.reminderMinutesBefore = -1,
    this.categoryId = 'other',
  });
  final String id;
  final String title;
  final DateTime deadline;
  final int durationMinutes;
  final String notes;
  final bool allowReschedule;
  final bool completed;
  final int reminderMinutesBefore;
  final String categoryId;
  FlexibleTask copyWith({
    String? title,
    DateTime? deadline,
    int? durationMinutes,
    String? notes,
    bool? allowReschedule,
    bool? completed,
    int? reminderMinutesBefore,
    String? categoryId,
  }) => FlexibleTask(
    id: id,
    title: title ?? this.title,
    deadline: deadline ?? this.deadline,
    durationMinutes: durationMinutes ?? this.durationMinutes,
    notes: notes ?? this.notes,
    allowReschedule: allowReschedule ?? this.allowReschedule,
    completed: completed ?? this.completed,
    reminderMinutesBefore: reminderMinutesBefore ?? this.reminderMinutesBefore,
    categoryId: categoryId ?? this.categoryId,
  );
  Map<String, Object?> toJson() => {
    'id': id,
    'title': title,
    'deadline': deadline.toIso8601String(),
    'duration': durationMinutes,
    'notes': notes,
    'allowReschedule': allowReschedule,
    'completed': completed,
    'reminder': reminderMinutesBefore,
    'categoryId': categoryId,
  };
  factory FlexibleTask.fromJson(Map<String, dynamic> json) => FlexibleTask(
    id: json['id'] as String,
    title: json['title'] as String? ?? '',
    deadline: DateTime.parse(json['deadline'] as String),
    durationMinutes: json['duration'] as int,
    notes: json['notes'] as String? ?? '',
    allowReschedule: json['allowReschedule'] as bool? ?? true,
    completed: json['completed'] as bool? ?? false,
    reminderMinutesBefore: json['reminder'] as int? ?? -1,
    categoryId: json['categoryId'] as String? ?? 'other',
  );
}

class PlannerState {
  PlannerState({
    List<EventCategory>? categories,
    List<CalendarEvent>? events,
    List<FlexibleTask>? tasks,
    this.darkTheme = false,
  }) : categories = categories ?? starterCategories(),
       events = events ?? [],
       tasks = tasks ?? [];
  final List<EventCategory> categories;
  final List<CalendarEvent> events;
  final List<FlexibleTask> tasks;
  bool darkTheme;

  static List<EventCategory> starterCategories() => [
    const EventCategory(
      id: 'work',
      name: 'Работа',
      color: 0xFF5865E8,
      kind: CategoryKind.work,
    ),
    const EventCategory(
      id: 'study',
      name: 'Учёба',
      color: 0xFF2C9B89,
      kind: CategoryKind.study,
    ),
    const EventCategory(
      id: 'personal',
      name: 'Личные дела',
      color: 0xFFDF8B45,
      kind: CategoryKind.personal,
    ),
    const EventCategory(
      id: 'other',
      name: 'Другое',
      color: 0xFF8A65D6,
      kind: CategoryKind.other,
    ),
  ];

  Map<String, Object?> toJson() => {
    'version': 1,
    'categories': categories.map((e) => e.toJson()).toList(),
    'events': events.map((e) => e.toJson()).toList(),
    'tasks': tasks.map((e) => e.toJson()).toList(),
    'darkTheme': darkTheme,
  };
  String encode() => jsonEncode(toJson());
  factory PlannerState.decode(String data) {
    final map = jsonDecode(data) as Map<String, dynamic>;
    return PlannerState(
      categories: (map['categories'] as List? ?? [])
          .map(
            (e) => EventCategory.fromJson(Map<String, dynamic>.from(e as Map)),
          )
          .toList(),
      events: (map['events'] as List? ?? [])
          .map(
            (e) => CalendarEvent.fromJson(Map<String, dynamic>.from(e as Map)),
          )
          .toList(),
      tasks: (map['tasks'] as List? ?? [])
          .map(
            (e) => FlexibleTask.fromJson(Map<String, dynamic>.from(e as Map)),
          )
          .toList(),
      darkTheme: map['darkTheme'] as bool? ?? false,
    );
  }
}

class DateUtilsCompat {
  static DateTime dateOnly(DateTime value) =>
      DateTime(value.year, value.month, value.day);
}

String newId() =>
    '${DateTime.now().microsecondsSinceEpoch}-${DateTime.now().millisecond}';

class SuggestedSlot {
  const SuggestedSlot(this.start, this.end);
  final DateTime start;
  final DateTime end;
  int get minutes => end.difference(start).inMinutes;
}

List<SuggestedSlot> suggestTaskSlots({
  required DateTime now,
  required DateTime deadline,
  required int requiredMinutes,
  required Iterable<CalendarEvent> events,
  int dayStartHour = 7,
  int dayEndHour = 23,
}) {
  if (requiredMinutes <= 0 || deadline.isBefore(now)) return const [];
  final busy =
      events.where((event) => event.fixed || event.taskId != null).toList()
        ..sort((a, b) => a.start.compareTo(b.start));
  final slots = <SuggestedSlot>[];
  var day = DateUtilsCompat.dateOnly(now);
  final lastDay = DateUtilsCompat.dateOnly(deadline);
  while (!day.isAfter(lastDay)) {
    var windowStart = DateTime(day.year, day.month, day.day, dayStartHour);
    var windowEnd = DateTime(day.year, day.month, day.day, dayEndHour);
    if (windowEnd.isAfter(deadline)) windowEnd = deadline;
    if (windowStart.isBefore(now)) {
      windowStart = DateTime(
        now.year,
        now.month,
        now.day,
        now.hour,
        now.minute,
      ).add(Duration(minutes: now.second > 0 || now.millisecond > 0 ? 1 : 0));
    }
    if (windowStart.isBefore(windowEnd)) {
      final dayStart = DateUtilsCompat.dateOnly(day);
      final dayEnd = dayStart.add(const Duration(days: 1));
      final intervals =
          busy
              .where((event) => event.occursOn(day))
              .map((event) {
                if (event.allDay) return (dayStart, dayEnd);
                final start = event.start.isAfter(dayStart)
                    ? event.start
                    : dayStart;
                final end = event.end.isBefore(dayEnd) ? event.end : dayEnd;
                return (start, end);
              })
              .where((range) => range.$1.isBefore(range.$2))
              .toList()
            ..sort((a, b) => a.$1.compareTo(b.$1));
      var cursor = windowStart;
      final gaps = <SuggestedSlot>[];
      for (final interval in intervals) {
        if (interval.$2.isBefore(cursor) || interval.$2 == cursor) continue;
        if (interval.$1.isAfter(cursor)) {
          final gapEnd = interval.$1.isBefore(windowEnd)
              ? interval.$1
              : windowEnd;
          if (gapEnd.difference(cursor).inMinutes >= 15) {
            gaps.add(SuggestedSlot(cursor, gapEnd));
          }
        }
        if (interval.$2.isAfter(cursor)) {
          cursor = interval.$2.isBefore(windowEnd) ? interval.$2 : windowEnd;
        }
        if (!cursor.isBefore(windowEnd)) break;
      }
      if (cursor.isBefore(windowEnd)) {
        if (windowEnd.difference(cursor).inMinutes >= 15) {
          gaps.add(SuggestedSlot(cursor, windowEnd));
        }
      }
      if (gaps.isNotEmpty) {
        final maximumMinutes = gaps.fold<int>(
          0,
          (maximum, gap) => gap.minutes > maximum ? gap.minutes : maximum,
        );
        slots.addAll(gaps.where((gap) => gap.minutes == maximumMinutes));
      }
    }
    day = day.add(const Duration(days: 1));
  }
  slots.sort((a, b) {
    final byStart = a.start.compareTo(b.start);
    return byStart != 0 ? byStart : b.minutes.compareTo(a.minutes);
  });
  return slots;
}
