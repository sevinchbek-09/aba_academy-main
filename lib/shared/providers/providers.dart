import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:flutter/material.dart';
import '../../core/auth/auth_controller.dart';
import '../../core/firebase/app_firestore.dart';
import '../../core/network/connectivity_service.dart';
import '../../core/services/session_status_automation_service.dart';
import '../../core/services/student_balance_service.dart';
import '../../core/theme/theme_controller.dart';
import '../models/admin_user.dart';
import '../models/calendar_settings.dart';
import '../models/lesson.dart';
import '../models/student.dart';
import '../models/student_package.dart';
import '../models/teacher.dart';
import '../models/teacher_assignment.dart';
import '../models/room.dart';
import '../models/session.dart';
import '../models/session_student.dart';
import '../models/student_payment.dart';
import '../models/teacher_payment.dart';

import '../repositories/audit_log_repository.dart';
import '../repositories/lesson_repository.dart';
import '../repositories/teacher_repository.dart';
import '../repositories/student_repository.dart';
import '../repositories/teacher_assignment_repository.dart';
import '../repositories/student_package_repository.dart';
import '../repositories/room_repository.dart';
import '../repositories/session_repository.dart' show SessionRepository, SessionTotals;
import '../repositories/payment_repository.dart';

import '../repositories/firestore_impl/firestore_audit_log_repository.dart';
import '../repositories/firestore_impl/firestore_lesson_repository.dart';
import '../repositories/firestore_impl/firestore_teacher_repository.dart';
import '../repositories/firestore_impl/firestore_student_repository.dart';
import '../repositories/firestore_impl/firestore_teacher_assignment_repository.dart';
import '../repositories/firestore_impl/firestore_student_package_repository.dart';
import '../repositories/firestore_impl/firestore_room_repository.dart';
import '../repositories/firestore_impl/firestore_session_repository.dart';
import '../repositories/firestore_impl/firestore_payment_repository.dart';

import '../services/functions_service.dart';

/// Cloud Functions hozircha deploy qilinmagan. Bu servis kelajakda
/// repository implementatsiyalarini almashtirish uchun tayyor turibdi —
/// UI'dan to'g'ridan-to'g'ri chaqirmang.
final functionsServiceProvider =
    Provider<FunctionsService>((ref) => FunctionsService());

final firebaseAuthProvider =
    Provider<FirebaseAuth>((ref) => FirebaseAuth.instance);
final firestoreProvider =
    Provider<FirebaseFirestore>((ref) => AppFirestore.instance);
final connectivityServiceProvider =
    Provider<ConnectivityService>((ref) => ConnectivityService());

/// Auth + ADMIN hujjati holatini kuzatuvchi kontroller (router guard uchun).
final authControllerProvider = ChangeNotifierProvider<AuthController>((ref) {
  return AuthController(
    ref.watch(firebaseAuthProvider),
    ref.watch(firestoreProvider),
  );
});

/// Joriy faol adminning UID'i. Admin aniqlanmagan bo'lsa bo'sh satr qaytaradi.
final adminUidProvider = Provider<String>((ref) {
  return ref.watch(authControllerProvider).adminUid;
});

/// Ko'rinish rejimi (yorug' / qorong'i / tizim).
final themeControllerProvider = Provider<ThemeController>((ref) {
  return ThemeController(ref.watch(firestoreProvider));
});

final themeModeProvider = StreamProvider<ThemeMode>((ref) {
  return ref.watch(themeControllerProvider).watchMode();
});

final calendarSettingsProvider = StreamProvider<CalendarSettings>((ref) {
  final firestore = ref.watch(firestoreProvider);
  return firestore.collection('settings').doc('calendar').snapshots().map((doc) {
    if (!doc.exists) {
      return CalendarSettings();
    }
    final data = doc.data()!;
    final startParts = (data['startHour'] as String? ?? '08:30').split(':');
    final endParts = (data['endHour'] as String? ?? '18:30').split(':');
    return CalendarSettings(
      startHour: TimeOfDay(
          hour: int.parse(startParts[0]), minute: int.parse(startParts[1])),
      endHour: TimeOfDay(
          hour: int.parse(endParts[0]), minute: int.parse(endParts[1])),
      slotDurationMinutes: data['slotDurationMinutes'] as int? ?? 50,
    );
  }).handleError((_) => CalendarSettings());
});

