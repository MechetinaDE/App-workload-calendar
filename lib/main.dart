// ignore_for_file: curly_braces_in_flow_control_structures

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'domain.dart';
import 'local_store.dart';

void main() => runApp(const WorkloadCalendarApp());

const _accent = Color(0xFF5865E8);
const _ink = Color(0xFF202638);
const _muted = Color(0xFF737B8C);
const _line = Color(0xFFE7E9F0);
const _palette = [
  0xFF5865E8,
  0xFF2C9B89,
  0xFFDF8B45,
  0xFF8A65D6,
  0xFFD85D7B,
  0xFF3688B7,
  0xFF6D9B3D,
  0xFF596477,
];
const _monthNames = [
  'Январь',
  'Февраль',
  'Март',
  'Апрель',
  'Май',
  'Июнь',
  'Июль',
  'Август',
  'Сентябрь',
  'Октябрь',
  'Ноябрь',
  'Декабрь',
];
const _monthNamesGenitive = [
  'января',
  'февраля',
  'марта',
  'апреля',
  'мая',
  'июня',
  'июля',
  'августа',
  'сентября',
  'октября',
  'ноября',
  'декабря',
];
const _weekdays = ['ПН', 'ВТ', 'СР', 'ЧТ', 'ПТ', 'СБ', 'ВС'];

Color _color(int argb) => Color.fromARGB(
  (argb >> 24) & 0xFF,
  (argb >> 16) & 0xFF,
  (argb >> 8) & 0xFF,
  argb & 0xFF,
);

Color _inkFor(BuildContext context) => Theme.of(context).colorScheme.onSurface;
Color _mutedFor(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark
    ? const Color(0xFFAAB2C2)
    : _muted;
Color _lineFor(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark
    ? const Color(0xFF343B4B)
    : _line;
Color _surfaceFor(BuildContext context) =>
    Theme.of(context).colorScheme.surface;

ThemeData _appTheme(Brightness brightness) {
  final dark = brightness == Brightness.dark;
  final surface = dark ? const Color(0xFF1B202C) : Colors.white;
  final onSurface = dark ? const Color(0xFFE9ECF3) : _ink;
  return ThemeData(
    useMaterial3: true,
    brightness: brightness,
    colorScheme: ColorScheme.fromSeed(
      seedColor: _accent,
      brightness: brightness,
    ).copyWith(surface: surface, onSurface: onSurface),
    scaffoldBackgroundColor: dark
        ? const Color(0xFF11141D)
        : const Color(0xFFF5F6FA),
    appBarTheme: AppBarTheme(
      backgroundColor: dark ? const Color(0xFF161A24) : const Color(0xFFF5F6FA),
      foregroundColor: onSurface,
    ),
    drawerTheme: DrawerThemeData(
      backgroundColor: dark ? const Color(0xFF1B202C) : Colors.white,
    ),
    inputDecorationTheme: InputDecorationTheme(
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(13)),
      filled: true,
      fillColor: surface,
    ),
    cardTheme: CardThemeData(
      color: surface,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: dark ? const Color(0xFF343B4B) : _line),
      ),
    ),
  );
}

class WorkloadCalendarApp extends StatefulWidget {
  const WorkloadCalendarApp({super.key});

  @override
  State<WorkloadCalendarApp> createState() => _WorkloadCalendarAppState();
}

class _WorkloadCalendarAppState extends State<WorkloadCalendarApp> {
  final ValueNotifier<ThemeMode> _themeMode = ValueNotifier(ThemeMode.light);

  void _setTheme(bool dark) {
    _themeMode.value = dark ? ThemeMode.dark : ThemeMode.light;
  }

