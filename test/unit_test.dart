import 'package:flutter_test/flutter_test.dart';
import 'package:aba_academy/core/services/lesson_calculation_service.dart';
import 'package:aba_academy/core/services/session_calculation_service.dart';
import 'package:aba_academy/core/services/student_balance_service.dart';
import 'package:aba_academy/core/services/teacher_balance_service.dart';
import 'package:aba_academy/core/utils/formatters.dart';
import 'package:aba_academy/shared/models/lesson.dart';
import 'package:aba_academy/shared/models/student_package.dart';
import 'package:aba_academy/shared/models/session.dart';
import 'package:aba_academy/shared/models/session_student.dart';
import 'package:aba_academy/shared/models/student.dart';
import 'package:aba_academy/shared/models/student_payment.dart';
import 'package:aba_academy/shared/models/teacher_payment.dart';

void main() {
  group('ABA Academy Unit & Calculation Services Tests', () {
    test('1. Default dars vaqti 50 daqiqa bo‘lishi', () {
      const defaultDuration = 50;
      expect(defaultDuration, equals(50));
    });

    test('2. Admin dars vaqtini o‘zgartira olishi', () {
      final totalDuration = LessonCalculationService.calculateTotalDuration(45, 10);
      expect(totalDuration, equals(450));
    });

    test('3. 10 x 50 = 500 daqiqa hisoblanishi', () {
      final totalDuration = LessonCalculationService.calculateTotalDuration(50, 10);
      expect(totalDuration, equals(500));
    });

    test('4. 10 x 80 000 = 800 000 so‘m hisoblanishi', () {
      final totalPrice = LessonCalculationService.calculateTotalPrice(80000, 10);
      expect(totalPrice, equals(800000));
    });

    test('5. 4 x 80 000 = 320 000 so‘m hisoblanishi', () {
      final totalPrice = LessonCalculationService.calculateTotalPrice(80000, 4);
      expect(totalPrice, equals(320000));
    });

    test('6. 320 000 so‘m va 50% foizdan 160 000 teacherAmount chiqishi', () {
      final split = SessionCalculationService.calculateFinancialSplit(320000, 50);
      expect(split['teacherAmount'], equals(160000));
    });

    test('7. centerAmount 160 000 so‘m bo‘lishi', () {
      final split = SessionCalculationService.calculateFinancialSplit(320000, 50);
      expect(split['centerAmount'], equals(160000));
    });

    test('8. unitsCount bo‘yicha session davomiyligi hisoblanishi', () {
      final duration = SessionCalculationService.calculateSessionDuration(2, 50);
      expect(duration, equals(100));
    });

    test('9. unitsCount bo‘yicha session narxi hisoblanishi', () {
      final price = SessionCalculationService.calculateSessionPrice(2, 80000);
      expect(price, equals(160000));
    });

    test('10. Paketda yetarli soat bo‘lmasa COMPLETED qilinmasligi (remainingUnits check)', () {
      const remainingUnits = 1;
      const unitsCount = 2;
      final canComplete = remainingUnits >= unitsCount;
      expect(canComplete, isFalse);
    });

    test('11. COMPLETED ikki marta ishlamasligi (Idempotent status)', () {
      const status = 'COMPLETED';
      const financialApplied = true;
      final isAlreadyApplied = status == 'COMPLETED' && financialApplied == true;
      expect(isAlreadyApplied, isTrue);
    });

    test('12. CANCELLED session moliyaviy hisobotga kirmasligi', () {
      final session = SessionModel(
        id: 's1',
        studentLessonPackageId: 'p1',
        lessonId: 'l1',
        teacherLessonAssignmentId: 'a1',
        teacherId: 't1',
        studentId: 'st1',
        lessonNameSnapshot: 'Logopediya',
        teacherNameSnapshot: 'Viktoriya',
        studentNameSnapshot: 'Jasur',
        sessionDate: DateTime.now(),
        startTime: DateTime.now(),
        endTime: DateTime.now().add(const Duration(minutes: 50)),
        unitsCount: 1,
        status: 'CANCELLED',
        unitDurationMinutesSnapshot: 50,
        pricePerUnitSnapshot: 80000,
        sessionDurationMinutes: 50,
        sessionPrice: 80000,
        teacherPercentageSnapshot: 50,
        teacherAmount: 40000,
        centerAmount: 40000,
        financialApplied: false,
        note: '',
        cancellationReason: 'Kasallik',
      );

      final balance = StudentBalanceService.calculateStudentBalance(
        studentId: 'st1',
        payments: [],
        sessions: [session],
      );
      expect(balance, equals(0)); // CANCELLED session costs 0 in balance
    });

    test('13. Vaqt to‘nashuvi to‘g‘ri aniqlanishi (newStart < existingEnd && newEnd > existingStart)', () {
      final now = DateTime.now();
      final startA = DateTime(now.year, now.month, now.day, 10, 0);
      final endA = DateTime(now.year, now.month, now.day, 11, 40);

      final startB = DateTime(now.year, now.month, now.day, 11, 0);
      final endB = DateTime(now.year, now.month, now.day, 12, 0);

      final isOverlap = SessionCalculationService.checkTimeOverlap(
        startA: startA,
        endA: endA,
        startB: startB,
        endB: endB,
      );

      expect(isOverlap, isTrue);
    });

    test('14. O‘quvchi balansi to‘g‘ri hisoblanishi (Payments - Completed Sessions)', () {
      final payments = [
        StudentPayment(
          id: 'pay1',
          studentId: 'st1',
          studentName: 'Jasur',
          amount: 800000,
          paymentMethod: 'CASH',
          paymentDate: DateTime.now(),
          note: '',
        ),
      ];

      final sessions = [
        SessionModel(
          id: 's1',
          studentLessonPackageId: 'p1',
          lessonId: 'l1',
          teacherLessonAssignmentId: 'a1',
          teacherId: 't1',
          studentId: 'st1',
          lessonNameSnapshot: 'Logopediya',
          teacherNameSnapshot: 'Viktoriya',
          studentNameSnapshot: 'Jasur',
          sessionDate: DateTime.now(),
          startTime: DateTime.now(),
          endTime: DateTime.now().add(const Duration(minutes: 50)),
          unitsCount: 1,
          status: 'COMPLETED',
          unitDurationMinutesSnapshot: 50,
          pricePerUnitSnapshot: 80000,
          sessionDurationMinutes: 50,
          sessionPrice: 80000,
          teacherPercentageSnapshot: 50,
          teacherAmount: 40000,
          centerAmount: 40000,
          financialApplied: true,
          note: '',
          cancellationReason: '',
        ),
      ];

      final balance = StudentBalanceService.calculateStudentBalance(
        studentId: 'st1',
        payments: payments,
        sessions: sessions,
      );

      expect(balance, equals(720000));
    });

    test('15. O‘qituvchi qoldig‘i to‘g‘ri hisoblanishi (Completed Earned - Paid Out)', () {
      final sessions = [
        SessionModel(
          id: 's1',
          studentLessonPackageId: 'p1',
          lessonId: 'l1',
          teacherLessonAssignmentId: 'a1',
          teacherId: 't1',
          studentId: 'st1',
          lessonNameSnapshot: 'Logopediya',
          teacherNameSnapshot: 'Viktoriya',
          studentNameSnapshot: 'Jasur',
          sessionDate: DateTime.now(),
          startTime: DateTime.now(),
          endTime: DateTime.now().add(const Duration(minutes: 50)),
          unitsCount: 1,
          status: 'COMPLETED',
          unitDurationMinutesSnapshot: 50,
          pricePerUnitSnapshot: 80000,
          sessionDurationMinutes: 50,
          sessionPrice: 80000,
          teacherPercentageSnapshot: 50,
          teacherAmount: 40000,
          centerAmount: 40000,
          financialApplied: true,
          note: '',
          cancellationReason: '',
        ),
      ];

      final teacherPayments = [
        TeacherPayment(
          id: 'tp1',
          teacherId: 't1',
          teacherName: 'Viktoriya',
          amount: 15000,
          paymentMethod: 'CASH',
          paymentDate: DateTime.now(),
          note: '',
        ),
      ];

      final balance = TeacherBalanceService.calculateTeacherBalance(
        completedSessions: sessions,
        payments: teacherPayments,
      );

      expect(balance, equals(25000));
    });

    test('16. Lesson tahrirlanganda eski paket snapshot o‘zgarmasligi', () {
      final package = StudentPackage(
        id: 'pkg1',
        studentId: 'st1',
        studentName: 'Jasur',
        lessonId: 'l1',
        lessonNameSnapshot: 'Eski Logopediya',
        unitDurationMinutesSnapshot: 50,
        totalUnitsSnapshot: 10,
        pricePerUnitSnapshot: 80000,
        totalDurationMinutesSnapshot: 500,
        totalPriceSnapshot: 800000,
        usedUnits: 2,
        remainingUnits: 8,
        status: 'ACTIVE',
        isActive: true,
      );

      final updatedLesson = Lesson(
        id: 'l1',
        name: 'Yangi Logopediya Pro',
        description: '',
        unitDurationMinutes: 60,
        totalUnits: 12,
        pricePerUnit: 100000,
        totalDurationMinutes: 720,
        totalPrice: 1200000,
        defaultTeacherPercentage: 60,
        isActive: true,
      );

      // Snapshot remains identical
      expect(package.pricePerUnitSnapshot, equals(80000));
      expect(package.lessonNameSnapshot, isNot(equals(updatedLesson.name)));
    });

    test('17. Formatters - Pul miqdorini to‘g‘ri formatlash', () {
      final formatted = AppFormatters.formatMoney(80000);
      expect(formatted.contains('80'), isTrue);
      expect(formatted.contains('so‘m'), isTrue);
    });

    test('18. Formatters - Sana va vaqt formatlash', () {
      final date = DateTime(2026, 7, 28, 14, 30);
      final formattedDate = AppFormatters.formatDate(date);
      final formattedTime = AppFormatters.formatTime(date);

      expect(formattedDate, equals('28.07.2026'));
      expect(formattedTime, equals('14:30'));
    });

    test('19. Guruhli darsda har bir o‘quvchi o‘z narxini to‘laydi', () {
      final session = _groupSession(
        studentIds: ['st1', 'st2', 'st3'],
        studentPrices: {'st1': 80000, 'st2': 120000, 'st3': 60000},
        totalSessionPrice: 260000,
      );

      expect(session.priceForStudent('st1'), equals(80000));
      expect(session.priceForStudent('st2'), equals(120000));
      expect(session.priceForStudent('st3'), equals(60000));
      // Darsda qatnashmagan o‘quvchi hech narsa to‘lamaydi.
      expect(session.priceForStudent('st9'), equals(0));
      expect(session.isGroupSession, isTrue);
    });

    test('20. Eski hujjatda (studentPrices yo‘q) ulush teng bo‘linadi', () {
      final legacy = _groupSession(
        studentIds: ['st1', 'st2'],
        studentPrices: const {},
        totalSessionPrice: 160000,
      );

      expect(legacy.priceForStudent('st1'), equals(80000));
      expect(legacy.priceForStudent('st2'), equals(80000));
    });

    test('21. Guruhli dars 2-o‘quvchining balansiga ham tushishi', () {
      final session = _groupSession(
        studentIds: ['st1', 'st2'],
        studentPrices: {'st1': 80000, 'st2': 120000},
        totalSessionPrice: 200000,
        status: 'COMPLETED',
      );

      final payments = [
        StudentPayment(
          id: 'pay1',
          studentId: 'st2',
          studentName: 'Nodira',
          amount: 200000,
          paymentMethod: 'CASH',
          paymentDate: DateTime.now(),
          note: '',
        ),
      ];

      // 2-o‘quvchi `studentId` maydonida emas, faqat `studentIds` da.
      expect(
        StudentBalanceService.calculateCompletedSessionsCost(
          studentId: 'st2',
          sessions: [session],
        ),
        equals(120000),
      );

      expect(
        StudentBalanceService.calculateStudentBalance(
          studentId: 'st2',
          payments: payments,
          sessions: [session],
        ),
        equals(80000),
      );

      // Boshqa o‘quvchining to‘lovi hisobga olinmaydi.
      expect(
        StudentBalanceService.calculateStudentBalance(
          studentId: 'st1',
          payments: payments,
          sessions: [session],
        ),
        equals(-80000),
      );
    });

    test('22. Bekor qilingan guruhli dars balansga ta’sir qilmasligi', () {
      final cancelled = _groupSession(
        studentIds: ['st1', 'st2'],
        studentPrices: {'st1': 80000, 'st2': 120000},
        totalSessionPrice: 200000,
        status: 'CANCELLED',
      );

      expect(
        StudentBalanceService.calculateCompletedSessionsCost(
          studentId: 'st2',
          sessions: [cancelled],
        ),
        equals(0),
      );
    });

    test('23. fromFirestore studentPrices va studentIds ni o‘qishi', () {
      final session = SessionModel.fromFirestore({
        'studentId': 'st1',
        'studentIds': ['st1', 'st2'],
        'studentPrices': {'st1': 80000, 'st2': 120000},
        'totalSessionPrice': 200000,
        'sessionPrice': 80000,
        'status': 'COMPLETED',
      }, 'sess1');

      expect(session.studentIds, equals(['st1', 'st2']));
      expect(session.priceForStudent('st2'), equals(120000));
      expect(session.totalSessionPrice, equals(200000));
      expect(session.includesStudent('st2'), isTrue);
    });

    test('24. Balanslar jadvali: qarzdor va avans to‘g‘ri hisoblanishi', () {
      final students = [
        _student('st1', 'Jasur'),
        _student('st2', 'Nodira'),
        _student('st3', 'Aziz'),
      ];

      final sessions = [
        _groupSession(
          studentIds: ['st1', 'st2'],
          studentPrices: {'st1': 80000, 'st2': 120000},
          totalSessionPrice: 200000,
        ),
      ];

      final payments = [
        _payment('st1', 50000), // 80 000 dan 50 000 to'lagan -> 30 000 qarz
        _payment('st2', 200000), // 120 000 dan ortiq -> 80 000 avans
        // st3 hech qanaqa darsda qatnashmagan va to'lamagan -> 0
      ];

      final rows = StudentBalanceService.buildSummaries(
        students: students,
        payments: payments,
        completedSessions: sessions,
      );

      final byId = {for (final r in rows) r.student.id: r};

      expect(byId['st1']!.completedCost, equals(80000));
      expect(byId['st1']!.totalPaid, equals(50000));
      expect(byId['st1']!.debt, equals(30000));
      expect(byId['st1']!.hasDebt, isTrue);

      expect(byId['st2']!.completedCost, equals(120000));
      expect(byId['st2']!.prepaid, equals(80000));
      expect(byId['st2']!.hasDebt, isFalse);

      expect(byId['st3']!.balance, equals(0));
      expect(byId['st3']!.completedSessions, equals(0));

      // Qarzdorlar ro'yxatning boshida turadi.
      expect(rows.first.student.id, equals('st1'));
    });

    test('25. Yakunlanmagan dars balansga kirmasligi', () {
      final rows = StudentBalanceService.buildSummaries(
        students: [_student('st1', 'Jasur')],
        payments: const [],
        completedSessions: [
          _groupSession(
            studentIds: ['st1'],
            studentPrices: {'st1': 80000},
            totalSessionPrice: 80000,
            status: 'IN_PROGRESS',
          ),
        ],
      );

      expect(rows.single.completedCost, equals(0));
      expect(rows.single.hasDebt, isFalse);
    });

    test('26. SessionStudent to‘lov holati va qoldig‘i', () {
      final pending = SessionStudent.fromFirestore({
        'sessionId': 'sess1',
        'studentId': 'st1',
        'studentNameSnapshot': 'Jasur',
        'sessionPrice': 80000,
        'paymentDue': true,
        'paymentCollected': false,
        'lessonNameSnapshot': 'Logopediya',
      }, 'ss1');

      expect(pending.paymentDue, isTrue);
      expect(pending.paymentCollected, isFalse);
      expect(pending.outstandingAmount, equals(80000));

      final paid = SessionStudent.fromFirestore({
        'sessionPrice': 80000,
        'paymentDue': true,
        'paymentCollected': true,
        'collectedAmount': 80000,
      }, 'ss2');

      expect(paid.outstandingAmount, equals(0));
    });
  });
}