final sessionStatusAutomationServiceProvider =
    Provider<SessionStatusAutomationService>((ref) {
  final service = SessionStatusAutomationService(
    ref.watch(firestoreProvider),
    ref.watch(sessionRepositoryProvider),
  );

  // Faqat faol admin tasdiqlanganda avtomatik tekshiruvni yoqamiz.
  final auth = ref.watch(authControllerProvider);
  if (auth.status == AuthStatus.admin && auth.adminUid.isNotEmpty) {
    service.startPeriodicCheck(auth.adminUid);
  } else {
    service.stopPeriodicCheck();
  }

  ref.onDispose(service.stopPeriodicCheck);

  return service;
});

final authStateProvider = StreamProvider<User?>((ref) {
  return ref.watch(firebaseAuthProvider).authStateChanges();
});

/// Joriy admin profili (`users/{uid}`). Faqat faol ADMIN uchun to'ldiriladi.
final currentAdminUserProvider = Provider<AdminUser?>((ref) {
  return ref.watch(authControllerProvider).adminUser;
});

// Repositories Providers
final auditLogRepositoryProvider = Provider<AuditLogRepository>((ref) {
  return FirestoreAuditLogRepository(ref.watch(firestoreProvider));
});

final lessonRepositoryProvider = Provider<LessonRepository>((ref) {
  return FirestoreLessonRepository(
    ref.watch(firestoreProvider),
    ref.watch(auditLogRepositoryProvider),
  );
});

final teacherRepositoryProvider = Provider<TeacherRepository>((ref) {
  return FirestoreTeacherRepository(
    ref.watch(firestoreProvider),
    ref.watch(auditLogRepositoryProvider),
  );
});

final studentRepositoryProvider = Provider<StudentRepository>((ref) {
  return FirestoreStudentRepository(
    ref.watch(firestoreProvider),
    ref.watch(auditLogRepositoryProvider),
  );
});

final teacherAssignmentRepositoryProvider =
    Provider<TeacherAssignmentRepository>((ref) {
  return FirestoreTeacherAssignmentRepository(
    ref.watch(firestoreProvider),
    ref.watch(auditLogRepositoryProvider),
  );
});

final studentPackageRepositoryProvider =
    Provider<StudentPackageRepository>((ref) {
  return FirestoreStudentPackageRepository(
    ref.watch(firestoreProvider),
    ref.watch(auditLogRepositoryProvider),
  );
});

final sessionRepositoryProvider = Provider<SessionRepository>((ref) {
  return FirestoreSessionRepository(
    ref.watch(firestoreProvider),
    ref.watch(auditLogRepositoryProvider),
  );
});

final paymentRepositoryProvider = Provider<PaymentRepository>((ref) {
  return FirestorePaymentRepository(
    ref.watch(firestoreProvider),
    ref.watch(auditLogRepositoryProvider),
  );
});

final roomRepositoryProvider = Provider<RoomRepository>((ref) {
  return FirestoreRoomRepository(
    ref.watch(firestoreProvider),
    ref.watch(auditLogRepositoryProvider),
  );
});

// Stream Providers
final lessonsStreamProvider = StreamProvider<List<Lesson>>((ref) {
  return ref.watch(lessonRepositoryProvider).getLessonsStream();
});

final teachersStreamProvider = StreamProvider<List<Teacher>>((ref) {
  return ref.watch(teacherRepositoryProvider).getTeachersStream();
});

final studentsStreamProvider = StreamProvider<List<Student>>((ref) {
  return ref.watch(studentRepositoryProvider).getStudentsStream();
});

final teacherAssignmentsStreamProvider =
    StreamProvider<List<TeacherAssignment>>((ref) {
  return ref.watch(teacherAssignmentRepositoryProvider).getAssignmentsStream();
});

final studentPackagesStreamProvider =
    StreamProvider<List<StudentPackage>>((ref) {
  return ref.watch(studentPackageRepositoryProvider).getPackagesStream();
});

/// Mashg'ulot oqimlari uchun sana oralig'i kaliti.
///
/// `from` kiritilgan, `to` kiritilmagan. Record bo'lgani uchun bir xil
/// qiymatlar bir xil provider'ga tushadi (qayta yaratilmaydi) - shuning
/// uchun har doim kun boshiga normallashtirilgan sana bering.
typedef SessionRange = ({DateTime from, DateTime to});