  @override
  void dispose() {
    _themeMode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<ThemeMode>(
    valueListenable: _themeMode,
    builder: (context, themeMode, _) => MaterialApp(
      title: 'Ритм — календарь',
      locale: const Locale('ru'),
      supportedLocales: const [Locale('ru'), Locale('en')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      debugShowCheckedModeBanner: false,
      theme: _appTheme(Brightness.light),
      darkTheme: _appTheme(Brightness.dark),
      themeMode: themeMode,
      home: PlannerHome(onThemeChanged: _setTheme),
    ),
  );
}

class PlannerHome extends StatefulWidget {
  const PlannerHome({super.key, required this.onThemeChanged});

  final ValueChanged<bool> onThemeChanged;

  @override
  State<PlannerHome> createState() => _PlannerHomeState();
}

class _PlannerHomeState extends State<PlannerHome> with WidgetsBindingObserver {
  final _store = LocalStore();
  Future<void> _writeQueue = Future<void>.value();
  bool _notificationsExplained = false;
  bool _exactAlarmPrompted = false;
  PlannerState _data = PlannerState();
  bool _loading = true;
  int _tab = 0;
  DateTime _month = DateTime(DateTime.now().year, DateTime.now().month);
  DateTime _selectedDay = DateUtils.dateOnly(DateTime.now());
  int _monthSlideDirection = 1;
  final Map<int, Offset> _calendarSwipeStarts = {};

  void _moveMonth(int offset) {
    _monthSlideDirection = offset < 0 ? -1 : 1;
    _goToMonth(DateTime(_month.year, _month.month + offset));
  }

  void _goToMonth(DateTime month) {
    final targetMonth = DateTime(month.year, month.month);
    if (targetMonth.isAfter(_month)) {
      _monthSlideDirection = 1;
    } else if (targetMonth.isBefore(_month)) {
      _monthSlideDirection = -1;
    }
    setState(() {
      _month = targetMonth;
      if (_selectedDay.year != month.year ||
          _selectedDay.month != month.month) {
        _selectedDay = targetMonth;
      }
    });
  }

  void _goToDate(DateTime date) {
    final targetMonth = DateTime(date.year, date.month);
    if (targetMonth.isAfter(_month)) {
      _monthSlideDirection = 1;
    } else if (targetMonth.isBefore(_month)) {
      _monthSlideDirection = -1;
    }
    setState(() {
      _selectedDay = DateUtils.dateOnly(date);
      _month = targetMonth;
    });
  }

  Future<void> _showMonthPicker() async {
    final selectedMonth = await showDialog<DateTime>(
      context: context,
      builder: (_) => _MonthPickerDialog(initialMonth: _month),
    );
    if (!mounted || selectedMonth == null) return;
    await _waitForModalDismissal();
    if (!mounted) return;
    _goToMonth(selectedMonth);
  }

  Widget _monthTitleButton({required bool compact}) => TextButton.icon(
    onPressed: _showMonthPicker,
    icon: const Icon(Icons.calendar_month_rounded, size: 18),
    label: Text(
      '${_monthNames[_month.month - 1]} ${_month.year}',
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    ),
    style: TextButton.styleFrom(
      foregroundColor: _inkFor(context),
      padding: EdgeInsets.zero,
      alignment: Alignment.centerLeft,
      textStyle: TextStyle(
        fontSize: compact ? 18 : 20,
        fontWeight: FontWeight.w700,
      ),
    ),
  );

  bool _isRussianHoliday(DateTime day) {
    if (day.month == DateTime.january && day.day <= 8) return true;
    return (day.month == DateTime.february && day.day == 23) ||
        (day.month == DateTime.march && day.day == 8) ||
        (day.month == DateTime.may && (day.day == 1 || day.day == 9)) ||
        (day.month == DateTime.june && day.day == 12) ||
        (day.month == DateTime.november && day.day == 4) ||
        (day.month == DateTime.december && day.day == 31);
  }

  bool _isWeekendOrHoliday(DateTime day) =>
      day.weekday == DateTime.saturday ||
      day.weekday == DateTime.sunday ||
      _isRussianHoliday(day);

  void _onCalendarPointerDown(PointerDownEvent event) {
    if (_tab == 0) _calendarSwipeStarts[event.pointer] = event.position;
  }

  void _onCalendarPointerUp(PointerUpEvent event) {
    final start = _calendarSwipeStarts.remove(event.pointer);
    if (start == null || _tab != 0) return;
    final delta = event.position - start;
    if (delta.dx.abs() < 56 || delta.dx.abs() < delta.dy.abs() * 1.25) return;
    _moveMonth(delta.dx < 0 ? 1 : -1);
  }

  void _onCalendarPointerCancel(PointerCancelEvent event) {
    _calendarSwipeStarts.remove(event.pointer);
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _load();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused) {
      _save();
    } else if (state == AppLifecycleState.resumed && !_loading) {
      _rescheduleAllReminders();
    }
  }

  List<CalendarEvent> _dailyOccurrences(CalendarEvent event) {
    final firstDay = DateUtils.dateOnly(event.start);
    final lastDay = DateUtils.dateOnly(event.end);
    final occurrences = <CalendarEvent>[];
    var day = firstDay;
    while (!day.isAfter(lastDay)) {
      final excluded = event.excludedDates.any(
        (date) => DateUtils.isSameDay(date, day),
      );
      if (!excluded) {
        final start = DateTime(
          day.year,
          day.month,
          day.day,
          event.start.hour,
          event.start.minute,
        );
        var end = DateTime(
          day.year,
          day.month,
          day.day,
          event.end.hour,
          event.end.minute,
        );
        if (!end.isAfter(start)) end = end.add(const Duration(days: 1));
        occurrences.add(
          event.copyWith(
            id: occurrences.isEmpty ? event.id : newId(),
            start: start,
            end: end,
            excludedDates: const [],
          ),
        );
      }
      day = day.add(const Duration(days: 1));
    }
    return occurrences;
  }

  bool _isLegacyDailyRange(CalendarEvent event) {
    if (event.allDay) return false;
    final days = DateUtils.dateOnly(
      event.end,
    ).difference(DateUtils.dateOnly(event.start)).inDays;
    if (days <= 0) return false;
    final startMinute = event.start.hour * 60 + event.start.minute;
    final endMinute = event.end.hour * 60 + event.end.minute;
    return !(days == 1 && endMinute < startMinute);
  }

  Future<void> _load() async {
    try {
      final saved = await _store.read();
      if (saved != null && saved.isNotEmpty) {
        _data = PlannerState.decode(saved);
        if (_data.categories.isEmpty)
          _data.categories.addAll(PlannerState.starterCategories());
        final normalized = <CalendarEvent>[];
        var migratedRanges = false;
        for (final event in _data.events) {
          if (_isLegacyDailyRange(event)) {
            normalized.addAll(_dailyOccurrences(event));
            migratedRanges = true;
          } else {
            normalized.add(event);
          }
        }
        if (migratedRanges) {
          _data.events
            ..clear()
            ..addAll(normalized);
          await _save();
        }
      } else {
        await _store.write(_data.encode());
      }
    } catch (error) {
      _toast('Не удалось прочитать локальные данные: $error');
    }
    if (mounted) {
      widget.onThemeChanged(_data.darkTheme);
      setState(() => _loading = false);
    }
    _rescheduleAllReminders();
  }

  Future<void> _save() {
    final snapshot = _data.encode();
    _writeQueue = _writeQueue.then((_) async {
      try {
        await _store.write(snapshot);
      } catch (error) {
        _toast('Не удалось сохранить данные на устройстве: $error');
      }
    });
    return _writeQueue;
  }

  void _toast(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(text), behavior: SnackBarBehavior.floating),
    );
  }

  void _changed() {
    if (mounted) setState(() {});
    _save();
  }

  void _selectTheme(bool dark) {
    Navigator.of(context).pop();
    if (_data.darkTheme == dark) return;
    setState(() => _data.darkTheme = dark);
    widget.onThemeChanged(dark);
    _save();
  }

  Widget _settingsDrawer() => Drawer(
    child: SafeArea(
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.calendar_month_rounded, color: _accent),
                const SizedBox(height: 12),
                Text(
                  'Настройки',
                  style: TextStyle(
                    color: _inkFor(context),
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Оформление приложения',
                  style: TextStyle(color: _mutedFor(context)),
                ),
              ],
            ),
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.light_mode_outlined),
            title: const Text('Светлая тема'),
            trailing: !_data.darkTheme
                ? const Icon(Icons.check_rounded, color: _accent)
                : null,
            onTap: () => _selectTheme(false),
          ),
          ListTile(
            leading: const Icon(Icons.dark_mode_outlined),
            title: const Text('Тёмная тема'),
            trailing: _data.darkTheme
                ? const Icon(Icons.check_rounded, color: _accent)
                : null,
            onTap: () => _selectTheme(true),
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.calendar_view_month_outlined),
            title: const Text('Выбрать месяц'),
            onTap: () {
              Navigator.of(context).pop();
              _showMonthPicker();
            },
          ),
        ],
      ),
    ),
  );

  Future<void> _waitForModalDismissal() =>
      Future<void>.delayed(const Duration(milliseconds: 320));

  EventCategory? _category(String? id) {
    for (final category in _data.categories) {
      if (category.id == id) return category;
    }
    return null;
  }

  Future<void> _rescheduleAllReminders() async {
    final now = DateTime.now();
    final hasUpcomingEventReminder = _data.events.any((event) {
      if (event.reminderMinutes < 0) return false;
      final at = event.start.subtract(Duration(minutes: event.reminderMinutes));
      return at.isAfter(now);
    });
    final hasUpcomingTaskReminder = _data.tasks.any((task) {
      if (task.reminderMinutesBefore < 0) return false;
      final at = task.deadline.subtract(
        Duration(minutes: task.reminderMinutesBefore),
      );
      return at.isAfter(now);
    });
    if (hasUpcomingEventReminder || hasUpcomingTaskReminder) {
      await _ensureExactAlarmAccess();
    }
    for (final event in _data.events) {
      await _scheduleReminder(event, requestPermission: false);
    }
    for (final task in _data.tasks) {
      await _scheduleTaskReminder(task, requestPermission: false);
    }
  }

  Future<void> _scheduleReminder(
    CalendarEvent event, {
    bool requestPermission = true,
  }) async {
    final notificationId = _alarmId('event-${event.id}');
    await _store.cancel(notificationId);
    if (event.reminderMinutes < 0) {
      return;
    }
    final at = event.start.subtract(Duration(minutes: event.reminderMinutes));
    if (!at.isAfter(DateTime.now())) return;
    if (requestPermission) {
      final allowed = await _ensureNotifications();
      if (!allowed) {
        _toast(
          'Разрешите уведомления в настройках Android, чтобы получать напоминания.',
        );
        return;
      }
      await _ensureExactAlarmAccess();
    }
    final category = _category(event.categoryId);
    final label = event.title.trim().isEmpty
        ? (category?.name ?? 'Событие')
        : event.title.trim();
    final when = event.reminderMinutes == 0
        ? 'Начинается сейчас'
        : 'Скоро начнётся';
    await _store.schedule(notificationId, at, label, when);
  }

  int _alarmId(String value) {
    var hash = 0x811C9DC5;
    for (final unit in value.codeUnits) {
      hash = ((hash ^ unit) * 0x01000193) & 0x7FFFFFFF;
    }
    return hash;
  }

  Future<bool> _ensureNotifications() async {
    if (!_notificationsExplained) {
      final agreed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Локальные напоминания'),
          content: const Text(
            'Приложение создаёт уведомления на этом устройстве, чтобы напомнить о событии или сроке задачи. Данные не отправляются в интернет. Если вы откажете в разрешении, календарь продолжит работать без уведомлений.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Не сейчас'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Продолжить'),
            ),
          ],
        ),
      );
      if (!mounted || agreed != true) return false;
      _notificationsExplained = true;
    }
    return _store.requestNotificationsPermission();
  }

  Future<void> _ensureExactAlarmAccess() async {
    if (_exactAlarmPrompted || await _store.canScheduleExactAlarms()) return;
    _exactAlarmPrompted = true;
    if (!mounted) return;
    final openSettings = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Точные напоминания'),
        content: const Text(
          'Android может задерживать напоминания примерно на 10 минут. Чтобы получать их ближе к выбранному времени, приложению нужно разрешение «Будильники и напоминания». Оно используется только для запуска напоминаний, которые вы создали.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Пока нет'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Открыть настройки'),
          ),
        ],
      ),
    );
    if (openSettings != true || !mounted) return;
    await _store.requestExactAlarmPermission();
    _toast(
      'Включите «Будильники и напоминания» в настройках. После возврата расписание обновится.',
    );
  }

  DateTime _monday(DateTime date) =>
      DateUtils.dateOnly(date).subtract(Duration(days: date.weekday - 1));
  String _clock(DateTime date) =>
      '${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
  String _date(DateTime date) =>
      '${date.day} ${_monthNamesGenitive[date.month - 1]} ${date.year}';
  List<CalendarEvent> _eventsForDay(DateTime day) =>
      _data.events.where((e) => e.occursOn(day)).toList()..sort((a, b) {
        if (a.allDay != b.allDay) return a.allDay ? -1 : 1;
        return a.start.compareTo(b.start);
      });

  @override
  Widget build(BuildContext context) {
    if (_loading)
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    final compact = MediaQuery.sizeOf(context).width < 620;
    final pages = [
      _calendarPage(),
      _tasksPage(),
      _categoriesPage(),
      _statisticsPage(),
    ];
    return Listener(
      onPointerDown: _onCalendarPointerDown,
      onPointerUp: _onCalendarPointerUp,
      onPointerCancel: _onCalendarPointerCancel,
      child: Scaffold(
        drawer: _settingsDrawer(),
        appBar: AppBar(
          automaticallyImplyLeading: false,
          leadingWidth: 48,
          leading: Builder(
            builder: (scaffoldContext) => IconButton(
              tooltip: 'Настройки',
              onPressed: () => Scaffold.of(scaffoldContext).openDrawer(),
              icon: const Icon(Icons.menu_rounded),
            ),
          ),
          titleSpacing: 12,
          title: Text(
            ['Календарь', 'Мои задачи', 'Категории', 'Статистика'][_tab],
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 19),
          ),
          actions: [
            if (!compact && _tab == 0)
              PopupMenuButton<String>(
                icon: const Icon(Icons.add_circle_outline_rounded),
                tooltip: 'Добавить',
                onSelected: (value) {
                  if (value == 'event') _editEvent();
                },
                itemBuilder: (_) => [
                  const PopupMenuItem(
                    value: 'event',
                    child: ListTile(
                      leading: Icon(Icons.event_outlined),
                      title: Text('Событие'),
                    ),
                  ),
                ],
              ),
            if (!compact && _tab == 1)
              IconButton(
                onPressed: _createTask,
                tooltip: 'Новая гибкая задача',
                icon: const Icon(Icons.add_task_rounded),
              ),
            if (!compact && _tab == 2)
              IconButton(
                onPressed: () => _editCategory(),
                tooltip: 'Новая категория',
                icon: const Icon(Icons.add_rounded),
              ),
          ],
        ),
        body: SafeArea(child: pages[_tab]),
        bottomNavigationBar: NavigationBar(
          selectedIndex: _tab,
          onDestinationSelected: (value) {
            if (value == 0 && _tab == 0) {
              _showMonthPicker();
            } else {
              setState(() => _tab = value);
            }
          },
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.calendar_month_outlined),
              selectedIcon: Icon(Icons.calendar_month_rounded),
              label: 'Календарь',
            ),
            NavigationDestination(
              icon: Icon(Icons.task_alt_outlined),
              selectedIcon: Icon(Icons.task_alt_rounded),
              label: 'Задачи',
            ),
            NavigationDestination(
              icon: Icon(Icons.category_outlined),
              selectedIcon: Icon(Icons.category_rounded),
              label: 'Категории',
            ),
            NavigationDestination(
              icon: Icon(Icons.insights_outlined),
              selectedIcon: Icon(Icons.insights_rounded),
              label: 'Статистика',
            ),
          ],
        ),
        floatingActionButton: _tab == 0
            ? FloatingActionButton.extended(
                onPressed: () => _editEvent(),
                icon: const Icon(Icons.add),
                label: const Text('Событие'),
              )
            : null,
      ),
    );
  }

  Widget _calendarPage() {
    final first = DateTime(_month.year, _month.month, 1);
    final start = _monday(first);
    final rowCount =
        ((first.weekday - 1 + DateTime(_month.year, _month.month + 1, 0).day) /
                7)
            .ceil();
    final days = List.generate(
      rowCount * 7,
      (i) => start.add(Duration(days: i)),
    );
    final compact = MediaQuery.sizeOf(context).width < 620;
    void showToday() => _goToDate(DateTime.now());
    final currentPageKey = ValueKey<int>(_month.year * 100 + _month.month);

    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 320),
      switchInCurve: Curves.easeInOutCubic,
      switchOutCurve: Curves.easeInOutCubic,
      transitionBuilder: (child, animation) {
        final incoming = child.key == currentPageKey;
        final direction = _monthSlideDirection.toDouble();
        final begin = Offset(incoming ? direction : -direction, 0);
        return ClipRect(
          child: SlideTransition(
            position: Tween<Offset>(
              begin: begin,
              end: Offset.zero,
            ).animate(animation),
            child: child,
          ),
        );
      },
      child: Column(
        key: currentPageKey,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 2, 14, 8),
            child: compact
                ? Row(
                    children: [
                      Expanded(child: _monthTitleButton(compact: true)),
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        constraints: const BoxConstraints.tightFor(
                          width: 40,
                          height: 40,
                        ),
                        padding: EdgeInsets.zero,
                        onPressed: () => _moveMonth(-1),
                        icon: const Icon(Icons.chevron_left_rounded),
                        tooltip: 'Предыдущий месяц',
                      ),
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        constraints: const BoxConstraints.tightFor(
                          width: 40,
                          height: 40,
                        ),
                        padding: EdgeInsets.zero,
                        onPressed: () => _moveMonth(1),
                        icon: const Icon(Icons.chevron_right_rounded),
                        tooltip: 'Следующий месяц',
                      ),
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        constraints: const BoxConstraints.tightFor(
                          width: 40,
                          height: 40,
                        ),
                        padding: EdgeInsets.zero,
                        onPressed: showToday,
                        icon: const Icon(Icons.today_rounded),
                        tooltip: 'Сегодня',
                      ),
                    ],
                  )
                : Row(
                    children: [
                      _monthTitleButton(compact: false),
                      const Spacer(),
                      IconButton(
                        onPressed: () => _moveMonth(-1),
                        icon: const Icon(Icons.chevron_left_rounded),
                        tooltip: 'Предыдущий месяц',
                      ),
                      IconButton(
                        onPressed: () => _moveMonth(1),
                        icon: const Icon(Icons.chevron_right_rounded),
                        tooltip: 'Следующий месяц',
                      ),
                      TextButton(
                        onPressed: showToday,
                        child: const Text('Сегодня'),
                      ),
                    ],
                  ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: Row(
              children: List.generate(
                7,
                (i) => Expanded(
                  child: Center(
                    child: Text(
                      _weekdays[i],
                      style: TextStyle(
                        color: i >= 5
                            ? const Color(0xFFD95A6A)
                            : _mutedFor(context),
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 5),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: Column(
                children: List.generate(
                  rowCount,
                  (row) => Expanded(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: List.generate(7, (col) {
                        final day = days[row * 7 + col];
                        final currentMonth =
                            day.year == _month.year &&
                            day.month == _month.month;
                        final weekendOrHoliday = _isWeekendOrHoliday(day);
                        final today = DateUtils.isSameDay(day, DateTime.now());
                        final events = _eventsForDay(day);
                        return Expanded(
                          child: InkWell(
                            onTap: () {
                              _goToDate(day);
                              _showDayDetails(day);
                            },
                            child: Container(
                              padding: EdgeInsets.all(compact ? 3 : 6),
                              decoration: BoxDecoration(
                                color: today
                                    ? _accent.withValues(alpha: .05)
                                    : _surfaceFor(context),
                                border: Border(
                                  top: row == 0
                                      ? BorderSide(color: _lineFor(context))
                                      : BorderSide.none,
                                  left: col == 0
                                      ? BorderSide(color: _lineFor(context))
                                      : BorderSide.none,
                                  right: BorderSide(color: _lineFor(context)),
                                  bottom: BorderSide(color: _lineFor(context)),
                                ),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Align(
                                    alignment: Alignment.topRight,
                                    child: Container(
                                      width: 22,
                                      height: 22,
                                      alignment: Alignment.center,
                                      decoration: BoxDecoration(
                                        color: today
                                            ? _accent
                                            : Colors.transparent,
                                        shape: BoxShape.circle,
                                      ),
                                      child: Text(
                                        day.day.toString(),
                                        style: TextStyle(
                                          color: today
                                              ? Colors.white
                                              : !currentMonth
                                              ? _mutedFor(
                                                  context,
                                                ).withValues(alpha: .58)
                                              : weekendOrHoliday
                                              ? const Color(0xFFD95A6A)
                                              : _inkFor(context),
                                          fontSize: 11,
                                          fontWeight: today || weekendOrHoliday
                                              ? FontWeight.w700
                                              : FontWeight.w500,
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Expanded(
                                    child: _CalendarDayEventList(
                                      key: ValueKey<DateTime>(day),
                                      itemCount: events.length,
                                      itemBuilder: (context, index) =>
                                          _calendarEventChip(
                                            events[index],
                                            compact,
                                            day,
                                          ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      }),
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 7),
          _selectedDayStrip(compact),
          const SizedBox(height: 6),
        ],
      ),
    );
  }

  String _calendarEventTime(CalendarEvent event, DateTime day) {
    if (event.allDay) return 'Весь день';
    final date = DateUtils.dateOnly(day);
    final startDay = DateUtils.dateOnly(event.start);
    final endDay = DateUtils.dateOnly(event.end);
    if (date == startDay) {
      final crossedDays = endDay.difference(startDay).inDays;
      return '${_clock(event.start)}–${_clock(event.end)}${crossedDays > 0 ? ' +${crossedDays.toString()}д' : ''}';
    }
    if (date == endDay) return 'до ${_clock(event.end)}';
    return 'Продолжается';
  }

  List<String> _compactCalendarTimeLines(CalendarEvent event, DateTime day) {
    if (event.allDay) return const ['Весь день'];
    final date = DateUtils.dateOnly(day);
    final startDay = DateUtils.dateOnly(event.start);
    final endDay = DateUtils.dateOnly(event.end);
    if (date == startDay) {
      return [_clock(event.start), _clock(event.end)];
    }
    if (date == endDay) return ['до', _clock(event.end)];
    return const ['Продолжается'];
  }

  Widget _calendarEventChip(CalendarEvent event, bool compact, DateTime day) {
    final category = _category(event.categoryId);
    final color = _color(category?.color ?? 0xFF5865E8);
    final time = _calendarEventTime(event, day);
    final title = event.title.trim();
    final label = title.isEmpty ? time : '$time $title';
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 2),
      padding: EdgeInsets.symmetric(horizontal: compact ? 4 : 6, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: .12),
        borderRadius: BorderRadius.circular(4),
        border: Border(left: BorderSide(color: color, width: 2)),
      ),
      child: compact
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                ..._compactCalendarTimeLines(event, day).map(
                  (line) => Text(
                    line,
                    maxLines: 1,
                    softWrap: false,
                    style: TextStyle(
                      color: color,
                      fontSize: 10.5,
                      height: 1.05,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                if (title.isNotEmpty)
                  Text(
                    title,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: color,
                      fontSize: 10.5,
                      height: 1.05,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
              ],
            )
          : Text(
              label,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: color,
                fontSize: 11,
                height: 1.08,
                fontWeight: FontWeight.w600,
              ),
            ),
    );
  }

  Widget _selectedDayStrip(bool compact) {
    final events = _eventsForDay(_selectedDay);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  '${_date(_selectedDay)} · ${events.length} ${_countWord(events.length)}',
                  style: TextStyle(
                    color: _inkFor(context),
                    fontWeight: FontWeight.w600,
                    fontSize: 12,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (!compact)
                ...events
                    .take(1)
                    .map(
                      (e) => Text(
                        e.title.isEmpty
                            ? (_category(e.categoryId)?.name ?? 'Событие')
                            : e.title,
                        style: TextStyle(
                          color: _mutedFor(context),
                          fontSize: 11,
                        ),
                      ),
                    ),
              IconButton(
                visualDensity: VisualDensity.compact,
                onPressed: () => _showDayDetails(_selectedDay),
                icon: const Icon(Icons.open_in_new_rounded, color: _accent),
                tooltip: 'Подробности дня',
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _countWord(int count) {
    if (count % 10 == 1 && count % 100 != 11) return 'событие';
    if (count % 10 >= 2 &&
        count % 10 <= 4 &&
        (count % 100 < 12 || count % 100 > 14))
      return 'события';
    return 'событий';
  }

  Future<void> _showDayDetails(DateTime day) async {
    var activeDay = DateUtils.dateOnly(day);
    var horizontalDrag = 0.0;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetContext) => StatefulBuilder(
        builder: (sheetContext, update) {
          final events = _eventsForDay(activeDay);

          void changeDay(int offset) {
            activeDay = activeDay.add(Duration(days: offset));
            update(() {});
            _goToDate(activeDay);
          }

          Future<void> addEvent() async {
            Navigator.pop(sheetContext);
            await _waitForModalDismissal();
            if (mounted) _editEvent();
          }

          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onHorizontalDragStart: (_) => horizontalDrag = 0,
            onHorizontalDragUpdate: (details) {
              horizontalDrag += details.delta.dx;
            },
            onHorizontalDragEnd: (_) {
              if (horizontalDrag.abs() < 45) return;
              changeDay(horizontalDrag < 0 ? 1 : -1);
              horizontalDrag = 0;
            },
            child: SafeArea(
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  16,
                  0,
                  16,
                  MediaQuery.viewInsetsOf(sheetContext).bottom + 18,
                ),
                child: SizedBox(
                  height: MediaQuery.sizeOf(sheetContext).height * .72,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          IconButton(
                            tooltip: 'Предыдущий день',
                            onPressed: () => changeDay(-1),
                            icon: const Icon(Icons.chevron_left_rounded),
                          ),
                          Expanded(
                            child: Center(
                              child: Text(
                                _date(activeDay),
                                style: TextStyle(
                                  color: _inkFor(sheetContext),
                                  fontSize: 20,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                          IconButton(
                            tooltip: 'Следующий день',
                            onPressed: () => changeDay(1),
                            icon: const Icon(Icons.chevron_right_rounded),
                          ),
                          IconButton(
                            onPressed: addEvent,
                            icon: const Icon(
                              Icons.add_circle_outline,
                              color: _accent,
                            ),
                            tooltip: 'Добавить событие',
                          ),
                        ],
                      ),
                      Center(
                        child: Text(
                          'Свайпните влево или вправо, чтобы открыть соседний день',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: _mutedFor(sheetContext),
                            fontSize: 11,
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Expanded(
                        child: events.isEmpty
                            ? Center(
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.event_available_outlined,
                                      size: 40,
                                      color: _mutedFor(sheetContext),
                                    ),
                                    const SizedBox(height: 8),
                                    const Text(
                                      'На этот день пока ничего не запланировано',
                                    ),
                                    const SizedBox(height: 12),
                                    FilledButton.icon(
                                      onPressed: addEvent,
                                      icon: const Icon(Icons.add),
                                      label: const Text('Добавить событие'),
                                    ),
                                  ],
                                ),
                              )
                            : ListView.separated(
                                itemCount: events.length,
                                separatorBuilder: (_, _) =>
                                    const SizedBox(height: 8),
                                itemBuilder: (context, index) => _eventTile(
                                  events[index],
                                  detailed: true,
                                  day: activeDay,
                                ),
                              ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _eventTile(
    CalendarEvent event, {
    bool detailed = false,
    DateTime? day,
  }) {
    final category = _category(event.categoryId);
    final color = _color(category?.color ?? 0xFF5865E8);
    final timeLabel = event.allDay
        ? 'Весь день'
        : '${_clock(event.start)}–${_clock(event.end)}';
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => _editEvent(existing: event),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 4,
                height: detailed ? 54 : 42,
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
              const SizedBox(width: 11),
              SizedBox(
                width: 96,
                child: Text(
                  timeLabel,
                  style: TextStyle(
                    color: color,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      event.title.trim().isEmpty
                          ? (category?.name ?? 'Событие')
                          : event.title.trim(),
                      style: TextStyle(
                        color: _inkFor(context),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      category?.name ?? 'Категория удалена',
                      style: TextStyle(
                        color: color,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (detailed && event.notes.trim().isNotEmpty) ...[
                      const SizedBox(height: 7),
                      Text(
                        event.notes,
                        style: TextStyle(
                          color: _mutedFor(context),
                          fontSize: 12,
                        ),
                      ),
                    ],
                    if (detailed && event.reminderMinutes >= 0) ...[
                      const SizedBox(height: 5),
                      Text(
                        event.allDay
                            ? 'Напоминание настроено'
                            : 'Напоминание за ${event.reminderMinutes} мин',
                        style: TextStyle(
                          color: _mutedFor(context),
                          fontSize: 11,
                        ),
                      ),
                    ],
                    if (event.taskId != null)
                      Text(
                        'Блок гибкой задачи',
                        style: TextStyle(
                          color: _mutedFor(context),
                          fontSize: 10,
                        ),
                      ),
                  ],
                ),
              ),
              if (detailed)
                PopupMenuButton<String>(
                  onSelected: (v) {
                    if (v == 'edit') _editEvent(existing: event);
                    if (v == 'delete') _deleteEvent(event, day: day);
                  },
                  itemBuilder: (_) => const [
                    PopupMenuItem(value: 'edit', child: Text('Изменить')),
                    PopupMenuItem(value: 'delete', child: Text('Удалить')),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _editEvent({CalendarEvent? existing}) async {
    if (_data.categories.isEmpty) {
      _toast('Сначала создайте категорию.');
      return;
    }
    final result = await _openEventEditor(existing);
    if (!mounted || result == null) return;
    await _waitForModalDismissal();
    if (!mounted) return;
    final events = await _applyEventEditorResult(result);
    for (final event in events) {
      await _resolveEventConflicts(event);
    }
  }

  Future<_EventEditorResult?> _openEventEditor(CalendarEvent? event) =>
      showModalBottomSheet<_EventEditorResult>(
        context: context,
        isScrollControlled: true,
        showDragHandle: true,
        builder: (_) => _EventEditor(
          categories: _data.categories,
          day: event?.start ?? _selectedDay,
          event: event,
        ),
      );

  Future<List<CalendarEvent>> _applyEventEditorResult(
    _EventEditorResult result,
  ) async {
    final event = result.event;
    final events = result.dailyOccurrences ? _dailyOccurrences(event) : [event];
    if (result.dailyOccurrences) {
      final oldIndex = _data.events.indexWhere((item) => item.id == event.id);
      if (oldIndex >= 0) {
        _data.events.removeAt(oldIndex);
        await _store.cancel(_alarmId('event-${event.id}'));
      }
    }
    for (var index = 0; index < events.length; index++) {
      await _saveEvent(events[index], requestPermission: index == 0);
    }
    return events;
  }

  Future<void> _saveEvent(
    CalendarEvent event, {
    bool requestPermission = true,
  }) async {
    final index = _data.events.indexWhere((e) => e.id == event.id);
    if (index >= 0)
      _data.events[index] = event;
    else
      _data.events.add(event);
    await _scheduleReminder(event, requestPermission: requestPermission);
    _changed();
  }

  bool _intersects(CalendarEvent a, CalendarEvent b) {
    var dayA = DateUtils.dateOnly(a.start);
    var dayB = DateUtils.dateOnly(b.start);
    var day = dayA.isAfter(dayB) ? dayA : dayB;
    final lastA = DateUtils.dateOnly(a.end);
    final lastB = DateUtils.dateOnly(b.end);
    final lastDay = lastA.isBefore(lastB) ? lastA : lastB;
    while (!day.isAfter(lastDay)) {
      if (a.occursOn(day) && b.occursOn(day)) {
        final nextDay = day.add(const Duration(days: 1));
        final startA = a.allDay || a.start.isBefore(day) ? day : a.start;
        final startB = b.allDay || b.start.isBefore(day) ? day : b.start;
        final endA = a.allDay || a.end.isAfter(nextDay) ? nextDay : a.end;
        final endB = b.allDay || b.end.isAfter(nextDay) ? nextDay : b.end;
        if (startA.isBefore(endB) && endA.isAfter(startB)) return true;
      }
      day = day.add(const Duration(days: 1));
    }
    return false;
  }

  Future<void> _resolveEventConflicts(CalendarEvent proposed) async {
    final handled = <String>{};
    var current = proposed;
    while (mounted) {
      final conflicts =
          _data.events
              .where(
                (event) =>
                    event.id != current.id &&
                    !handled.contains(event.id) &&
                    _intersects(event, current),
              )
              .toList()
            ..sort((a, b) => a.start.compareTo(b.start));
      if (conflicts.isEmpty) return;
      final conflict = conflicts.first;
      FlexibleTask? task;
      for (final item in _data.tasks) {
        if (item.id == conflict.taskId) {
          task = item;
          break;
        }
      }
      if (!mounted) return;
      final choice = await showDialog<String>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Пересечение в календаре'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${_date(conflict.start)} · ${_clock(conflict.start)}–${_clock(conflict.end)}',
              ),
              Text(
                'Новый блок: ${current.title.trim().isEmpty ? 'Событие' : current.title}',
              ),
              Text(
                'Уже запланировано: ${conflict.title.trim().isEmpty ? 'Задача' : conflict.title}',
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: () => Navigator.pop(dialogContext, 'new'),
                  child: const Text('Изменить новое событие'),
                ),
              ),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: () => Navigator.pop(dialogContext, 'old'),
                  child: const Text('Изменить запланированный блок'),
                ),
              ),
              if (task != null && task.allowReschedule)
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.tonal(
                    onPressed: () => Navigator.pop(dialogContext, 'replan'),
                    child: const Text('Подобрать другое время задаче'),
                  ),
                ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, 'keep'),
              child: const Text('Оставить пересечение'),
            ),
          ],
        ),
      );
      if (choice == null || choice == 'keep') {
        handled.add(conflict.id);
      } else if (choice == 'new') {
        final edited = await _openEventEditor(current);
        if (edited == null) {
          handled.add(conflict.id);
        } else {
          final updated = await _applyEventEditorResult(edited);
          if (updated.length == 1) {
            current = updated.single;
            handled.clear();
          } else {
            for (final event in updated) {
              await _resolveEventConflicts(event);
            }
            return;
          }
        }
      } else if (choice == 'old') {
        final edited = await _openEventEditor(conflict);
        if (edited != null) {
          await _applyEventEditorResult(edited);
        }
        handled.add(conflict.id);
      } else if (choice == 'replan' && task != null) {
        await _planTask(task, replaceExisting: true);
        handled.add(conflict.id);
      }
    }
  }

  Future<void> _deleteEvent(CalendarEvent event, {DateTime? day}) async {
    final targetDay = DateUtils.dateOnly(day ?? _selectedDay);
    final title = event.title.isEmpty
        ? _category(event.categoryId)?.name ?? 'Событие'
        : event.title;
    final occurrences = <DateTime>[];
    var cursor = DateUtils.dateOnly(event.start);
    final lastDay = DateUtils.dateOnly(event.end);
    while (!cursor.isAfter(lastDay)) {
      if (event.occursOn(cursor)) occurrences.add(cursor);
      cursor = cursor.add(const Duration(days: 1));
    }
    if (!mounted) return;
    String? action;
    if (occurrences.length > 1) {
      action = await showDialog<String>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Удалить событие?'),
          content: Text('«$title» запланировано на несколько дней.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, 'cancel'),
              child: const Text('Отмена'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(ctx, 'day'),
              child: const Text('Только этот день'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, 'all'),
              child: const Text('Удалить полностью'),
            ),
          ],
        ),
      );
    } else {
      final confirmed = await _confirm(
        'Удалить событие?',
        '«$title» будет удалено.',
      );
      action = confirmed == true ? 'all' : 'cancel';
    }
    if (action == null || action == 'cancel') return;
    final index = _data.events.indexWhere((e) => e.id == event.id);
    if (index < 0) return;
    if (action == 'day' && occurrences.length > 1) {
      final excluded = [...event.excludedDates, targetDay];
      _data.events[index] = event.copyWith(excludedDates: excluded);
      if (targetDay == DateUtils.dateOnly(event.start)) {
        await _store.cancel(_alarmId('event-${event.id}'));
      }
    } else {
      _data.events.removeAt(index);
      await _store.cancel(_alarmId('event-${event.id}'));
    }
    if (!mounted) return;
    _changed();
    if (Navigator.of(context).canPop()) Navigator.of(context).pop();
  }

  Future<bool?> _confirm(String title, String message) => showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Отмена'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, true),
          child: const Text('Удалить'),
        ),
      ],
    ),
  );

  Widget _tasksPage() {
    final tasks = [..._data.tasks]
      ..sort((a, b) => a.deadline.compareTo(b.deadline));
    return tasks.isEmpty
        ? _empty(
            'Гибких задач пока нет',
            'Задайте срок и длительность — приложение предложит свободные интервалы.',
            Icons.task_alt_rounded,
            'Создать задачу',
            _createTask,
          )
        : ListView(
            padding: const EdgeInsets.fromLTRB(12, 4, 12, 88),
            children: [
              Align(
                alignment: Alignment.centerRight,
                child: FilledButton.icon(
                  onPressed: _createTask,
                  icon: const Icon(Icons.add_task_rounded),
                  label: const Text('Новая задача'),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Планирование до срока',
                style: TextStyle(color: _mutedFor(context), fontSize: 13),
              ),
              const SizedBox(height: 10),
              ...tasks.map((task) {
                final blocks = _data.events
                    .where((e) => e.taskId == task.id)
                    .toList();
                final booked = blocks.fold(0, (n, e) => n + e.durationMinutes);
                final left = (task.durationMinutes - booked).clamp(
                  0,
                  task.durationMinutes,
                );
                return Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                task.title.isEmpty
                                    ? 'Задача без названия'
                                    : task.title,
                                style: TextStyle(
                                  color: _inkFor(context),
                                  fontWeight: FontWeight.w700,
                                  fontSize: 16,
                                ),
                              ),
                            ),
                            Checkbox(
                              value: task.completed,
                              onChanged: (v) => _completeTask(task, v == true),
                            ),
                          ],
                        ),
                        Text(
                          'Срок: ${_date(task.deadline)} · Нужно ${_duration(task.durationMinutes)}',
                          style: TextStyle(
                            color: _mutedFor(context),
                            fontSize: 12,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          'Категория: ${_category(task.categoryId)?.name ?? 'Другое'}',
                          style: TextStyle(
                            color: _color(
                              _category(task.categoryId)?.color ?? 0xFF8A65D6,
                            ),
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 8),
                        LinearProgressIndicator(
                          value: task.durationMinutes == 0
                              ? 0
                              : (booked / task.durationMinutes).clamp(0.0, 1.0),
                          minHeight: 6,
                          borderRadius: BorderRadius.circular(4),
                          color: _accent,
                          backgroundColor: const Color(0xFFE9EBF3),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          left == 0
                              ? 'Всё время распределено'
                              : 'Осталось распределить ${_duration(left)} · ${blocks.length} блоков',
                          style: TextStyle(
                            color: _mutedFor(context),
                            fontSize: 11,
                          ),
                        ),
                        if (task.notes.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 6),
                            child: Text(
                              task.notes,
                              style: TextStyle(
                                color: _mutedFor(context),
                                fontSize: 12,
                              ),
                            ),
                          ),
                        Wrap(
                          spacing: 4,
                          children: [
                            if (!task.completed)
                              TextButton.icon(
                                onPressed: () => _planTask(
                                  task,
                                  replaceExisting: blocks.isNotEmpty,
                                ),
                                icon: const Icon(
                                  Icons.auto_awesome_outlined,
                                  size: 18,
                                ),
                                label: Text(
                                  blocks.isEmpty
                                      ? 'Подобрать время'
                                      : 'Перераспределить',
                                ),
                              ),
                            TextButton.icon(
                              onPressed: () => _editTask(task),
                              icon: const Icon(Icons.edit_outlined, size: 18),
                              label: const Text('Изменить'),
                            ),
                            TextButton.icon(
                              onPressed: () => _deleteTask(task),
                              icon: const Icon(Icons.delete_outline, size: 18),
                              label: const Text('Удалить'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              }),
            ],
          );
  }

  Widget _empty(
    String title,
    String subtitle,
    IconData icon,
    String action,
    VoidCallback onPressed,
  ) => Center(
    child: Padding(
      padding: const EdgeInsets.all(26),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 48, color: const Color(0xFFADB3C0)),
          const SizedBox(height: 12),
          Text(
            title,
            style: TextStyle(
              color: _inkFor(context),
              fontWeight: FontWeight.w700,
              fontSize: 17,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: TextStyle(color: _mutedFor(context), fontSize: 13),
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: onPressed,
            icon: const Icon(Icons.add),
            label: Text(action),
          ),
        ],
      ),
    ),
  );

  String _duration(int minutes) {
    final hours = minutes ~/ 60;
    final min = minutes % 60;
    if (hours == 0) return '$min мин';
    if (min == 0) return '$hours ч';
    return '$hours ч $min мин';
  }

  Future<void> _createTask() async => _editTask();

  Future<void> _editTask([FlexibleTask? existing]) async {
    final categories = List<EventCategory>.unmodifiable(_data.categories);
    final categoryId =
        categories.any((category) => category.id == existing?.categoryId)
        ? existing!.categoryId
        : categories
              .firstWhere(
                (category) => category.kind == CategoryKind.other,
                orElse: () => categories.first,
              )
              .id;
    final result = await showModalBottomSheet<FlexibleTask>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _TaskEditor(
        task: existing,
        categories: categories,
        initialCategoryId: categoryId,
        dateLabel: _date,
      ),
    );
    if (!mounted || result == null) return;
    await _waitForModalDismissal();
    if (!mounted) return;
    final i = _data.tasks.indexWhere((t) => t.id == result.id);
    if (i < 0)
      _data.tasks.add(result);
    else
      _data.tasks[i] = result;
    await _scheduleTaskReminder(result);
    _changed();
    await _planTask(
      result,
      replaceExisting: i >= 0 && _data.events.any((e) => e.taskId == result.id),
    );
  }

  Future<void> _scheduleTaskReminder(
    FlexibleTask task, {
    bool requestPermission = true,
  }) async {
    final id = _alarmId('task-${task.id}');
    await _store.cancel(id);
    if (task.reminderMinutesBefore < 0) {
      return;
    }
    final at = task.deadline.subtract(
      Duration(minutes: task.reminderMinutesBefore),
    );
    if (!at.isAfter(DateTime.now())) return;
    if (requestPermission) {
      if (!await _ensureNotifications()) {
        _toast('Разрешите уведомления в Android, чтобы получать напоминания.');
        return;
      }
      await _ensureExactAlarmAccess();
    }
    await _store.schedule(
      id,
      at,
      task.title.isEmpty ? 'Срок задачи' : task.title,
      'Наступает срок выполнения задачи',
    );
  }

  Future<void> _planTask(
    FlexibleTask task, {
    bool replaceExisting = false,
    List<CalendarEvent> additionalBusy = const [],
  }) async {
    final currentBlocks = _data.events
        .where((e) => e.taskId == task.id)
        .toList();
    final alreadyBooked = currentBlocks.fold(
      0,
      (n, e) => n + e.durationMinutes,
    );
    final need = currentBlocks.isEmpty || replaceExisting
        ? task.durationMinutes
        : (task.durationMinutes - alreadyBooked).clamp(0, task.durationMinutes);
    if (need == 0) {
      _toast('Длительность задачи уже полностью распределена.');
      return;
    }
    final slots = suggestTaskSlots(
      now: DateTime.now(),
      deadline: task.deadline,
      requiredMinutes: need,
      events: [
        ..._data.events.where(
          (event) => !replaceExisting || event.taskId != task.id,
        ),
        ...additionalBusy,
      ],
    );
    if (slots.isEmpty) {
      _toast(
        'Не найдено достаточно свободного времени до срока. Попробуйте увеличить срок или изменить расписание.',
      );
      return;
    }
    final selection = await showDialog<Map<int, int>>(
      context: context,
      builder: (_) => _TaskSlotsDialog(
        slots: slots,
        need: need,
        requireExactTotal: replaceExisting,
        dateLabel: _date,
        timeLabel: _clock,
      ),
    );
    if (selection == null || selection.isEmpty) return;
    await _waitForModalDismissal();
    if (!mounted) return;
    if (replaceExisting && currentBlocks.isNotEmpty)
      _data.events.removeWhere((e) => e.taskId == task.id);
    for (final index in selection.keys.toList()..sort()) {
      final slot = slots[index];
      final duration = selection[index]!;
      _data.events.add(
        CalendarEvent(
          id: newId(),
          start: slot.start,
          end: slot.start.add(Duration(minutes: duration)),
          categoryId: task.categoryId,
          title: task.title,
          fixed: false,
          taskId: task.id,
        ),
      );
    }
    _changed();
    _toast('Выбранные интервалы добавлены в календарь.');
  }

  Future<void> _deleteTask(FlexibleTask task) async {
    final sure = await _confirm(
      'Удалить задачу?',
      'Запланированные блоки этой задачи также будут удалены.',
    );
    if (sure != true) return;
    _data.tasks.removeWhere((t) => t.id == task.id);
    _data.events.removeWhere((e) => e.taskId == task.id);
    await _store.cancel(_alarmId('task-${task.id}'));
    _changed();
  }

  Future<void> _completeTask(FlexibleTask task, bool completed) async {
    final index = _data.tasks.indexWhere((item) => item.id == task.id);
    if (index < 0) return;
    _data.tasks[index] = task.copyWith(completed: completed);
    if (completed) {
      final now = DateTime.now();
      _data.events.removeWhere(
        (event) => event.taskId == task.id && !event.start.isBefore(now),
      );
      await _store.cancel(_alarmId('task-${task.id}'));
    } else {
      await _scheduleTaskReminder(_data.tasks[index]);
    }
    _changed();
  }

  Widget _categoriesPage() => ListView(
    padding: const EdgeInsets.fromLTRB(12, 4, 12, 28),
    children: [
      Align(
        alignment: Alignment.centerRight,
        child: FilledButton.icon(
          onPressed: () => _editCategory(),
          icon: const Icon(Icons.add_rounded),
          label: const Text('Новая категория'),
        ),
      ),
      const SizedBox(height: 6),
      Text(
        'Цвет и тип категории управляют отображением и расчётами. Категорий каждого типа может быть несколько.',
        style: TextStyle(color: _mutedFor(context), fontSize: 13),
      ),
      const SizedBox(height: 12),
      ...CategoryKind.values.map((kind) {
        final list = _data.categories.where((c) => c.kind == kind).toList();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 13, 4, 6),
              child: Text(
                kindLabel(kind),
                style: TextStyle(
                  color: _inkFor(context),
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            ...list.map(
              (category) => Card(
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: _color(category.color),
                    radius: 11,
                  ),
                  title: Text(
                    category.name,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(
                    kind == CategoryKind.work
                        ? '${category.hourlyRate.toStringAsFixed(0)} ₽/ч · перерыв ${category.breakCountsAsWork ? 'учитывается' : 'вычитается'}'
                        : kindLabel(category.kind),
                  ),
                  trailing: PopupMenuButton<String>(
                    onSelected: (v) {
                      if (v == 'edit') _editCategory(category);
                      if (v == 'delete') _deleteCategory(category);
                    },
                    itemBuilder: (_) => const [
                      PopupMenuItem(value: 'edit', child: Text('Изменить')),
                      PopupMenuItem(value: 'delete', child: Text('Удалить')),
                    ],
                  ),
                ),
              ),
            ),
          ],
        );
      }),
      const SizedBox(height: 14),
      Card(
        child: const ListTile(
          leading: Icon(Icons.lock_outline_rounded, color: _accent),
          title: Text('Данные хранятся на устройстве'),
          subtitle: Text(
            'Без учётной записи, облачной синхронизации, рекламы и аналитики. Автоматическая резервная копия отключена.',
          ),
        ),
      ),
    ],
  );

  Future<void> _editCategory([EventCategory? existing]) async {
    final defaultColor =
        existing?.color ?? _palette[_data.categories.length % _palette.length];
    final result = await showDialog<EventCategory>(
      context: context,
      builder: (_) =>
          _CategoryEditor(existing: existing, defaultColor: defaultColor),
    );
    if (!mounted || result == null) return;
    await _waitForModalDismissal();
    if (!mounted) return;
    final i = _data.categories.indexWhere((c) => c.id == result.id);
    if (i < 0)
      _data.categories.add(result);
    else
      _data.categories[i] = result;
    _changed();
  }

  Future<void> _deleteCategory(EventCategory category) async {
    if (_data.events.any((e) => e.categoryId == category.id) ||
        _data.tasks.any((task) => task.categoryId == category.id)) {
      _toast('Сначала измените категорию у связанных событий и задач.');
      return;
    }
    final sure = await _confirm(
      'Удалить категорию?',
      'Категория «${category.name}» будет удалена.',
    );
    if (sure == true) {
      _data.categories.remove(category);
      if (_data.categories.isEmpty)
        _data.categories.addAll(PlannerState.starterCategories());
      _changed();
    }
  }

  Widget _statisticsPage() {
    final workCategories = _data.categories
        .where((c) => c.kind == CategoryKind.work)
        .toList();
    final byCategory = <String, (int, double)>{};
    for (final category in workCategories) {
      var minutes = 0;
      for (final event in _data.events.where(
        (e) =>
            e.categoryId == category.id &&
            e.start.year == _month.year &&
            e.start.month == _month.month &&
            !e.allDay &&
            e.taskId == null,
      )) {
        minutes +=
            event.durationMinutes -
            (category.breakCountsAsWork
                    ? 0
                    : (event.breakMinutes > 0
                          ? event.breakMinutes
                          : category.defaultBreakMinutes))
                .clamp(0, event.durationMinutes);
      }
      byCategory[category.id] = (minutes, minutes / 60 * category.hourlyRate);
    }
    final totalMinutes = byCategory.values.fold<int>(0, (sum, v) => sum + v.$1);
    final totalPay = byCategory.values.fold<double>(0, (sum, v) => sum + v.$2);
    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 4, 14, 28),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                IconButton(
                  onPressed: () => setState(
                    () => _month = DateTime(_month.year, _month.month - 1),
                  ),
                  icon: const Icon(Icons.chevron_left),
                ),
                Expanded(
                  child: Center(
                    child: Text(
                      '${_monthNames[_month.month - 1]} ${_month.year}',
                      style: TextStyle(
                        color: _inkFor(context),
                        fontWeight: FontWeight.w700,
                        fontSize: 17,
                      ),
                    ),
                  ),
                ),
                IconButton(
                  onPressed: () => setState(
                    () => _month = DateTime(_month.year, _month.month + 1),
                  ),
                  icon: const Icon(Icons.chevron_right),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _statCard(
                'Рабочее время',
                _duration(totalMinutes),
                Icons.work_outline_rounded,
              ),
            ),
            const SizedBox(width: 9),
            Expanded(
              child: _statCard(
                'Оценка дохода',
                '${totalPay.toStringAsFixed(0)} ₽',
                Icons.payments_outlined,
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        Text(
          'По каждой работе',
          style: TextStyle(
            color: _inkFor(context),
            fontSize: 17,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 8),
        if (workCategories.isEmpty)
          _empty(
            'Рабочих категорий пока нет',
            'Добавьте категорию типа «Работа» и укажите ставку.',
            Icons.work_outline,
            'Создать категорию',
            _editCategory,
          )
        else
          ...workCategories.map((c) {
            final result = byCategory[c.id] ?? (0, 0.0);
            return Card(
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: _color(c.color),
                  child: const Icon(
                    Icons.work_outline,
                    color: Colors.white,
                    size: 18,
                  ),
                ),
                title: Text(
                  c.name,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                subtitle: Text(
                  '${_duration(result.$1)} · ставка ${c.hourlyRate.toStringAsFixed(0)} ₽/ч',
                ),
                trailing: Text(
                  '${result.$2.toStringAsFixed(0)} ₽',
                  style: const TextStyle(
                    color: _accent,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            );
          }),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Text(
              'Суммы являются оценкой по введённой ставке. В статистику включаются только категории типа «Работа»; учёба и личные дела не увеличивают доход.',
              style: TextStyle(color: _mutedFor(context), fontSize: 12),
            ),
          ),
        ),
      ],
    );
  }

  Widget _statCard(String label, String value, IconData icon) => Card(
    child: Padding(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: _accent),
          const SizedBox(height: 10),
          Text(
            value,
            style: TextStyle(
              color: _inkFor(context),
              fontSize: 20,
              fontWeight: FontWeight.w700,
            ),
          ),
          Text(
            label,
            style: TextStyle(color: _mutedFor(context), fontSize: 11),
          ),
        ],
      ),
    ),
  );
}

class _CategoryEditor extends StatefulWidget {
  const _CategoryEditor({required this.defaultColor, this.existing});

  final EventCategory? existing;
  final int defaultColor;

  @override
  State<_CategoryEditor> createState() => _CategoryEditorState();
}

class _CategoryEditorState extends State<_CategoryEditor> {
  late final _name = TextEditingController(text: widget.existing?.name ?? '');
  late final _rate = TextEditingController(
    text: widget.existing?.hourlyRate.toStringAsFixed(0) ?? '',
  );
  late final _breakValue = TextEditingController(
    text: '${widget.existing?.defaultBreakMinutes ?? 0}',
  );
  late CategoryKind _kind = widget.existing?.kind ?? CategoryKind.work;
  late int _colorValue = widget.defaultColor;
  late bool _breakCounts = widget.existing?.breakCountsAsWork ?? false;

  @override
  void dispose() {
    _name.dispose();
    _rate.dispose();
    _breakValue.dispose();
    super.dispose();
  }

  void _save() {
    final label = _name.text.trim();
    if (label.isEmpty) return;
    Navigator.pop(
      context,
      EventCategory(
        id: widget.existing?.id ?? newId(),
        name: label,
        color: _colorValue,
        kind: _kind,
        hourlyRate: double.tryParse(_rate.text.replaceAll(',', '.')) ?? 0,
        defaultBreakMinutes: int.tryParse(_breakValue.text) ?? 0,
        breakCountsAsWork: _breakCounts,
      ),
    );
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(
      widget.existing == null ? 'Новая категория' : 'Изменить категорию',
    ),
    content: SizedBox(
      width: 420,
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _name,
              autofocus: true,
              decoration: const InputDecoration(labelText: 'Название'),
            ),
            const SizedBox(height: 10),
            DropdownButtonFormField<CategoryKind>(
              initialValue: _kind,
              decoration: const InputDecoration(labelText: 'Тип учёта'),
              items: CategoryKind.values
                  .map(
                    (kind) => DropdownMenuItem(
                      value: kind,
                      child: Text(kindLabel(kind)),
                    ),
                  )
                  .toList(),
              onChanged: (value) {
                if (value != null) setState(() => _kind = value);
              },
            ),
            const SizedBox(height: 12),
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Цвет',
                style: Theme.of(context).textTheme.labelLarge,
              ),
            ),
            Wrap(
              spacing: 8,
              children: _palette
                  .map(
                    (value) => InkWell(
                      onTap: () => setState(() => _colorValue = value),
                      child: Container(
                        width: 33,
                        height: 33,
                        margin: const EdgeInsets.only(top: 8),
                        decoration: BoxDecoration(
                          color: _color(value),
                          shape: BoxShape.circle,
                          border: _colorValue == value
                              ? Border.all(color: _inkFor(context), width: 3)
                              : null,
                        ),
                      ),
                    ),
                  )
                  .toList(),
            ),
            if (_kind == CategoryKind.work) ...[
              const SizedBox(height: 12),
              TextField(
                controller: _rate,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: const InputDecoration(
                  labelText: 'Ставка, ₽ за час',
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _breakValue,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Перерыв по умолчанию, минут',
                ),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Учитывать перерыв как рабочее время'),
                value: _breakCounts,
                onChanged: (value) {
                  setState(() => _breakCounts = value);
                },
              ),
            ],
          ],
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Отмена'),
      ),
      FilledButton(onPressed: _save, child: const Text('Сохранить')),
    ],
  );
}

