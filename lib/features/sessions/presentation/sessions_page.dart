import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../core/utils/formatters.dart';
import '../../../shared/models/session.dart';
import '../../../shared/models/session_student.dart';
import '../../../shared/models/calendar_settings.dart';
import '../../../shared/providers/providers.dart';

class SessionsPage extends ConsumerStatefulWidget {
  const SessionsPage({super.key});

  @override
  ConsumerState<SessionsPage> createState() => _SessionsPageState();
}

class _SessionsPageState extends ConsumerState<SessionsPage> {
  DateTime _focusedDay = DateTime.now();
  bool _isWeekView = true;

  // Filters
  String? _selectedTeacherId;
  String? _selectedStudentId;
  String? _selectedLessonId;
  String? _selectedStatus;

  bool _isProcessing = false;

  // Visual layout constants
  static const double slotHeight = 100.0;
  static const double timeColumnWidth = 50.0;

  DateTime get startOfWeek {
    final daysSinceMonday = _focusedDay.weekday - 1;
    return DateTime(_focusedDay.year, _focusedDay.month, _focusedDay.day)
        .subtract(Duration(days: daysSinceMonday));
  }

  List<DateTime> get daysInWeek =>
      List.generate(7, (i) => startOfWeek.add(Duration(days: i)));

  int _timeOfDayToMinutes(TimeOfDay t) => t.hour * 60 + t.minute;

  TimeOfDay _addMinutes(TimeOfDay t, int mins) {
    final total = _timeOfDayToMinutes(t) + mins;
    return TimeOfDay(hour: (total ~/ 60) % 24, minute: total % 60);
  }

  List<TimeOfDay> getSlotTimes(CalendarSettings settings) {
    final list = <TimeOfDay>[];
    var current = settings.startHour;
    final end = settings.endHour;

    while (_timeOfDayToMinutes(current) < _timeOfDayToMinutes(end)) {
      list.add(current);
      current = _addMinutes(current, settings.slotDurationMinutes);
    }
    return list;
  }

