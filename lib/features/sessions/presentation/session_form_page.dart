import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../core/services/session_calculation_service.dart';
import '../../../core/utils/formatters.dart';
import '../../../shared/models/lesson.dart';
import '../../../shared/models/room.dart';
import '../../../shared/models/session.dart';
import '../../../shared/models/session_student.dart';
import '../../../shared/models/student.dart';
import '../../../shared/models/student_package.dart';
import '../../../shared/models/teacher_assignment.dart';
import '../../../shared/providers/providers.dart';

class SessionFormPage extends ConsumerStatefulWidget {
  final DateTime? initialDate;
  final TimeOfDay? initialTime;

  /// Berilsa, forma tahrirlash rejimida ochiladi.
  final SessionModel? session;

  const SessionFormPage({
    super.key,
    this.initialDate,
    this.initialTime,
    this.session,
  });

  @override
  ConsumerState<SessionFormPage> createState() => _SessionFormPageState();
}

class _SessionFormPageState extends ConsumerState<SessionFormPage> {
  final _formKey = GlobalKey<FormState>();

  Lesson? _selectedLesson;
  Room? _selectedRoom;
  TeacherAssignment? _selectedAssignment;
  final List<Student> _selectedStudents = [];
  
  late DateTime _selectedDate;
  late TimeOfDay _selectedTime;
  int _unitsCount = 1;
  final _noteController = TextEditingController();
  final _studentSearchController = TextEditingController();

  bool _isLoading = false;
  String? _errorMessage;
  bool _prefilled = false;

  @override
  void initState() {
    super.initState();
    final editing = widget.session;
    if (editing != null) {
      _selectedDate = editing.sessionDate;
      _selectedTime = TimeOfDay.fromDateTime(editing.startTime);
      _noteController.text = editing.note;
    } else {
      _selectedDate = widget.initialDate ?? DateTime.now();
      _selectedTime = widget.initialTime ?? TimeOfDay.now();
    }
  }

  T? _firstOrNull<T>(Iterable<T> items, bool Function(T) test) {
    for (final item in items) {
      if (test(item)) return item;
    }
    return null;
  }

  @override
  void dispose() {
    _noteController.dispose();
    _studentSearchController.dispose();
    super.dispose();
  }