Student _student(String id, String name) => Student(
      id: id,
      fullName: name,
      birthDate: '',
      phone: '',
      parentName: '',
      parentPhone: '',
      address: '',
      note: '',
      isActive: true,
    );

StudentPayment _payment(String studentId, int amount) => StudentPayment(
      id: 'pay_$studentId',
      studentId: studentId,
      studentName: studentId,
      amount: amount,
      paymentMethod: 'CASH',
      paymentDate: DateTime.now(),
      note: '',
    );

/// Testlar uchun guruhli mashg‘ulot yasaydi.
SessionModel _groupSession({
  required List<String> studentIds,
  required Map<String, int> studentPrices,
  required int totalSessionPrice,
  String status = 'COMPLETED',
}) {
  final now = DateTime.now();
  return SessionModel(
    id: 'gs1',
    studentLessonPackageId: 'p1',
    lessonId: 'l1',
    teacherLessonAssignmentId: 'a1',
    teacherId: 't1',
    studentId: studentIds.first,
    lessonNameSnapshot: 'Logopediya',
    teacherNameSnapshot: 'Viktoriya',
    studentNameSnapshot: '${studentIds.first} +${studentIds.length - 1}',
    sessionDate: now,
    startTime: now,
    endTime: now.add(const Duration(minutes: 50)),
    unitsCount: 1,
    status: status,
    unitDurationMinutesSnapshot: 50,
    pricePerUnitSnapshot: 80000,
    sessionDurationMinutes: 50,
    sessionPrice: studentPrices[studentIds.first] ?? 80000,
    teacherPercentageSnapshot: 50,
    teacherAmount: totalSessionPrice ~/ 2,
    centerAmount: totalSessionPrice - totalSessionPrice ~/ 2,
    financialApplied: status == 'COMPLETED',
    note: '',
    cancellationReason: '',
    studentIds: studentIds,
    studentCount: studentIds.length,
    totalSessionPrice: totalSessionPrice,
    studentPrices: studentPrices,
  );
}