class _TaskEditor extends StatefulWidget {
  const _TaskEditor({
    required this.categories,
    required this.initialCategoryId,
    required this.dateLabel,
    this.task,
  });

  final List<EventCategory> categories;
  final String initialCategoryId;
  final String Function(DateTime) dateLabel;
  final FlexibleTask? task;

  @override
  State<_TaskEditor> createState() => _TaskEditorState();
}

class _TaskEditorState extends State<_TaskEditor> {
  late final _title = TextEditingController(text: widget.task?.title ?? '');
  late final _notes = TextEditingController(text: widget.task?.notes ?? '');
  late final _hours = TextEditingController(
    text: ((widget.task?.durationMinutes ?? 120) ~/ 60).toString(),
  );
  late final _minutes = TextEditingController(
    text: ((widget.task?.durationMinutes ?? 120) % 60).toString(),
  );
  late DateTime _deadline =
      widget.task?.deadline ?? DateTime.now().add(const Duration(days: 7));
  late String _categoryId = widget.initialCategoryId;
  late bool _allowMove = widget.task?.allowReschedule ?? true;
  late int _reminder = widget.task?.reminderMinutesBefore ?? -1;

  @override
  void dispose() {
    _title.dispose();
    _notes.dispose();
    _hours.dispose();
    _minutes.dispose();
    super.dispose();
  }