  Future<void> _saveSession() async {
    if (!_formKey.currentState!.validate()) return;

    if (_selectedLesson == null) {
      setState(() => _errorMessage = 'Iltimos, Darsni tanlang!');
      return;
    }
    if (_selectedRoom == null) {
      setState(() => _errorMessage = 'Iltimos, Xonani tanlang!');
      return;
    }
    if (_selectedAssignment == null) {
      setState(() => _errorMessage = 'Iltimos, O‘qituvchini tanlang!');
      return;
    }
    if (_selectedStudents.isEmpty) {
      setState(() => _errorMessage = 'Iltimos, kamida bitta o‘quvchini tanlang!');
      return;
    }
    if (_selectedStudents.length > _selectedRoom!.capacity) {
      setState(() => _errorMessage =
          'Tanlangan xonaga maksimal ${_selectedRoom!.capacity} ta o‘quvchi sig‘adi!');
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      await ref.read(connectivityServiceProvider).assertConnected();
      final adminUser = ref.read(firebaseAuthProvider).currentUser;
      final adminUid = adminUser?.uid ?? 'system_admin';

      final startDateTime = DateTime(
        _selectedDate.year,
        _selectedDate.month,
        _selectedDate.day,
        _selectedTime.hour,
        _selectedTime.minute,
      );

      // Restriction: Cannot create session for time more than 30 min in the past
      final now = DateTime.now();
      final cutoff = now.subtract(const Duration(minutes: 30));
      if (widget.session == null && startDateTime.isBefore(cutoff)) {
        setState(() {
          _errorMessage = 'O\'tgan vaqt uchun dars yaratib bo\'lmaydi. Faqat 30 daqiqagacha oldingi vaqtga ruxsat beriladi.';
          _isLoading = false;
        });
        return;
      }

      final packagesAsync = ref.read(studentPackagesStreamProvider).asData?.value ?? [];

      final sessionDurationMinutes = SessionCalculationService.calculateSessionDuration(
        _unitsCount,
        _selectedLesson!.unitDurationMinutes,
      );

      final endDateTime = SessionCalculationService.calculateEndDateTime(
        startDateTime,
        sessionDurationMinutes,
      );

      final List<SessionStudent> sessionStudents = [];

      for (final student in _selectedStudents) {
        final pkg = _firstOrNull(
          packagesAsync,
          (p) =>
              p.studentId == student.id &&
              p.lessonId == _selectedLesson!.id &&
              p.status == 'ACTIVE' &&
              p.remainingUnits >= _unitsCount,
        );

        if (pkg == null) {
          setState(() {
            _errorMessage =
                '${student.fullName} uchun yetarli soati bor faol paket topilmadi '
                '($_unitsCount soat kerak).';
            _isLoading = false;
          });
          return;
        }

        final pricePerUnit = pkg.pricePerUnitSnapshot;
        final studentSessionPrice = SessionCalculationService.calculateSessionPrice(
          _unitsCount,
          pricePerUnit,
        );

        sessionStudents.add(
          SessionStudent(
            id: '',
            sessionId: '',
            studentId: student.id,
            studentNameSnapshot: student.fullName,
            studentLessonPackageId: pkg.id,
            unitsCount: _unitsCount,
            pricePerUnitSnapshot: pricePerUnit,
            sessionPrice: studentSessionPrice,
            financialApplied: false,
          ),
        );
      }

      final studentNames = _selectedStudents.map((s) => s.fullName).toList();
      final displayStudentName = studentNames.length == 1
          ? studentNames.first
          : '${studentNames.first} +${studentNames.length - 1}';

      final totalSessionPrice = sessionStudents.fold<int>(
        0,
        (sum, item) => sum + item.sessionPrice,
      );

      final split = SessionCalculationService.calculateFinancialSplit(
        totalSessionPrice,
        _selectedAssignment!.teacherPercentage,
      );

      final sessionModel = SessionModel(
        id: widget.session?.id ?? '',
        studentLessonPackageId: sessionStudents.first.studentLessonPackageId,
        lessonId: _selectedLesson!.id,
        teacherLessonAssignmentId: _selectedAssignment!.id,
        teacherId: _selectedAssignment!.teacherId,
        studentId: _selectedStudents.first.id,
        lessonNameSnapshot: _selectedLesson!.name,
        teacherNameSnapshot: _selectedAssignment!.teacherName,
        studentNameSnapshot: displayStudentName,
        sessionDate: DateTime(
            _selectedDate.year, _selectedDate.month, _selectedDate.day),
        startTime: startDateTime,
        endTime: endDateTime,
        unitsCount: _unitsCount,
        status: widget.session?.status ?? 'PLANNED',
        unitDurationMinutesSnapshot: _selectedLesson!.unitDurationMinutes,
        pricePerUnitSnapshot: sessionStudents.first.pricePerUnitSnapshot,
        sessionDurationMinutes: sessionDurationMinutes,
        sessionPrice: sessionStudents.first.sessionPrice,
        teacherPercentageSnapshot: _selectedAssignment!.teacherPercentage,
        teacherAmount: split['teacherAmount']!,
        centerAmount: split['centerAmount']!,
        financialApplied: false,
        note: _noteController.text.trim(),
        cancellationReason: '',
        roomId: _selectedRoom!.id,
        roomNameSnapshot: _selectedRoom!.name,
        studentIds: _selectedStudents.map((s) => s.id).toList(),
        studentCount: _selectedStudents.length,
        totalSessionPrice: totalSessionPrice,
      );

      final repository = ref.read(sessionRepositoryProvider);
      if (widget.session == null) {
        await repository.createSession(
          session: sessionModel,
          sessionStudents: sessionStudents,
          adminUid: adminUid,
        );
      } else {
        await repository.updateSession(
          sessionId: widget.session!.id,
          session: sessionModel,
          sessionStudents: sessionStudents,
          adminUid: adminUid,
        );
      }

      if (mounted) {
        context.pop();
      }
    } catch (e) {
      setState(() {
        _errorMessage = e.toString().replaceAll('Exception: ', '');
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final lessonsAsync = ref.watch(lessonsStreamProvider);
    final roomsAsync = ref.watch(roomsStreamProvider);
    final assignmentsAsync = ref.watch(teacherAssignmentsStreamProvider);
    final packagesAsync = ref.watch(studentPackagesStreamProvider);
    // Konflikt tekshiruvi uchun faqat tanlangan kun kerak.
    final formDayStart =
        DateTime(_selectedDate.year, _selectedDate.month, _selectedDate.day);
    final sessionsAsync = ref.watch(sessionsInRangeStreamProvider((
      from: formDayStart,
      to: formDayStart.add(const Duration(days: 1)),
    )));
    final allSessions = sessionsAsync.asData?.value ?? [];

    final formStartDateTime = DateTime(
      _selectedDate.year,
      _selectedDate.month,
      _selectedDate.day,
      _selectedTime.hour,
      _selectedTime.minute,
    );
    final formDurationMinutes = _selectedLesson != null
        ? SessionCalculationService.calculateSessionDuration(
            _unitsCount, _selectedLesson!.unitDurationMinutes)
        : 50;
    final formEndDateTime =
        formStartDateTime.add(Duration(minutes: formDurationMinutes));

    final busyRoomIds = allSessions
        .where((s) =>
            s.id != widget.session?.id &&
            s.roomId.isNotEmpty &&
            (s.status == 'PLANNED' ||
                s.status == 'IN_PROGRESS' ||
                s.status == 'COMPLETED') &&
            SessionCalculationService.checkTimeOverlap(
              startA: formStartDateTime,
              endA: formEndDateTime,
              startB: s.startTime,
              endB: s.endTime,
            ))
        .map((s) => s.roomId)
        .toSet();

    final busyTeacherIds = allSessions
        .where((s) =>
            s.id != widget.session?.id &&
            s.teacherId.isNotEmpty &&
            (s.status == 'PLANNED' ||
                s.status == 'IN_PROGRESS' ||
                s.status == 'COMPLETED') &&
            SessionCalculationService.checkTimeOverlap(
              startA: formStartDateTime,
              endA: formEndDateTime,
              startB: s.startTime,
              endB: s.endTime,
            ))
        .map((s) => s.teacherId)
        .toSet();

    final busyStudentIds = allSessions
        .where((s) =>
            s.id != widget.session?.id &&
            (s.status == 'PLANNED' ||
                s.status == 'IN_PROGRESS' ||
                s.status == 'COMPLETED') &&
            SessionCalculationService.checkTimeOverlap(
              startA: formStartDateTime,
              endA: formEndDateTime,
              startB: s.startTime,
              endB: s.endTime,
            ))
        .expand((s) => s.studentIds.isNotEmpty ? s.studentIds : [s.studentId])
        .toSet();

    final activeRooms = (roomsAsync.asData?.value ?? [])
        .where((r) => r.isActive && !busyRoomIds.contains(r.id))
        .toList();

    final studentsAsync = ref.watch(studentsStreamProvider);

    final activeLessons =
        (lessonsAsync.asData?.value ?? []).where((l) => l.isActive).toList();

    // Tahrirlash rejimi: stream'lar yuklangach tanlovlarni bir marta to'ldiramiz.
    if (widget.session != null && !_prefilled) {
      final editing = widget.session!;
      final studentsData = studentsAsync.asData?.value;
      final assignmentsData = assignmentsAsync.asData?.value;
      if (studentsData != null &&
          assignmentsData != null &&
          lessonsAsync.asData != null &&
          roomsAsync.asData != null) {
        _prefilled = true;
        _selectedLesson =
            _firstOrNull(activeLessons, (l) => l.id == editing.lessonId);
        _selectedRoom =
            _firstOrNull(activeRooms, (r) => r.id == editing.roomId);
        _selectedAssignment = _firstOrNull(
          assignmentsData,
          (a) =>
              a.isActive &&
              a.lessonId == editing.lessonId &&
              a.teacherId == editing.teacherId,
        );
        final editedStudentIds = editing.studentIds.isNotEmpty
            ? editing.studentIds
            : <String>[editing.studentId];
        _selectedStudents
          ..clear()
          ..addAll(studentsData.where((s) => editedStudentIds.contains(s.id)));
      }
    }

    if (_selectedRoom != null && !activeRooms.contains(_selectedRoom)) {
      _selectedRoom = null;
    }

    final availableAssignments = _selectedLesson == null
        ? <TeacherAssignment>[]
        : (assignmentsAsync.asData?.value ?? [])
            .where((a) =>
                a.lessonId == _selectedLesson!.id &&
                a.isActive &&
                !busyTeacherIds.contains(a.teacherId))
            .toList();

    if (_selectedAssignment != null &&
        !availableAssignments.contains(_selectedAssignment)) {
      _selectedAssignment = null;
    }

    // Eligible students: active students who have an active package with remaining units for selected lesson & not busy
    List<Student> eligibleStudents = [];
    if (_selectedLesson != null) {
      final activePackages = (packagesAsync.asData?.value ?? []).where((p) =>
          p.lessonId == _selectedLesson!.id &&
          p.status == 'ACTIVE' &&
          p.remainingUnits >= _unitsCount);

      final eligibleStudentIds = activePackages.map((p) => p.studentId).toSet();
      final allStudents = studentsAsync.asData?.value ?? [];
      eligibleStudents = allStudents
          .where((s) =>
              s.isActive &&
              eligibleStudentIds.contains(s.id) &&
              !busyStudentIds.contains(s.id))
          .toList();

      _selectedStudents.removeWhere((s) => busyStudentIds.contains(s.id));
    }

    // Filter by search query if any
    final query = _studentSearchController.text.trim().toLowerCase();
    if (query.isNotEmpty) {
      eligibleStudents = eligibleStudents
          .where((s) => s.fullName.toLowerCase().contains(query))
          .toList();
    }

    // Calculation Preview
    int durationMinutes = 0;
    int totalSessionPricePreview = 0;
    int teacherAmountPreview = 0;
    int centerAmountPreview = 0;
    DateTime? previewEndTime;

    if (_selectedLesson != null) {
      durationMinutes = SessionCalculationService.calculateSessionDuration(
        _unitsCount,
        _selectedLesson!.unitDurationMinutes,
      );

      final startDateTime = DateTime(
        _selectedDate.year,
        _selectedDate.month,
        _selectedDate.day,
        _selectedTime.hour,
        _selectedTime.minute,
      );
      previewEndTime = SessionCalculationService.calculateEndDateTime(
          startDateTime, durationMinutes);

      final packagesList = packagesAsync.asData?.value ?? [];
      for (final s in _selectedStudents) {
        final pkg = packagesList.firstWhere(
          (p) =>
              p.studentId == s.id &&
              p.lessonId == _selectedLesson!.id &&
              p.status == 'ACTIVE' &&
              p.remainingUnits >= _unitsCount,
          orElse: () => StudentPackage(
            id: '',
            studentId: s.id,
            studentName: s.fullName,
            lessonId: _selectedLesson!.id,
            lessonNameSnapshot: _selectedLesson!.name,
            unitDurationMinutesSnapshot: 50,
            totalUnitsSnapshot: 0,
            pricePerUnitSnapshot: 0,
            totalDurationMinutesSnapshot: 0,
            totalPriceSnapshot: 0,
            usedUnits: 0,
            remainingUnits: 0,
            status: 'ACTIVE',
            isActive: true,
          ),
        );

        totalSessionPricePreview +=
            SessionCalculationService.calculateSessionPrice(
                _unitsCount, pkg.pricePerUnitSnapshot);
      }

      if (_selectedAssignment != null) {
        final split = SessionCalculationService.calculateFinancialSplit(
          totalSessionPricePreview,
          _selectedAssignment!.teacherPercentage,
        );
        teacherAmountPreview = split['teacherAmount']!;
        centerAmountPreview = split['centerAmount']!;
      }
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.session == null
            ? 'Yangi Mashg‘ulot Yaratish'
            : 'Mashg‘ulotni Tahrirlash'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Center(
          child: Container(
            constraints: const BoxConstraints(maxWidth: 680),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (_errorMessage != null)
                        Container(
                          padding: const EdgeInsets.all(12),
                          margin: const EdgeInsets.only(bottom: 16),
                          decoration: BoxDecoration(
                            color: Colors.red.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: Colors.redAccent),
                          ),
                          child: Text(_errorMessage!,
                              style: const TextStyle(color: Colors.redAccent)),
                        ),

                      // 1. DARS TANLASH
                      DropdownButtonFormField<Lesson>(
                        initialValue: _selectedLesson,
                        decoration: const InputDecoration(
                          labelText: '1. Darsni Tanlang *',
                          prefixIcon: Icon(Icons.book_outlined),
                        ),
                        items: activeLessons
                            .map((l) => DropdownMenuItem(
                                  value: l,
                                  child: Text(l.name),
                                ))
                            .toList(),
                        onChanged: (val) {
                          setState(() {
                            _selectedLesson = val;
                            _selectedAssignment = null;
                            _selectedStudents.clear();
                          });
                        },
                      ),
                      const SizedBox(height: 16),

                      // 1.1 DARS SOATLARI SONI
                      DropdownButtonFormField<int>(
                        initialValue: _unitsCount,
                        decoration: const InputDecoration(
                          labelText: 'Dars soatlari soni *',
                          prefixIcon: Icon(Icons.timelapse_outlined),
                        ),
                        items: List.generate(8, (i) => i + 1)
                            .map((u) => DropdownMenuItem(
                                  value: u,
                                  child: Text(_selectedLesson == null
                                      ? '$u soat'
                                      : '$u soat (${u * _selectedLesson!.unitDurationMinutes} daqiqa)'),
                                ))
                            .toList(),
                        onChanged: (val) => setState(() {
                          _unitsCount = val ?? 1;
                          // Yangi soat soniga yetmaydigan paketli o'quvchilar
                          // ro'yxatdan chiqib ketadi.
                          _selectedStudents.clear();
                        }),
                      ),
                      const SizedBox(height: 16),

                      // 2. XONA TANLASH
                      DropdownButtonFormField<Room>(
                        initialValue: _selectedRoom,
                        decoration: const InputDecoration(
                          labelText: '2. Xonani Tanlang *',
                          prefixIcon: Icon(Icons.meeting_room_outlined),
                        ),
                        items: activeRooms
                            .map((r) => DropdownMenuItem(
                                  value: r,
                                  child: Text(
                                      '${r.name} (Sig‘imi: ${r.capacity} kishi)'),
                                ))
                            .toList(),
                        onChanged: (val) {
                          setState(() {
                            _selectedRoom = val;
                            if (val != null &&
                                _selectedStudents.length > val.capacity) {
                              _selectedStudents.removeRange(
                                  val.capacity, _selectedStudents.length);
                            }
                          });
                        },
                      ),
                      const SizedBox(height: 16),

                      // 3. O‘QITUVCHI TANLASH
                      DropdownButtonFormField<TeacherAssignment>(
                        initialValue: _selectedAssignment,
                        decoration: const InputDecoration(
                          labelText:
                              '3. Darsga Biriktirilgan O‘qituvchini Tanlang *',
                          prefixIcon: Icon(Icons.person_outline),
                        ),
                        items: availableAssignments
                            .map((a) => DropdownMenuItem(
                                  value: a,
                                  child: Text(
                                      '${a.teacherName} (${a.teacherPercentage}%)'),
                                ))
                            .toList(),
                        onChanged: (val) =>
                            setState(() => _selectedAssignment = val),
                      ),
                      const SizedBox(height: 20),

                      // 4. O‘QUVCHILARNI TANLASH (Multi-select)
                      if (_selectedLesson != null) ...[
                        Text(
                          '4. O‘quvchilarni Tanlang (Maksimal: ${_selectedRoom?.capacity ?? '—'} kishi)',
                          style: const TextStyle(
                              fontWeight: FontWeight.bold, fontSize: 14),
                        ),
                        const SizedBox(height: 8),

                        if (_selectedStudents.isNotEmpty) ...[
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: _selectedStudents.map((s) {
                              return Chip(
                                avatar: CircleAvatar(
                                  backgroundColor: Theme.of(context).primaryColor,
                                  child: Text(
                                    s.fullName[0].toUpperCase(),
                                    style: const TextStyle(
                                        color: Colors.white, fontSize: 12),
                                  ),
                                ),
                                label: Text(s.fullName),
                                deleteIcon: const Icon(Icons.close, size: 18),
                                onDeleted: () {
                                  setState(() {
                                    _selectedStudents.remove(s);
                                  });
                                },
                              );
                            }).toList(),
                          ),
                          const SizedBox(height: 12),
                        ],

                        TextFormField(
                          controller: _studentSearchController,
                          decoration: const InputDecoration(
                            hintText: 'O‘quvchini qidirish...',
                            prefixIcon: Icon(Icons.search),
                            isDense: true,
                          ),
                          onChanged: (_) => setState(() {}),
                        ),
                        const SizedBox(height: 8),

                        Container(
                          constraints: const BoxConstraints(maxHeight: 180),
                          decoration: BoxDecoration(
                            border: Border.all(color: Theme.of(context).dividerColor),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: eligibleStudents.isEmpty
                              ? const Padding(
                                  padding: EdgeInsets.all(16),
                                  child: Center(
                                    child: Text(
                                      'Ushbu dars bo‘yicha faol paketi bor o‘quvchi topilmadi',
                                    ),
                                  ),
                                )
                              : ListView.builder(
                                  shrinkWrap: true,
                                  itemCount: eligibleStudents.length,
                                  itemBuilder: (context, index) {
                                    final student = eligibleStudents[index];
                                    final isSelected =
                                        _selectedStudents.contains(student);
                                    return CheckboxListTile(
                                      title: Text(student.fullName),
                                      value: isSelected,
                                      dense: true,
                                      onChanged: (checked) {
                                        setState(() {
                                          if (checked == true) {
                                            if (_selectedRoom != null &&
                                                _selectedStudents.length >=
                                                    _selectedRoom!.capacity) {
                                              ScaffoldMessenger.of(context)
                                                  .showSnackBar(
                                                SnackBar(
                                                  content: Text(
                                                      'Xona sig‘imi cheklangan: ${_selectedRoom!.capacity} ta o‘quvchi'),
                                                ),
                                              );
                                              return;
                                            }
                                            _selectedStudents.add(student);
                                          } else {
                                            _selectedStudents.remove(student);
                                          }
                                        });
                                      },
                                    );
                                  },
                                ),
                        ),
                        const SizedBox(height: 20),
                      ],

                      // 5. VAKTI VA SANASI (READONLY / PREVIEW)
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Theme.of(context).cardColor,
                          borderRadius: BorderRadius.circular(12),
                          border:
                              Border.all(color: Theme.of(context).dividerColor, width: 1),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Row(
                                  children: [
                                    const Icon(Icons.calendar_today,
                                        size: 16, color: Color(0xFF818CF8)),
                                    const SizedBox(width: 8),
                                    Text(
                                      DateFormat('EEEE, d MMMM yyyy')
                                          .format(_selectedDate),
                                      style: const TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 8, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: Theme.of(context).colorScheme.surfaceContainerHighest,
                                    borderRadius: BorderRadius.circular(6),
                                    border: Border.all(
                                        color: Theme.of(context).dividerColor),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: const [
                                      Icon(Icons.lock_outline,
                                          size: 12),
                                      SizedBox(width: 4),
                                      Text(
                                        'Jadval',
                                        style: TextStyle(
                                            fontSize: 10,
                                            fontWeight: FontWeight.bold),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const Divider(height: 24),
                            Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'BOSHLANISHI',
                                        style: TextStyle(
                                          fontSize: 10,
                                          fontWeight: FontWeight.bold,
                                          color: Theme.of(context).hintColor,
                                          letterSpacing: 1,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        _selectedTime.format(context),
                                        style: const TextStyle(
                                          fontSize: 24,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 10, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF4F46E5)
                                        .withValues(alpha: 0.15),
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                  child: const Icon(
                                    Icons.arrow_forward_rounded,
                                    size: 16,
                                    color: Color(0xFF818CF8),
                                  ),
                                ),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.end,
                                    children: [
                                      Text(
                                        'TUGASHI',
                                        style: TextStyle(
                                          fontSize: 10,
                                          fontWeight: FontWeight.bold,
                                          color: Theme.of(context).hintColor,
                                          letterSpacing: 1,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        previewEndTime != null
                                            ? DateFormat('HH:mm')
                                                .format(previewEndTime)
                                            : DateFormat('HH:mm').format(
                                                DateTime(
                                                  _selectedDate.year,
                                                  _selectedDate.month,
                                                  _selectedDate.day,
                                                  _selectedTime.hour,
                                                  _selectedTime.minute,
                                                ).add(
                                                    const Duration(minutes: 50)),
                                              ),
                                        style: const TextStyle(
                                          fontSize: 24,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 24),

                      // FINANCIAL PREVIEW
                      if (_selectedLesson != null &&
                          _selectedStudents.isNotEmpty)
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Colors.indigo.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: Colors.indigoAccent),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('Avtomatik Mashg‘ulot Preview:',
                                  style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: Colors.indigoAccent)),
                              const SizedBox(height: 8),
                              Text(
                                  '• Xona: ${_selectedRoom?.name ?? "-"} (Maks ${_selectedRoom?.capacity ?? 0} kishi)'),
                              Text(
                                  '• O‘quvchilar soni: ${_selectedStudents.length} kishi'),
                              Text(
                                  '• Vaqti: ${_selectedTime.format(context)} ➔ ${previewEndTime != null ? DateFormat('HH:mm').format(previewEndTime) : "-"} ($durationMinutes daqiqa)'),
                              Text(
                                  '• Umumiy Mashg‘ulot Tushumi: ${AppFormatters.formatMoney(totalSessionPricePreview)}'),
                              Text(
                                  '• O‘qituvchi Ulushi: ${AppFormatters.formatMoney(teacherAmountPreview)}'),
                              Text(
                                  '• Markaz Ulushi: ${AppFormatters.formatMoney(centerAmountPreview)}'),
                            ],
                          ),
                        ),
                      const SizedBox(height: 24),

                      TextFormField(
                        controller: _noteController,
                        decoration:
                            const InputDecoration(labelText: 'Izoh (Ixtiyoriy)'),
                        maxLines: 2,
                      ),
                      const SizedBox(height: 24),
                      SizedBox(
                        width: double.infinity,
                        height: 50,
                        child: ElevatedButton(
                          onPressed: _isLoading ? null : _saveSession,
                          child: _isLoading
                              ? const CircularProgressIndicator(
                                  color: Colors.white)
                              : Text(widget.session == null
                                  ? 'Mashg‘ulotni Saqlash'
                                  : 'O‘zgarishlarni Saqlash'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