/// Faqat berilgan oraliqdagi mashg'ulotlar (kalendar, dashboard, hisobotlar).
///
/// `autoDispose` - kalendarda kun/hafta almashtirilganda eski oraliqning
/// Firestore listener'i yopiladi (aks holda ular yig'ilib qolar edi).
final sessionsInRangeStreamProvider =
    StreamProvider.autoDispose.family<List<SessionModel>, SessionRange>((ref, range) {
  return ref
      .watch(sessionRepositoryProvider)
      .getSessionsInRangeStream(range.from, range.to);
});

/// Bitta o'quvchining barcha mashg'ulotlari (guruhli darslar ham kiradi).
final studentSessionsStreamProvider =
    StreamProvider.autoDispose.family<List<SessionModel>, String>((ref, studentId) {
  return ref
      .watch(sessionRepositoryProvider)
      .getSessionsForStudentStream(studentId);
});

/// Bitta o'qituvchining barcha mashg'ulotlari.
final teacherSessionsStreamProvider =
    StreamProvider.autoDispose.family<List<SessionModel>, String>((ref, teacherId) {
  return ref
      .watch(sessionRepositoryProvider)
      .getSessionsForTeacherStream(teacherId);
});

/// Butun tarix bo'yicha yakunlangan mashg'ulotlar summasi (aggregate query).
final completedSessionTotalsProvider =
    FutureProvider.autoDispose<SessionTotals>((ref) async {
  return ref.watch(sessionRepositoryProvider).getCompletedTotals();
});

/// To'lov kutayotgan o'quvchilar: darsi boshlangan/yakunlangan, lekin puli
/// olinmagan yozuvlar. Bildirishnoma va menyudagi belgi shu oqimga tayanadi.
///
/// `autoDispose` EMAS — [MainLayout] doimo kuzatib turadi.
final pendingStudentPaymentsProvider =
    StreamProvider<List<SessionStudent>>((ref) {
  return ref.watch(sessionRepositoryProvider).getPendingPaymentsStream();
});

/// Bitta o'quvchining to'lovlar tarixi (eng yangisi birinchi).
final studentPaymentHistoryProvider =
    StreamProvider.autoDispose.family<List<StudentPayment>, String>(
        (ref, studentId) {
  return ref
      .watch(paymentRepositoryProvider)
      .getPaymentsForStudentStream(studentId);
});

/// Barcha o'quvchilar balansi (qancha to'lagan / qancha qarzi bor).
///
/// Bir martalik o'qish: sahifa ochilganda hisoblanadi, doimiy listener
/// ochilmaydi. Yangilash uchun `ref.invalidate(studentBalancesProvider)`.
final studentBalancesProvider =
    FutureProvider.autoDispose<List<StudentBalanceSummary>>((ref) async {
  final students = await ref.watch(studentRepositoryProvider).getStudents();
  final payments =
      await ref.watch(paymentRepositoryProvider).getStudentPayments();
  final sessions =
      await ref.watch(sessionRepositoryProvider).getCompletedSessions();

  return StudentBalanceService.buildSummaries(
    students: students.where((s) => s.isActive).toList(),
    payments: payments,
    completedSessions: sessions,
  );
});

/// Butun tarix bo'yicha to'lovlar summasi (aggregate query).
final studentPaymentsTotalProvider = FutureProvider.autoDispose<int>((ref) async {
  return ref.watch(paymentRepositoryProvider).getStudentPaymentsTotal();
});

final teacherPaymentsTotalProvider = FutureProvider.autoDispose<int>((ref) async {
  return ref.watch(paymentRepositoryProvider).getTeacherPaymentsTotal();
});

final studentPaymentsInRangeStreamProvider =
    StreamProvider.autoDispose.family<List<StudentPayment>, SessionRange>((ref, range) {
  return ref
      .watch(paymentRepositoryProvider)
      .getStudentPaymentsInRangeStream(range.from, range.to);
});

final teacherPaymentsInRangeStreamProvider =
    StreamProvider.autoDispose.family<List<TeacherPayment>, SessionRange>((ref, range) {
  return ref
      .watch(paymentRepositoryProvider)
      .getTeacherPaymentsInRangeStream(range.from, range.to);
});

final studentPaymentsStreamProvider =
    StreamProvider<List<StudentPayment>>((ref) {
  return ref.watch(paymentRepositoryProvider).getStudentPaymentsStream();
});

final teacherPaymentsStreamProvider =
    StreamProvider<List<TeacherPayment>>((ref) {
  return ref.watch(paymentRepositoryProvider).getTeacherPaymentsStream();
});

final roomsStreamProvider = StreamProvider<List<Room>>((ref) {
  return ref.watch(roomRepositoryProvider).getRoomsStream();
});