  @override
  void initState() {
    super.initState();
    // Run automation check on page open
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final uid = ref.read(firebaseAuthProvider).currentUser?.uid ?? 'system_admin';
      ref.read(sessionStatusAutomationServiceProvider).runCheck(uid);
    });
  }

  @override
  Widget build(BuildContext context) {
    // Faqat ekranda ko'rinayotgan kun/hafta o'qiladi.
    final rangeStart = _isWeekView
        ? startOfWeek
        : DateTime(_focusedDay.year, _focusedDay.month, _focusedDay.day);
    final visibleRange = (
      from: rangeStart,
      to: rangeStart.add(Duration(days: _isWeekView ? 7 : 1)),
    );

    final sessionsAsync = ref.watch(sessionsInRangeStreamProvider(visibleRange));
    final settingsAsync = ref.watch(calendarSettingsProvider);
    final teachersAsync = ref.watch(teachersStreamProvider);
    final studentsAsync = ref.watch(studentsStreamProvider);
    final lessonsAsync = ref.watch(lessonsStreamProvider);

    final settings = settingsAsync.value ?? CalendarSettings();

    final isMobile = MediaQuery.of(context).size.width < 900;

    return Scaffold(
      appBar: isMobile
          ? null
          : AppBar(
              title: const Text('Mashg‘ulotlar Kalendari (Teams Calendar)'),
              actions: [
                IconButton(
                  icon: const Icon(Icons.refresh),
                  onPressed: () {
                    final uid = ref.read(firebaseAuthProvider).currentUser?.uid ?? 'system_admin';
                    ref.read(sessionStatusAutomationServiceProvider).runCheck(uid);
                  },
                  tooltip: 'Kalendarni Yangilash',
                ),
                IconButton(
                  icon: const Icon(Icons.add),
                  tooltip: 'Yangi Mashg‘ulot',
                  onPressed: () => context.push('/sessions/new'),
                ),
              ],
            ),
      body: Column(
        children: [
          // Filter and Navigation Header
          _buildHeaderBar(teachersAsync, studentsAsync, lessonsAsync),
          // Calendar Grid
          Expanded(
            child: sessionsAsync.when(
              data: (sessions) => _buildCalendarGrid(sessions, settings),
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (err, stack) => Center(child: Text('Xatolik yuz berdi: $err')),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeaderBar(
    AsyncValue<dynamic> teachersAsync,
    AsyncValue<dynamic> studentsAsync,
    AsyncValue<dynamic> lessonsAsync,
  ) {
    final teachers = teachersAsync.asData?.value ?? [];
    final students = studentsAsync.asData?.value ?? [];
    final lessons = lessonsAsync.asData?.value ?? [];

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      color: Theme.of(context).cardColor,
      child: Column(
        children: [
          // Top row: Navigations and view toggles (scrollable on mobile)
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                IconButton(
                  iconSize: 20,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                  icon: const Icon(Icons.chevron_left),
                  onPressed: () {
                    setState(() {
                      _focusedDay = _focusedDay.subtract(
                        _isWeekView ? const Duration(days: 7) : const Duration(days: 1),
                      );
                    });
                  },
                  tooltip: _isWeekView ? 'Oldingi hafta' : 'Oldingi kun',
                ),
                const SizedBox(width: 8),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 0),
                    minimumSize: const Size(0, 32),
                  ),
                  onPressed: () => setState(() => _focusedDay = DateTime.now()),
                  child: const Text('Bugun', style: TextStyle(fontSize: 13)),
                ),
                const SizedBox(width: 8),
                IconButton(
                  iconSize: 20,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                  icon: const Icon(Icons.chevron_right),
                  onPressed: () {
                    setState(() {
                      _focusedDay = _focusedDay.add(
                        _isWeekView ? const Duration(days: 7) : const Duration(days: 1),
                      );
                    });
                  },
                  tooltip: _isWeekView ? 'Keyingi hafta' : 'Keyingi kun',
                ),
                const SizedBox(width: 12),
                Text(
                  _isWeekView ? _getWeekRangeString() : DateFormat('d MMMM yyyy').format(_focusedDay),
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                ),
                const SizedBox(width: 16),
                SizedBox(
                  height: 32,
                  child: ToggleButtons(
                    isSelected: [_isWeekView, !_isWeekView],
                    onPressed: (index) {
                      setState(() => _isWeekView = index == 0);
                    },
                    borderRadius: BorderRadius.circular(6),
                    constraints: const BoxConstraints(minHeight: 32),
                    children: const [
                      Padding(padding: EdgeInsets.symmetric(horizontal: 10), child: Text('Haftalik', style: TextStyle(fontSize: 12))),
                      Padding(padding: EdgeInsets.symmetric(horizontal: 10), child: Text('Kunlik', style: TextStyle(fontSize: 12))),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          // Bottom row: Filters
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                // Teacher Filter
                DropdownButton<String?>(
                  value: _selectedTeacherId,
                  isDense: true,
                  style: const TextStyle(fontSize: 13),
                  hint: const Text('O‘qituvchi (Barchasi)', style: TextStyle(fontSize: 13)),
                  items: <DropdownMenuItem<String?>>[
                    const DropdownMenuItem<String?>(
                        value: null, child: Text('Barcha o‘qituvchilar')),
                    ...teachers.map((t) => DropdownMenuItem<String?>(
                        value: t.id, child: Text(t.fullName))),
                  ],
                  onChanged: (val) => setState(() => _selectedTeacherId = val),
                ),
                const SizedBox(width: 12),
                // Student Filter
                DropdownButton<String?>(
                  value: _selectedStudentId,
                  isDense: true,
                  style: const TextStyle(fontSize: 13),
                  hint: const Text('O‘quvchi (Barchasi)', style: TextStyle(fontSize: 13)),
                  items: <DropdownMenuItem<String?>>[
                    const DropdownMenuItem<String?>(
                        value: null, child: Text('Barcha o‘quvchilar')),
                    ...students.map((s) => DropdownMenuItem<String?>(
                        value: s.id, child: Text(s.fullName))),
                  ],
                  onChanged: (val) => setState(() => _selectedStudentId = val),
                ),
                const SizedBox(width: 12),
                // Lesson Filter
                DropdownButton<String?>(
                  value: _selectedLessonId,
                  isDense: true,
                  style: const TextStyle(fontSize: 13),
                  hint: const Text('Dars (Barchasi)', style: TextStyle(fontSize: 13)),
                  items: <DropdownMenuItem<String?>>[
                    const DropdownMenuItem<String?>(
                        value: null, child: Text('Barcha darslar')),
                    ...lessons.map((l) => DropdownMenuItem<String?>(
                        value: l.id, child: Text(l.name))),
                  ],
                  onChanged: (val) => setState(() => _selectedLessonId = val),
                ),
                const SizedBox(width: 12),
                // Status Filter
                DropdownButton<String?>(
                  value: _selectedStatus,
                  isDense: true,
                  style: const TextStyle(fontSize: 13),
                  hint: const Text('Status (Barchasi)', style: TextStyle(fontSize: 13)),
                  items: const <DropdownMenuItem<String?>>[
                    DropdownMenuItem<String?>(
                        value: null, child: Text('Barcha statuslar')),
                    DropdownMenuItem<String?>(
                        value: 'PLANNED',
                        child: Text('PLANNED (Rejalashtirilgan)')),
                    DropdownMenuItem<String?>(
                        value: 'IN_PROGRESS',
                        child: Text('IN_PROGRESS (Davom etmoqda)')),
                    DropdownMenuItem<String?>(
                        value: 'COMPLETED', child: Text('COMPLETED (O‘tildi)')),
                    DropdownMenuItem<String?>(
                        value: 'MISSED',
                        child: Text('MISSED (O‘tkazib yuborildi)')),
                    DropdownMenuItem<String?>(
                        value: 'RESCHEDULED',
                        child: Text('RESCHEDULED (Ko‘chirildi)')),
                    DropdownMenuItem<String?>(
                        value: 'CANCELLED',
                        child: Text('CANCELLED (Bekor qilindi)')),
                    DropdownMenuItem<String?>(
                        value: 'STUDENT_ABSENT',
                        child: Text('STUDENT_ABSENT (Kelmagan)')),
                    DropdownMenuItem<String?>(
                        value: 'TEACHER_ABSENT',
                        child: Text('TEACHER_ABSENT (Kelmagan)')),
                  ],
                  onChanged: (val) => setState(() => _selectedStatus = val),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _getWeekRangeString() {
    final start = startOfWeek;
    final end = startOfWeek.add(const Duration(days: 6));
    return '${DateFormat('d.MM.yyyy').format(start)} – ${DateFormat('d.MM.yyyy').format(end)}';
  }

  Widget _buildCalendarGrid(List<SessionModel> sessions, CalendarSettings settings) {
    final days = _isWeekView ? daysInWeek : [_focusedDay];
    final slotTimes = getSlotTimes(settings);

    // Apply Filter Logic
    final filteredSessions = sessions.where((s) {
      if (s.status == 'RESCHEDULED' ||
          s.status == 'CANCELLED' ||
          s.status == 'MISSED') {
        return false;
      }
      final matchesTeacher =
          _selectedTeacherId == null || s.teacherId == _selectedTeacherId;
      final matchesStudent =
          _selectedStudentId == null || s.studentId == _selectedStudentId;
      final matchesLesson =
          _selectedLessonId == null || s.lessonId == _selectedLessonId;
      final matchesStatus =
          _selectedStatus == null || s.status == _selectedStatus;
      return matchesTeacher && matchesStudent && matchesLesson && matchesStatus;
    }).toList();

    return LayoutBuilder(
      builder: (context, constraints) {
        final double availWidth = constraints.maxWidth - timeColumnWidth;
        final double calculatedColumnWidth = availWidth / days.length;
        // On phone screens, ensure a minimum column width of 160.0 so cards stay readable
        final double columnWidth = calculatedColumnWidth < 160.0 ? 160.0 : calculatedColumnWidth;
        final bool isHorizontalScrollNeeded = calculatedColumnWidth < 160.0;

        final Widget dayColumns = Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: days
              .map((day) => _buildDayColumn(
                    day,
                    filteredSessions,
                    slotTimes,
                    settings,
                    columnWidth,
                  ))
              .toList(),
        );

        // Vaqt ustuni gorizontal scroll'dan TASHQARIDA turadi — kun ustunlari
        // yonga surilganda ham u chap tomonda qotib qoladi.
        // Vertikal scroll umumiy: vaqt va darslar birga suriladi.
        return SingleChildScrollView(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildTimeColumn(slotTimes, settings),
              Expanded(
                child: isHorizontalScrollNeeded
                    ? SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: dayColumns,
                      )
                    : dayColumns,
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildTimeColumn(List<TimeOfDay> slotTimes, CalendarSettings settings) {
    return Container(
      width: timeColumnWidth,
      padding: const EdgeInsets.only(top: 60), // Space for day header
      decoration: BoxDecoration(
        border: Border(right: BorderSide(color: Theme.of(context).dividerColor, width: 0.5)),
      ),
      child: Column(
        children: slotTimes.map((time) {
          final endTime = _addMinutes(time, settings.slotDurationMinutes);
          return Container(
            height: slotHeight,
            alignment: Alignment.center,
            child: Text(
              '${_formatTimeOfDay(time)}\n${_formatTimeOfDay(endTime)}',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 11, color: Theme.of(context).hintColor, height: 1.3),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildDayColumn(
    DateTime day,
    List<SessionModel> sessions,
    List<TimeOfDay> slotTimes,
    CalendarSettings settings,
    double columnWidth,
  ) {
    final isToday = DateUtils.isSameDay(day, DateTime.now());
    final daySessions = sessions.where((s) => DateUtils.isSameDay(s.sessionDate, day)).toList();

    return Container(
      width: columnWidth,
      decoration: BoxDecoration(
        color: isToday ? const Color(0xFF4F46E5).withValues(alpha: 0.03) : null,
        border: Border(right: BorderSide(color: Theme.of(context).dividerColor, width: 0.5)),
      ),
      child: Column(
        children: [
          // Day Header
          Container(
            height: 60,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: isToday ? const Color(0xFF4F46E5).withValues(alpha: 0.1) : null,
              border: Border(bottom: BorderSide(color: Theme.of(context).dividerColor, width: 1)),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  DateFormat('EEEE').format(day),
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: isToday ? FontWeight.bold : FontWeight.normal,
                    color: isToday ? const Color(0xFF4F46E5) : Theme.of(context).hintColor,
                  ),
                ),
                Text(
                  DateFormat('d MMM').format(day),
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: isToday ? FontWeight.bold : FontWeight.bold,
                    color: isToday ? const Color(0xFF818CF8) : Theme.of(context).colorScheme.onSurface,
                  ),
                ),
              ],
            ),
          ),
          // Slots Grid Stack
          SizedBox(
            height: slotTimes.length * slotHeight,
            child: Stack(
              children: [
                // Background Slot Lines with Hover states
                Column(
                  children: slotTimes.map((time) {
                    return _CalendarSlotCell(
                      day: day,
                      time: time,
                      height: slotHeight,
                      onAdd: () {
                        context.push('/sessions/new', extra: {
                          'date': day,
                          'startTime': time,
                        });
                      },
                    );
                  }).toList(),
                ),
                // Session Cards
                ..._buildPositionedSessionCards(
                    daySessions, slotTimes, settings, columnWidth),
                // Top-Right '+' Add Buttons
                ..._buildSlotAddButtonsOnTop(
                    day, daySessions, slotTimes, settings),
                // Horizontal Time Indicator Line
                if (isToday) _buildTimeIndicatorLine(settings),
              ],
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _buildSlotAddButtonsOnTop(
    DateTime day,
    List<SessionModel> daySessions,
    List<TimeOfDay> slotTimes,
    CalendarSettings settings,
  ) {
    if (daySessions.isEmpty) return [];
    final startMinutes = _timeOfDayToMinutes(settings.startHour);
    final List<Widget> buttons = [];

    for (final time in slotTimes) {
      final slotMin = time.hour * 60 + time.minute;
      final hasSessionsInSlot = daySessions.any((s) {
        final sMin = s.startTime.hour * 60 + s.startTime.minute;
        return sMin == slotMin;
      });

      if (hasSessionsInSlot) {
        final offsetMinutes = slotMin - startMinutes;
        final top =
            (offsetMinutes / settings.slotDurationMinutes) * slotHeight;

        buttons.add(
          Positioned(
            top: top + 3,
            right: 3,
            child: Tooltip(
              message: 'Yangi dars qo‘shish',
              child: Material(
                color: const Color(0xFF4F46E5),
                shape: const CircleBorder(),
                elevation: 2,
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: () {
                    context.push('/sessions/new', extra: {
                      'date': day,
                      'startTime': time,
                    });
                  },
                  child: Container(
                    width: 17,
                    height: 17,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 1.0),
                    ),
                    child: const Icon(
                      Icons.add,
                      size: 11,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      }
    }

    return buttons;
  }

  List<Widget> _buildPositionedSessionCards(
    List<SessionModel> daySessions,
    List<TimeOfDay> slotTimes,
    CalendarSettings settings,
    double columnWidth,
  ) {
    if (daySessions.isEmpty) return [];
    final startMinutes = _timeOfDayToMinutes(settings.startHour);
    final List<Widget> cardWidgets = [];

    for (final time in slotTimes) {
      final slotMin = time.hour * 60 + time.minute;
      final slotSessions = daySessions.where((s) {
        final sMin = s.startTime.hour * 60 + s.startTime.minute;
        return sMin == slotMin;
      }).toList();

      if (slotSessions.isEmpty) continue;

      final count = slotSessions.length;
      final offsetMinutes = slotMin - startMinutes;
      final slotTop =
          (offsetMinutes / settings.slotDurationMinutes) * slotHeight;

      if (count <= 2) {
        final totalCols = count;
        for (int col = 0; col < totalCols; col++) {
          final session = slotSessions[col];
          cardWidgets.add(_buildCustomPositionedSessionCard(
            session: session,
            top: slotTop,
            left: col * (columnWidth / totalCols),
            width: columnWidth / totalCols,
            height: slotHeight - 2.0,
          ));
        }
      } else {
        final numSubRows = (count + 1) ~/ 2;
        final subRowHeight = slotHeight / numSubRows;
        final cardHeight = subRowHeight - 2.0;

        for (int i = 0; i < count; i++) {
          final session = slotSessions[i];
          final subRow = i ~/ 2;
          final col = i % 2;

          final cardTop = slotTop + (subRow * subRowHeight);
          final cardLeft = col * (columnWidth / 2);
          final cardWidth = columnWidth / 2;

          cardWidgets.add(_buildCustomPositionedSessionCard(
            session: session,
            top: cardTop,
            left: cardLeft,
            width: cardWidth,
            height: cardHeight,
          ));
        }
      }
    }

    return cardWidgets;
  }

  Widget _buildCustomPositionedSessionCard({
    required SessionModel session,
    required double top,
    required double left,
    required double width,
    required double height,
  }) {
    final visuals = getStatusVisuals(session.status);
    final roomText = session.roomNameSnapshot.isEmpty
        ? ''
        : (session.roomNameSnapshot.contains('xona') ||
                session.roomNameSnapshot.contains('Xona')
            ? session.roomNameSnapshot
            : '${session.roomNameSnapshot}-xona');

    return Positioned(
      top: top,
      left: left,
      width: width,
      height: height,
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 1.0, vertical: 1.0),
        decoration: BoxDecoration(
          color: visuals.backgroundColor,
          borderRadius: BorderRadius.circular(6),
          border:
              Border.all(color: visuals.textColor.withValues(alpha: 0.4), width: 1),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.2),
              blurRadius: 2,
              offset: const Offset(0, 1),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: () => _showSessionDetails(session),
            borderRadius: BorderRadius.circular(6),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 1),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final availH = constraints.maxHeight;
                  final showRoom = availH >= 18 && roomText.isNotEmpty;
                  final showStudent =
                      availH >= 38 && session.studentNameSnapshot.isNotEmpty;

                  return ClipRect(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(visuals.icon, size: 9, color: visuals.textColor),
                            const SizedBox(width: 2),
                            Expanded(
                              child: Text(
                                session.lessonNameSnapshot,
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 9.0,
                                  color: visuals.textColor,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                        if (showRoom)
                          Text(
                            roomText,
                            style: const TextStyle(
                              fontSize: 8.0,
                              fontWeight: FontWeight.w600,
                              color: Colors.white70,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        if (showStudent)
                          Text(
                            'S: ${session.studentNameSnapshot}',
                            style: const TextStyle(
                              fontSize: 7.5,
                              color: Colors.white60,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTimeIndicatorLine(CalendarSettings settings) {
    final now = DateTime.now();
    final nowMinutes = now.hour * 60 + now.minute;
    final startMinutes = _timeOfDayToMinutes(settings.startHour);
    final endMinutes = _timeOfDayToMinutes(settings.endHour);

    if (nowMinutes < startMinutes || nowMinutes > endMinutes) {
      return const SizedBox.shrink();
    }

    final offsetMinutes = nowMinutes - startMinutes;
    final top = (offsetMinutes / settings.slotDurationMinutes) * slotHeight;

    return Positioned(
      top: top,
      left: 0,
      right: 0,
      child: Row(
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: const BoxDecoration(
              color: Colors.redAccent,
              shape: BoxShape.circle,
            ),
          ),
          Expanded(
            child: Container(
              height: 1.5,
              color: Colors.redAccent,
            ),
          ),
        ],
      ),
    );
  }

  String _formatTimeOfDay(TimeOfDay t) {
    final hour = t.hour.toString().padLeft(2, '0');
    final minute = t.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }

  StatusVisuals getStatusVisuals(String status) {
    switch (status) {
      case 'PLANNED':
        return StatusVisuals(
          backgroundColor: const Color(0xFF1E1E2C),
          textColor: const Color(0xFF818CF8),
          icon: Icons.schedule,
          label: 'Rejalashtirilgan',
        );
      case 'IN_PROGRESS':
        return StatusVisuals(
          backgroundColor: const Color(0xFF2D2214),
          textColor: const Color(0xFFFBBF24),
          icon: Icons.play_arrow,
          label: 'Davom etmoqda',
        );
      case 'COMPLETED':
        return StatusVisuals(
          backgroundColor: const Color(0xFF0F291E),
          textColor: const Color(0xFF34D399),
          icon: Icons.check_circle,
          label: 'O‘tildi',
        );
      case 'MISSED':
        return StatusVisuals(
          backgroundColor: const Color(0xFF3A1C1C),
          textColor: const Color(0xFFF87171),
          icon: Icons.error_outline,
          label: 'O‘tkazib yuborildi',
        );
      case 'RESCHEDULED':
        return StatusVisuals(
          backgroundColor: const Color(0xFF2E1B3E),
          textColor: const Color(0xFFC084FC),
          icon: Icons.sync_alt,
          label: 'Ko‘chirildi',
        );
      case 'CANCELLED':
        return StatusVisuals(
          backgroundColor: const Color(0xFF2A2A2A),
          textColor: const Color(0xFFA3A3A3),
          icon: Icons.cancel,
          label: 'Bekor qilindi',
        );
      case 'STUDENT_ABSENT':
        return StatusVisuals(
          backgroundColor: const Color(0xFF362015),
          textColor: const Color(0xFFFB923C),
          icon: Icons.person_off,
          label: 'O‘quvchi kelmadi',
        );
      case 'TEACHER_ABSENT':
        return StatusVisuals(
          backgroundColor: const Color(0xFF1E293B),
          textColor: const Color(0xFF38BDF8),
          icon: Icons.no_accounts,
          label: 'O‘qituvchi kelmadi',
        );
      default:
        return StatusVisuals(
          backgroundColor: Colors.grey.shade800,
          textColor: Colors.white,
          icon: Icons.help_outline,
          label: 'Noma‘lum',
        );
    }
  }

  void _showSessionDetails(SessionModel session) {
    final sessionRepo = ref.read(sessionRepositoryProvider);
    final studentsFuture = sessionRepo.getSessionStudents(session.id);

    showDialog(
      context: context,
      builder: (dialogContext) {
        final visuals = getStatusVisuals(session.status);
        final dateStr = DateFormat('dd.MM.yyyy').format(session.sessionDate);
        final startStr = DateFormat('HH:mm').format(session.startTime);
        final endStr = DateFormat('HH:mm').format(session.endTime);

        return AlertDialog(
          title: Row(
            children: [
              Icon(visuals.icon, color: visuals.textColor),
              const SizedBox(width: 8),
              Expanded(child: Text(session.lessonNameSnapshot)),
            ],
          ),
          content: SingleChildScrollView(
            child: ListBody(
              children: [
                if (session.roomNameSnapshot.isNotEmpty)
                  _detailRow('Xona', session.roomNameSnapshot),
                FutureBuilder<List<SessionStudent>>(
                  future: studentsFuture,
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Row(
                          children: const [
                            Text(
                              'O‘quvchilar: ',
                              style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14),
                            ),
                            SizedBox(width: 8),
                            SizedBox(
                              width: 12,
                              height: 12,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                              ),
                            ),
                          ],
                        ),
                      );
                    }

                    final list = snapshot.data ?? [];
                    if (list.length > 1) {
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'O‘quvchilar:',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                              ),
                            ),
                            const SizedBox(height: 4),
                            ...list.map(
                              (ss) => Padding(
                                padding:
                                    const EdgeInsets.only(left: 12, bottom: 3),
                                child: Row(
                                  children: [
                                    const Icon(Icons.circle,
                                        size: 6, color: Color(0xFF818CF8)),
                                    const SizedBox(width: 6),
                                    Text(
                                      ss.studentNameSnapshot,
                                      style: const TextStyle(
                                        fontSize: 14,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    } else if (list.length == 1) {
                      return _detailRow('O‘quvchi', list.first.studentNameSnapshot);
                    } else {
                      return _detailRow('O‘quvchi', session.studentNameSnapshot);
                    }
                  },
                ),
                _detailRow('O‘qituvchi', session.teacherNameSnapshot),
                _detailRow('Sana', dateStr),
                _detailRow('Vaqt', '$startStr – $endStr'),
                _detailRow(
                    'Davomiylik',
                    '${session.sessionDurationMinutes} daqiqa (${session.unitsCount} soat)'),
                _detailRow(
                    'Umumiy Narxi', AppFormatters.formatMoney(session.totalSessionPrice)),
                _detailRow(
                    'O‘qituvchi ulushi',
                    '${AppFormatters.formatMoney(session.teacherAmount)} (${session.teacherPercentageSnapshot}%)'),
                _detailRow(
                    'Markaz ulushi', AppFormatters.formatMoney(session.centerAmount)),
                _detailRow('Status', visuals.label),
                if (session.note.isNotEmpty) _detailRow('Izoh', session.note),
                if (session.rescheduleReason != null &&
                    session.rescheduleReason!.isNotEmpty)
                  _detailRow('Ko‘chirish sababi', session.rescheduleReason!),
                const Divider(),
                _timestampRow('Yaratilgan vaqt', session.createdAt),
                _timestampRow('Boshlangan vaqt', session.startedAt),
                _timestampRow('Tugallangan vaqt', session.completedAt),
              ],
            ),
          ),
          actions: _buildDetailsActions(dialogContext, session),
        );
      },
    );
  }

  Widget _detailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: RichText(
        text: TextSpan(
          style: const TextStyle(fontSize: 14),
          children: [
            TextSpan(text: '$label: ', style: const TextStyle(fontWeight: FontWeight.bold)),
            TextSpan(text: value),
          ],
        ),
      ),
    );
  }

  Widget _timestampRow(String label, DateTime? value) {
    if (value == null) return const SizedBox.shrink();
    final str = DateFormat('dd.MM.yyyy HH:mm:ss').format(value);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Text(
        '$label: $str',
        style: TextStyle(fontSize: 11, color: Theme.of(context).hintColor),
      ),
    );
  }

  List<Widget> _buildDetailsActions(
      BuildContext dialogContext, SessionModel session) {
    final actions = <Widget>[];

    final adminUser = ref.read(firebaseAuthProvider).currentUser;
    final adminUid = adminUser?.uid ?? 'system_admin';

    // Helper close helper using rootNavigator to target correct AlertDialog
    void close() => Navigator.of(dialogContext, rootNavigator: true).pop();

    if (session.status == 'PLANNED') {
      actions.add(
        ElevatedButton(
          style: ElevatedButton.styleFrom(backgroundColor: Colors.blueAccent),
          onPressed: _isProcessing
              ? null
              : () async {
                  // Validate: only allow starting on the same day
                  final now = DateTime.now();
                  final today = DateTime(now.year, now.month, now.day);
                  final sessionDay = DateTime(session.sessionDate.year, session.sessionDate.month, session.sessionDate.day);
                  if (!today.isAtSameMomentAs(sessionDay)) {
                    close();
                    _showErrorSnackbar('Faqat bugungi darsni boshlash mumkin. Boshqa kunning darsini boshlab bo\'lmaydi.');
                    return;
                  }
                  // Validate: can only start 10 min before scheduled start
                  final earliestStart = session.startTime.subtract(const Duration(minutes: 10));
                  if (now.isBefore(earliestStart)) {
                    close();
                    _showErrorSnackbar('Darsni boshlash vaqtidan 10 daqiqa oldin boshlash mumkin. Iltimos, kutib turing.');
                    return;
                  }
                  setState(() => _isProcessing = true);
                  close();
                  try {
                    await ref
                        .read(connectivityServiceProvider)
                        .assertConnected();
                    await ref
                        .read(sessionRepositoryProvider)
                        .startSession(session.id, adminUid);
                  } catch (e) {
                    if (context.mounted) {
                      _showErrorSnackbar(e.toString());
                    }
                  } finally {
                    if (mounted) {
                      setState(() => _isProcessing = false);
                    }
                  }
                },
          child: const Text('Boshlash'),
        ),
      );

      actions.add(
        TextButton(
          onPressed: _isProcessing
              ? null
              : () {
                  close();
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    if (context.mounted) {
                      context.push('/sessions/edit', extra: session);
                    }
                  });
                },
          child: const Text('Tahrirlash'),
        ),
      );

      actions.add(
        ElevatedButton(
          style: ElevatedButton.styleFrom(backgroundColor: Colors.purple),
          onPressed: _isProcessing
              ? null
              : () {
                  close();
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    if (mounted) {
                      _showRescheduleDialog(session);
                    }
                  });
                },
          child: const Text('Boshqa vaqtga ko‘chirish'),
        ),
      );

      actions.add(
        TextButton(
          style: TextButton.styleFrom(foregroundColor: Colors.redAccent),
          onPressed: _isProcessing
              ? null
              : () {
                  close();
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    if (mounted) {
                      _showCancelDialog(session);
                    }
                  });
                },
          child: const Text('Bekor qilish'),
        ),
      );
    } else if (session.status == 'IN_PROGRESS') {
      actions.add(
        ElevatedButton(
          style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
          onPressed: _isProcessing
              ? null
              : () async {
                  setState(() => _isProcessing = true);
                  close();
                  try {
                    await ref
                        .read(connectivityServiceProvider)
                        .assertConnected();
                    await ref
                        .read(sessionRepositoryProvider)
                        .completeSessionTransaction(session.id, adminUid);
                  } catch (e) {
                    if (context.mounted) {
                      _showErrorSnackbar(e.toString());
                    }
                  } finally {
                    if (mounted) {
                      setState(() => _isProcessing = false);
                    }
                  }
                },
          child: const Text('Yakunlash'),
        ),
      );

      actions.add(
        ElevatedButton(
          style: ElevatedButton.styleFrom(backgroundColor: Colors.purple),
          onPressed: _isProcessing
              ? null
              : () {
                  close();
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    if (mounted) {
                      _showRescheduleDialog(session);
                    }
                  });
                },
          child: const Text('Boshqa vaqtga ko‘chirish'),
        ),
      );

      actions.add(
        TextButton(
          style: TextButton.styleFrom(foregroundColor: Colors.redAccent),
          onPressed: _isProcessing
              ? null
              : () {
                  close();
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    if (mounted) {
                      _showCancelDialog(session);
                    }
                  });
                },
          child: const Text('Bekor qilish'),
        ),
      );
    } else if (session.status == 'MISSED') {
      actions.add(
        ElevatedButton(
          style: ElevatedButton.styleFrom(backgroundColor: Colors.purple),
          onPressed: _isProcessing
              ? null
              : () {
                  close();
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    if (mounted) {
                      _showRescheduleDialog(session);
                    }
                  });
                },
          child: const Text('Boshqa vaqtga ko‘chirish'),
        ),
      );

      actions.add(
        TextButton(
          style: TextButton.styleFrom(foregroundColor: Colors.redAccent),
          onPressed: _isProcessing
              ? null
              : () {
                  close();
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    if (mounted) {
                      _showCancelDialog(session);
                    }
                  });
                },
          child: const Text('Bekor qilish'),
        ),
      );
    } else if (session.status == 'COMPLETED') {
      actions.add(
        TextButton(
          style: TextButton.styleFrom(foregroundColor: Colors.redAccent),
          onPressed: _isProcessing
              ? null
              : () {
                  close();
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    if (mounted) {
                      _showCancelDialog(session, isSpecialCancel: true);
                    }
                  });
                },
          child: const Text('Maxsus bekor qilish'),
        ),
      );
    }

    actions.add(TextButton(
        onPressed: _isProcessing ? null : close, child: const Text('Yopish')));

    return actions;
  }

  void _showCancelDialog(SessionModel session, {bool isSpecialCancel = false}) {
    final reasonController = TextEditingController();
    bool isSubmitting = false;

    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(isSpecialCancel
            ? 'Maxsus Bekor Qilish Sababi'
            : 'Bekor Qilish Sababi'),
        content: TextField(
          controller: reasonController,
          decoration: const InputDecoration(labelText: 'Sabab *'),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Orqaga')),
          ElevatedButton(
            onPressed: () async {
              if (reasonController.text.trim().isEmpty) return;
              if (isSubmitting) return;
              isSubmitting = true;

              Navigator.pop(dialogContext);
              try {
                await ref.read(connectivityServiceProvider).assertConnected();
                final adminUser = ref.read(firebaseAuthProvider).currentUser;
                await ref.read(sessionRepositoryProvider)
                    .cancelCompletedSessionTransaction(
                      session.id,
                      reasonController.text,
                      adminUser?.uid ?? 'system_admin',
                    );
              } catch (e) {
                if (context.mounted) {
                  _showErrorSnackbar(e.toString());
                }
              }
            },
            child: const Text('Tasdiqlash'),
          ),
        ],
      ),
    );
  }

  void _showRescheduleDialog(SessionModel session) {
    DateTime selectedDate = session.sessionDate;
    TimeOfDay? selectedTime;
    final reasonController = TextEditingController();
    bool isSubmitting = false;

    final standardStartTimes = [
      const TimeOfDay(hour: 8, minute: 30),
      const TimeOfDay(hour: 9, minute: 20),
      const TimeOfDay(hour: 10, minute: 10),
      const TimeOfDay(hour: 11, minute: 0),
      const TimeOfDay(hour: 11, minute: 50),
      const TimeOfDay(hour: 12, minute: 40),
      const TimeOfDay(hour: 13, minute: 30),
      const TimeOfDay(hour: 14, minute: 20),
      const TimeOfDay(hour: 15, minute: 10),
      const TimeOfDay(hour: 16, minute: 0),
      const TimeOfDay(hour: 16, minute: 50),
      const TimeOfDay(hour: 17, minute: 40),
    ];

    bool hasConflict(DateTime start, DateTime end, List<SessionModel> allSessions) {
      for (final s in allSessions) {
        if (s.id == session.id) continue;
        if (s.status == 'CANCELLED' || s.status == 'RESCHEDULED') continue;

        if (s.teacherId == session.teacherId || s.studentId == session.studentId) {
          if (start.isBefore(s.endTime) && end.isAfter(s.startTime)) {
            return true;
          }
        }
      }
      return false;
    }

    showDialog(
      context: context,
      builder: (dialogContext) {
        return FutureBuilder<List<SessionModel>>(
          future: ref.read(sessionRepositoryProvider).getSessions(),
          builder: (dialogContext, snapshot) {
            if (!snapshot.hasData) {
              return const AlertDialog(
                content: SizedBox(
                  height: 100,
                  child: Center(child: CircularProgressIndicator()),
                ),
              );
            }

            final allSessions = snapshot.data!;

            return StatefulBuilder(
              builder: (dialogContext, setDialogState) {
                final availableTimes = <TimeOfDay>[];
                for (int i = 0; i < standardStartTimes.length; i++) {
                  final startSlot = standardStartTimes[i];
                  if (session.unitsCount == 2 && i >= standardStartTimes.length - 1) {
                    continue;
                  }

                  final startDateTime = DateTime(
                    selectedDate.year,
                    selectedDate.month,
                    selectedDate.day,
                    startSlot.hour,
                    startSlot.minute,
                  );
                  final candidateDuration =
                      session.unitsCount * session.unitDurationMinutesSnapshot;
                  final endDateTime =
                      startDateTime.add(Duration(minutes: candidateDuration));

                  final conflicted =
                      hasConflict(startDateTime, endDateTime, allSessions);
                  if (!conflicted) {
                    availableTimes.add(startSlot);
                  }
                }

                return AlertDialog(
                  title: const Text('Mashg‘ulotni Ko‘chirish'),
                  content: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        ListTile(
                          title: const Text('Yangi Sana'),
                          subtitle: Text(
                              DateFormat('dd.MM.yyyy').format(selectedDate)),
                          trailing: const Icon(Icons.calendar_today),
                          onTap: () async {
                            final d = await showDatePicker(
                              context: dialogContext,
                              initialDate: selectedDate,
                              firstDate: DateTime.now()
                                  .subtract(const Duration(days: 30)),
                              lastDate:
                                  DateTime.now().add(const Duration(days: 90)),
                            );
                            if (d != null) {
                              setDialogState(() {
                                selectedDate = d;
                                selectedTime = null;
                              });
                            }
                          },
                        ),
                        const SizedBox(height: 12),
                        if (availableTimes.isEmpty)
                          const Padding(
                            padding: EdgeInsets.symmetric(vertical: 8.0),
                            child: Text(
                              'Ushbu sanada bo‘sh dars vaqtlari mavjud emas!',
                              style: TextStyle(
                                  color: Colors.redAccent,
                                  fontWeight: FontWeight.bold),
                            ),
                          )
                        else
                          DropdownButtonFormField<TimeOfDay>(
                            dropdownColor: const Color(0xFF1E293B),
                            style: TextStyle(color: Theme.of(context).colorScheme.onSurface),
                            decoration: const InputDecoration(
                              labelText: 'Yangi Boshlanish Vaqti *',
                              enabledBorder: OutlineInputBorder(
                                borderSide:
                                    BorderSide(color: Color(0xFF334155)),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderSide:
                                    BorderSide(color: Color(0xFF4F46E5)),
                              ),
                            ),
                            initialValue: selectedTime != null &&
                                    availableTimes.contains(selectedTime)
                                ? selectedTime
                                : null,
                            items: availableTimes.map((t) {
                              final label =
                                  '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';
                              return DropdownMenuItem<TimeOfDay>(
                                value: t,
                                child: Text(label),
                              );
                            }).toList(),
                            onChanged: (val) {
                              setDialogState(() => selectedTime = val);
                            },
                          ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: reasonController,
                          decoration: const InputDecoration(
                              labelText: 'Ko‘chirish Sababi *'),
                          onChanged: (_) {
                            setDialogState(() {});
                          },
                        ),
                      ],
                    ),
                  ),
                  actions: [
                    TextButton(
                        onPressed: () => Navigator.pop(dialogContext),
                        child: const Text('Bekor qilish')),
                    ElevatedButton(
                      onPressed: selectedTime == null ||
                              reasonController.text.trim().isEmpty ||
                              isSubmitting
                          ? null
                          : () async {
                              if (isSubmitting) return;
                              setDialogState(() => isSubmitting = true);

                              Navigator.pop(dialogContext);

                              try {
                                await ref
                                    .read(connectivityServiceProvider)
                                    .assertConnected();

                                final startDateTime = DateTime(
                                  selectedDate.year,
                                  selectedDate.month,
                                  selectedDate.day,
                                  selectedTime!.hour,
                                  selectedTime!.minute,
                                );

                                final endDateTime = startDateTime.add(
                                  Duration(
                                      minutes:
                                          session.sessionDurationMinutes),
                                );

                                final adminUser =
                                    ref.read(firebaseAuthProvider).currentUser;

                                await ref
                                    .read(sessionRepositoryProvider)
                                    .rescheduleSession(
                                      oldSessionId: session.id,
                                      newStartTime: startDateTime,
                                      newEndTime: endDateTime,
                                      newSessionDate: DateTime(
                                          selectedDate.year,
                                          selectedDate.month,
                                          selectedDate.day),
                                      reason: reasonController.text,
                                      adminUid: adminUser?.uid ?? 'system_admin',
                                    );
                              } catch (e) {
                                if (context.mounted) {
                                  _showErrorSnackbar(e.toString());
                                }
                              }
                            },
                      child: const Text('Saqlash'),
                    ),
                  ],
                );
              },
            );
          },
        );
      },
    );
  }

  void _showErrorSnackbar(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message.replaceAll('Exception: ', ''))),
    );
  }
}

class StatusVisuals {
  final Color backgroundColor;
  final Color textColor;
  final IconData icon;
  final String label;

  StatusVisuals({
    required this.backgroundColor,
    required this.textColor,
    required this.icon,
    required this.label,
  });
}

class _CalendarSlotCell extends StatefulWidget {
  final DateTime day;
  final TimeOfDay time;
  final double height;
  final VoidCallback onAdd;

  const _CalendarSlotCell({
    required this.day,
    required this.time,
    required this.height,
    required this.onAdd,
  });

  @override
  State<_CalendarSlotCell> createState() => _CalendarSlotCellState();
}

class _CalendarSlotCellState extends State<_CalendarSlotCell> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: GestureDetector(
        onTap: widget.onAdd,
        child: Container(
          height: widget.height,
          decoration: BoxDecoration(
            color: _isHovered ? Theme.of(context).hoverColor : Colors.transparent,
            border: Border(
              bottom: BorderSide(color: Theme.of(context).dividerColor, width: 0.5),
            ),
          ),
        ),
      ),
    );
  }
}