  Future<void> _chooseDeadline() async {
    final today = DateUtils.dateOnly(DateTime.now());
    final selectedDay = DateUtils.dateOnly(_deadline);
    final firstDate = selectedDay.isBefore(today) ? selectedDay : today;
    final date = await showDatePicker(
      context: context,
      initialDate: _deadline,
      firstDate: firstDate,
      lastDate: today.add(const Duration(days: 3650)),
    );
    if (date == null || !mounted) return;
    setState(() {
      _deadline = DateTime(date.year, date.month, date.day, 23, 59);
    });
  }

  void _save() {
    final totalMinutes =
        (int.tryParse(_hours.text) ?? 0) * 60 +
        (int.tryParse(_minutes.text) ?? 0);
    if (totalMinutes < 15) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Укажите длительность не менее 15 минут.'),
        ),
      );
      return;
    }

    Navigator.pop(
      context,
      FlexibleTask(
        id: widget.task?.id ?? newId(),
        title: _title.text.trim(),
        deadline: _deadline,
        durationMinutes: totalMinutes,
        notes: _notes.text.trim(),
        allowReschedule: _allowMove,
        completed: widget.task?.completed ?? false,
        reminderMinutesBefore: _reminder,
        categoryId: _categoryId,
      ),
    );
  }

  @override
  Widget build(BuildContext context) => SafeArea(
    child: Padding(
      padding: EdgeInsets.fromLTRB(
        18,
        8,
        18,
        MediaQuery.viewInsetsOf(context).bottom + 18,
      ),
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * .78,
        child: Column(
          children: [
            Text(
              widget.task == null ? 'Новая гибкая задача' : 'Изменить задачу',
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 19),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: ListView(
                children: [
                  TextField(
                    controller: _title,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: const InputDecoration(
                      labelText: 'Название (необязательно)',
                    ),
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    initialValue: _categoryId,
                    decoration: const InputDecoration(
                      labelText: 'Категория задачи',
                    ),
                    items: widget.categories
                        .map(
                          (category) => DropdownMenuItem(
                            value: category.id,
                            child: Row(
                              children: [
                                CircleAvatar(
                                  radius: 6,
                                  backgroundColor: _color(category.color),
                                ),
                                const SizedBox(width: 8),
                                Text(category.name),
                              ],
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: (value) {
                      if (value != null) {
                        setState(() => _categoryId = value);
                      }
                    },
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _hours,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(labelText: 'Часы'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: _minutes,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'Минуты',
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    onPressed: _chooseDeadline,
                    icon: const Icon(Icons.event),
                    label: Text('Срок: ${widget.dateLabel(_deadline)}'),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _notes,
                    minLines: 2,
                    maxLines: 3,
                    decoration: const InputDecoration(
                      labelText: 'Заметка (необязательно)',
                    ),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text(
                      'Разрешить перенос запланированных блоков',
                    ),
                    value: _allowMove,
                    onChanged: (value) {
                      setState(() => _allowMove = value);
                    },
                  ),
                  DropdownButtonFormField<int>(
                    initialValue: _reminder,
                    decoration: const InputDecoration(
                      labelText: 'Напомнить о сроке',
                    ),
                    items: const [
                      DropdownMenuItem(value: -1, child: Text('Не напоминать')),
                      DropdownMenuItem(value: 0, child: Text('В срок')),
                      DropdownMenuItem(value: 60, child: Text('За 1 час')),
                      DropdownMenuItem(value: 1440, child: Text('За день')),
                    ],
                    onChanged: (value) {
                      if (value != null) setState(() => _reminder = value);
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            FilledButton.icon(
              onPressed: _save,
              icon: const Icon(Icons.check),
              label: const Text('Сохранить задачу'),
            ),
          ],
        ),
      ),
    ),
  );
}

class _CalendarDayEventList extends StatefulWidget {
  const _CalendarDayEventList({
    super.key,
    required this.itemCount,
    required this.itemBuilder,
  });

  final int itemCount;
  final IndexedWidgetBuilder itemBuilder;

  @override
  State<_CalendarDayEventList> createState() => _CalendarDayEventListState();
}

class _CalendarDayEventListState extends State<_CalendarDayEventList> {
  final ScrollController _controller = ScrollController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scrollbar(
    controller: _controller,
    child: ListView.builder(
      controller: _controller,
      primary: false,
      padding: EdgeInsets.zero,
      itemCount: widget.itemCount,
      itemBuilder: widget.itemBuilder,
    ),
  );
}

String _formatHoursInput(int minutes) {
  final value = (minutes / 60).toStringAsFixed(2);
  return value
      .replaceFirst(RegExp(r'0+$'), '')
      .replaceFirst(RegExp(r'\.$'), '')
      .replaceAll('.', ',');
}

String _formatHoursLabel(int minutes) => '${_formatHoursInput(minutes)} ч';

int? _parseHoursInput(String text) {
  final value = double.tryParse(text.trim().replaceAll(',', '.'));
  if (value == null || !value.isFinite || value <= 0) return null;
  return (value * 60).round();
}

class _MonthPickerDialog extends StatefulWidget {
  const _MonthPickerDialog({required this.initialMonth});

  final DateTime initialMonth;

  @override
  State<_MonthPickerDialog> createState() => _MonthPickerDialogState();
}

class _MonthPickerDialogState extends State<_MonthPickerDialog> {
  late int _year = widget.initialMonth.year;

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Row(
      children: [
        IconButton(
          tooltip: 'Предыдущий год',
          onPressed: () => setState(() => _year--),
          icon: const Icon(Icons.chevron_left_rounded),
        ),
        Expanded(
          child: Center(
            child: Text(
              _year.toString(),
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ),
        IconButton(
          tooltip: 'Следующий год',
          onPressed: () => setState(() => _year++),
          icon: const Icon(Icons.chevron_right_rounded),
        ),
      ],
    ),
    content: SizedBox(
      width: 340,
      child: GridView.count(
        crossAxisCount: 3,
        mainAxisSpacing: 8,
        crossAxisSpacing: 8,
        childAspectRatio: 2.1,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        children: List.generate(12, (index) {
          final month = index + 1;
          final selected =
              _year == widget.initialMonth.year &&
              month == widget.initialMonth.month;
          final label = _monthNames[index];
          return selected
              ? FilledButton.tonal(
                  onPressed: () =>
                      Navigator.pop(context, DateTime(_year, month)),
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                )
              : OutlinedButton(
                  onPressed: () =>
                      Navigator.pop(context, DateTime(_year, month)),
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                );
        }),
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Закрыть'),
      ),
    ],
  );
}

class _TaskSlotsDialog extends StatefulWidget {
  const _TaskSlotsDialog({
    required this.slots,
    required this.need,
    required this.requireExactTotal,
    required this.dateLabel,
    required this.timeLabel,
  });

  final List<SuggestedSlot> slots;
  final int need;
  final bool requireExactTotal;
  final String Function(DateTime) dateLabel;
  final String Function(DateTime) timeLabel;

  @override
  State<_TaskSlotsDialog> createState() => _TaskSlotsDialogState();
}

class _TaskSlotsDialogState extends State<_TaskSlotsDialog> {
  late final List<TextEditingController> _controllers = List.generate(
    widget.slots.length,
    (_) => TextEditingController(),
  );
  final Set<int> _selected = {};
  final Map<int, int> _minutesByIndex = {};

  int get _totalMinutes => _minutesByIndex.values.fold(0, (a, b) => a + b);

  @override
  void dispose() {
    for (final controller in _controllers) {
      controller.dispose();
    }
    super.dispose();
  }

  void _toggleSlot(int index, bool selected) {
    final slot = widget.slots[index];
    if (!selected) {
      setState(() {
        _selected.remove(index);
        _minutesByIndex.remove(index);
        _controllers[index].clear();
      });
      return;
    }

    final sameDateAlreadySelected = _selected.any(
      (chosen) => DateUtils.isSameDay(widget.slots[chosen].start, slot.start),
    );
    if (sameDateAlreadySelected) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'На один день можно выбрать только одно свободное окно.',
          ),
        ),
      );
      return;
    }

    final remaining = widget.need - _totalMinutes;
    if (remaining <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Сначала уменьшите часы в уже выбранном дне.'),
        ),
      );
      return;
    }

    final amount = slot.minutes < remaining ? slot.minutes : remaining;
    setState(() {
      _selected.add(index);
      _minutesByIndex[index] = amount;
      _controllers[index].text = _formatHoursInput(amount);
    });
  }

  void _confirmSelection() {
    final invalid = _selected.any((index) {
      final minutes = _minutesByIndex[index];
      return minutes == null ||
          minutes < 15 ||
          minutes > widget.slots[index].minutes;
    });
    if (invalid ||
        _selected.isEmpty ||
        _totalMinutes > widget.need ||
        (widget.requireExactTotal && _totalMinutes != widget.need)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Проверьте часы: в каждом дне нужно указать доступную длительность, а при перераспределении — всю задачу.',
          ),
        ),
      );
      return;
    }
    Navigator.pop(context, Map<int, int>.of(_minutesByIndex));
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    scrollable: true,
    title: const Text('Предложенные интервалы'),
    content: SizedBox(
      width: 440,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            'Для каждого дня показано наибольшее непрерывное свободное окно. Укажите, сколько часов из него выделить задаче.',
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: MediaQuery.sizeOf(context).height * .4,
            child: ListView.builder(
              primary: false,
              itemCount: widget.slots.length,
              itemBuilder: (context, index) {
                final slot = widget.slots[index];
                return Card(
                  child: Padding(
                    padding: const EdgeInsets.all(10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.dateLabel(slot.start),
                          style: TextStyle(
                            color: _inkFor(context),
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          '${widget.timeLabel(slot.start)}–${widget.timeLabel(slot.end)} · максимум ${_formatHoursLabel(slot.minutes)} подряд',
                          style: TextStyle(
                            color: _mutedFor(context),
                            fontSize: 12,
                          ),
                        ),
                        Row(
                          children: [
                            Checkbox(
                              value: _selected.contains(index),
                              onChanged: (value) =>
                                  _toggleSlot(index, value == true),
                            ),
                            Expanded(
                              child: TextField(
                                controller: _controllers[index],
                                enabled: _selected.contains(index),
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                      decimal: true,
                                    ),
                                decoration: InputDecoration(
                                  labelText: 'Часов для задачи',
                                  suffixText: 'ч',
                                  helperText:
                                      'Не более ${_formatHoursLabel(slot.minutes)}',
                                  isDense: true,
                                ),
                                onChanged: (value) {
                                  final amount = _parseHoursInput(value);
                                  setState(() {
                                    if (amount == null) {
                                      _minutesByIndex.remove(index);
                                    } else {
                                      _minutesByIndex[index] = amount;
                                    }
                                  });
                                },
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          Text(
            'Выбрано ${_formatHoursLabel(_totalMinutes)} из ${_formatHoursLabel(widget.need)}',
            style: const TextStyle(color: _accent, fontWeight: FontWeight.w700),
          ),
        ],
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Отказаться'),
      ),
      FilledButton(
        onPressed: _confirmSelection,
        child: const Text('Добавить выбранное время'),
      ),
    ],
  );
}

class _EventEditor extends StatefulWidget {
  const _EventEditor({required this.categories, required this.day, this.event});
  final List<EventCategory> categories;
  final DateTime day;
  final CalendarEvent? event;
  @override
  State<_EventEditor> createState() => _EventEditorState();
}

class _EventEditorResult {
  const _EventEditorResult({
    required this.event,
    required this.dailyOccurrences,
  });

  final CalendarEvent event;
  final bool dailyOccurrences;
}

class _EventEditorState extends State<_EventEditor> {
  late final _title = TextEditingController(text: widget.event?.title ?? '');
  late final _notes = TextEditingController(text: widget.event?.notes ?? '');
  late DateTime _startDate =
      widget.event?.start ??
      DateTime(widget.day.year, widget.day.month, widget.day.day, 9);
  late DateTime _endDate =
      widget.event?.end ??
      DateTime(widget.day.year, widget.day.month, widget.day.day, 10);
  late String _categoryId =
      widget.event?.categoryId ?? widget.categories.first.id;
  late bool _allDay = widget.event?.allDay ?? false;
  late bool _fixed = widget.event?.fixed ?? true;
  late int _reminder = widget.event?.reminderMinutes ?? -1;
  late int _break = widget.event?.breakMinutes ?? 0;
  late bool _endDateAutoAdvanced =
      widget.event != null &&
      DateUtils.dateOnly(
            widget.event!.end,
          ).difference(DateUtils.dateOnly(widget.event!.start)).inDays ==
          1 &&
      (widget.event!.end.hour * 60 + widget.event!.end.minute) <
          (widget.event!.start.hour * 60 + widget.event!.start.minute);
  late bool _endDateManuallySet =
      widget.event != null &&
      !DateUtils.isSameDay(widget.event!.start, widget.event!.end) &&
      !_endDateAutoAdvanced;

  void _setStart(DateTime nextStart) {
    final oldDuration = _endDate.difference(_startDate).inMinutes;
    final duration = oldDuration > 0 ? oldDuration : 60;
    _startDate = nextStart;
    if (!_endDateManuallySet) {
      _endDate = _startDate.add(Duration(minutes: duration));
      _endDateAutoAdvanced = !DateUtils.isSameDay(_startDate, _endDate);
    } else if (!_endDate.isAfter(_startDate)) {
      _endDate = _startDate.add(const Duration(hours: 1));
      _endDateManuallySet = false;
      _endDateAutoAdvanced = !DateUtils.isSameDay(_startDate, _endDate);
    }
  }

  void _setEndTime(TimeOfDay time) {
    final endDay = _endDateManuallySet ? _endDate : _startDate;
    var nextEnd = DateTime(
      endDay.year,
      endDay.month,
      endDay.day,
      time.hour,
      time.minute,
    );
    if (!_endDateManuallySet && !nextEnd.isAfter(_startDate)) {
      nextEnd = nextEnd.add(const Duration(days: 1));
    }
    _endDate = nextEnd;
    _endDateAutoAdvanced =
        !_endDateManuallySet && !DateUtils.isSameDay(_startDate, _endDate);
  }

  int _singleOccurrenceDurationMinutes() {
    final start = DateTime(
      _startDate.year,
      _startDate.month,
      _startDate.day,
      _startDate.hour,
      _startDate.minute,
    );
    var end = DateTime(
      start.year,
      start.month,
      start.day,
      _endDate.hour,
      _endDate.minute,
    );
    if (!end.isAfter(start)) end = end.add(const Duration(days: 1));
    return end.difference(start).inMinutes;
  }

  @override
  void dispose() {
    _title.dispose();
    _notes.dispose();
    super.dispose();
  }

  Future<DateTime?> _pickDate(DateTime initial) => showDatePicker(
    context: context,
    initialDate: initial,
    firstDate: DateTime(2020),
    lastDate: DateTime(2100),
    locale: const Locale('ru'),
  );
  Future<TimeOfDay?> _pickTime(DateTime initial) => showTimePicker(
    context: context,
    initialTime: TimeOfDay.fromDateTime(initial),
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
      child: child!,
    ),
  );
  String _dateText(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}.${d.month.toString().padLeft(2, '0')}.${d.year}';
  String _timeText(DateTime d) =>
      '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
  String _duration(int minutes) {
    final hours = minutes ~/ 60;
    final remainder = minutes % 60;
    if (hours == 0) return '$remainder мин';
    if (remainder == 0) return '$hours ч';
    return '$hours ч $remainder мин';
  }

  @override
  Widget build(BuildContext context) {
    final selectedCategory = widget.categories.firstWhere(
      (c) => c.id == _categoryId,
    );
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          18,
          0,
          18,
          MediaQuery.viewInsetsOf(context).bottom + 20,
        ),
        child: SizedBox(
          height: MediaQuery.sizeOf(context).height * .86,
          child: Column(
            children: [
              Text(
                widget.event == null ? 'Новое событие' : 'Изменить событие',
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 12),
              Expanded(
                child: ListView(
                  children: [
                    TextField(
                      controller: _title,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: const InputDecoration(
                        labelText: 'Краткий заголовок (необязательно)',
                      ),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      initialValue: _categoryId,
                      decoration: const InputDecoration(labelText: 'Категория'),
                      items: widget.categories
                          .map(
                            (c) => DropdownMenuItem(
                              value: c.id,
                              child: Row(
                                children: [
                                  CircleAvatar(
                                    radius: 6,
                                    backgroundColor: _color(c.color),
                                  ),
                                  const SizedBox(width: 9),
                                  Text('${c.name} · ${kindLabel(c.kind)}'),
                                ],
                              ),
                            ),
                          )
                          .toList(),
                      onChanged: (v) {
                        if (v != null) setState(() => _categoryId = v);
                      },
                    ),
                    const SizedBox(height: 8),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Весь день'),
                      value: _allDay,
                      onChanged: (v) => setState(() => _allDay = v),
                    ),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () async {
                              final d = await _pickDate(_startDate);
                              if (d != null)
                                setState(() {
                                  _setStart(
                                    DateTime(
                                      d.year,
                                      d.month,
                                      d.day,
                                      _startDate.hour,
                                      _startDate.minute,
                                    ),
                                  );
                                });
                            },
                            icon: const Icon(Icons.calendar_today_outlined),
                            label: Text('С ${_dateText(_startDate)}'),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () async {
                              final d = await _pickDate(_endDate);
                              if (d != null)
                                setState(() {
                                  _endDateAutoAdvanced = false;
                                  _endDateManuallySet = true;
                                  _endDate = DateTime(
                                    d.year,
                                    d.month,
                                    d.day,
                                    _endDate.hour,
                                    _endDate.minute,
                                  );
                                });
                            },
                            icon: const Icon(Icons.event_outlined),
                            label: Text('По ${_dateText(_endDate)}'),
                          ),
                        ),
                      ],
                    ),
                    if (!_allDay) ...[
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () async {
                                final t = await _pickTime(_startDate);
                                if (t != null)
                                  setState(() {
                                    _setStart(
                                      DateTime(
                                        _startDate.year,
                                        _startDate.month,
                                        _startDate.day,
                                        t.hour,
                                        t.minute,
                                      ),
                                    );
                                  });
                              },
                              icon: const Icon(Icons.schedule),
                              label: Text('Начало ${_timeText(_startDate)}'),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () async {
                                final t = await _pickTime(_endDate);
                                if (t != null) setState(() => _setEndTime(t));
                              },
                              icon: const Icon(Icons.schedule),
                              label: Text('Конец ${_timeText(_endDate)}'),
                            ),
                          ),
                        ],
                      ),
                    ],
                    if (!_allDay &&
                        DateUtils.dateOnly(
                          _endDate,
                        ).isAfter(DateUtils.dateOnly(_startDate)) &&
                        !_endDateAutoAdvanced)
                      Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Text(
                          'На каждый выбранный день будет создан отдельный блок.',
                          style: TextStyle(
                            color: _mutedFor(context),
                            fontSize: 12,
                          ),
                        ),
                      ),
                    if (!_allDay) ...[
                      const SizedBox(height: 8),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          color: Theme.of(
                            context,
                          ).colorScheme.surfaceContainerHighest,
                          borderRadius: BorderRadius.circular(13),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.timelapse_outlined,
                              color: _accent,
                            ),
                            const SizedBox(width: 10),
                            const Text('Длительность события'),
                            const Spacer(),
                            Text(
                              _duration(_singleOccurrenceDurationMinutes()),
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                color: _inkFor(context),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 12),
                    TextField(
                      controller: _notes,
                      minLines: 2,
                      maxLines: 4,
                      decoration: const InputDecoration(
                        labelText: 'Заметка (необязательно)',
                        alignLabelWithHint: true,
                      ),
                    ),
                    const SizedBox(height: 8),
                    DropdownButtonFormField<int>(
                      initialValue: _reminder,
                      decoration: const InputDecoration(
                        labelText: 'Напоминание',
                      ),
                      items: const [
                        DropdownMenuItem(
                          value: -1,
                          child: Text('Не напоминать'),
                        ),
                        DropdownMenuItem(
                          value: 0,
                          child: Text('В момент начала'),
                        ),
                        DropdownMenuItem(value: 5, child: Text('За 5 минут')),
                        DropdownMenuItem(value: 15, child: Text('За 15 минут')),
                        DropdownMenuItem(value: 30, child: Text('За 30 минут')),
                        DropdownMenuItem(value: 60, child: Text('За 1 час')),
                      ],
                      onChanged: (v) {
                        if (v != null) setState(() => _reminder = v);
                      },
                    ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Считать событие фиксированным'),
                      subtitle: const Text(
                        'Фиксированные события блокируют интервалы для гибких задач',
                      ),
                      value: _fixed,
                      onChanged: (v) => setState(() => _fixed = v),
                    ),
                    if (selectedCategory.kind == CategoryKind.work && !_allDay)
                      TextFormField(
                        initialValue: '$_break',
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Перерыв, минут (необязательно)',
                        ),
                        onChanged: (v) => _break = int.tryParse(v) ?? 0,
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  if (widget.event != null)
                    IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.close),
                    ),
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: () {
                        final start = _allDay
                            ? DateTime(
                                _startDate.year,
                                _startDate.month,
                                _startDate.day,
                              )
                            : _startDate;
                        final end = _allDay
                            ? DateTime(
                                _endDate.year,
                                _endDate.month,
                                _endDate.day,
                                23,
                                59,
                              )
                            : _endDate;
                        if (!_allDay && !end.isAfter(start)) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                'Время окончания должно быть позже начала.',
                              ),
                            ),
                          );
                          return;
                        }
                        Navigator.pop(
                          context,
                          _EventEditorResult(
                            dailyOccurrences:
                                !_allDay &&
                                !_endDateAutoAdvanced &&
                                DateUtils.dateOnly(
                                  _endDate,
                                ).isAfter(DateUtils.dateOnly(_startDate)),
                            event: CalendarEvent(
                              id: widget.event?.id ?? newId(),
                              start: start,
                              end: end,
                              categoryId: _categoryId,
                              title: _title.text.trim(),
                              notes: _notes.text.trim(),
                              allDay: _allDay,
                              fixed: _fixed,
                              reminderMinutes: _reminder,
                              breakMinutes: _break,
                              taskId: widget.event?.taskId,
                              excludedDates:
                                  widget.event?.excludedDates ?? const [],
                            ),
                          ),
                        );
                      },
                      icon: const Icon(Icons.check),
                      label: const Text('Сохранить'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
