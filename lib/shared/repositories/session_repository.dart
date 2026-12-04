import '../models/session.dart';
import '../models/session_student.dart';

/// Mashg'ulotlarda ruxsat etilgan statuslar.
class SessionStatus {
  static const planned = 'PLANNED';
  static const inProgress = 'IN_PROGRESS';
  static const completed = 'COMPLETED';
  static const missed = 'MISSED';
  static const rescheduled = 'RESCHEDULED';
  static const cancelled = 'CANCELLED';
  static const studentAbsent = 'STUDENT_ABSENT';
  static const teacherAbsent = 'TEACHER_ABSENT';

  static const all = <String>{
    planned,
    inProgress,
    completed,
    missed,
    rescheduled,
    cancelled,
    studentAbsent,
    teacherAbsent,
  };

  /// Xona/o'qituvchi/o'quvchi bandligini egallaydigan statuslar.
  static const occupying = <String>{planned, inProgress, completed};

  /// Tahrirlash mumkin bo'lgan statuslar.
  static const editable = <String>{planned};

  /// Boshqa vaqtga ko'chirish mumkin bo'lgan statuslar.
  static const reschedulable = <String>{planned, inProgress, missed};
}

/// `COMPLETED` mashg'ulotlar bo'yicha umumiy summalar (Firestore aggregate
/// query natijasi - butun kolleksiyani o'qimasdan hisoblanadi).
class SessionTotals {
  final int totalPrice;
  final int teacherAmount;
  final int centerAmount;

  const SessionTotals({
    this.totalPrice = 0,
    this.teacherAmount = 0,
    this.centerAmount = 0,
  });
}

abstract class SessionRepository {
  /// DIQQAT: butun `sessions` kolleksiyasini o'qiydi. UI'da ishlatmang -
  /// [getSessionsInRangeStream], [getSessionsForStudentStream] yoki
  /// [getSessionsForTeacherStream] dan foydalaning.
  Stream<List<SessionModel>> getSessionsStream();

  /// [from] va [to] berilsa, faqat shu oraliqdagi mashg'ulotlar o'qiladi.
  Stream<List<SessionModel>> getSessionsInRangeStream(DateTime from, DateTime to);

  /// Bitta o'quvchining barcha mashg'ulotlari (guruhli darslar ham).
  Stream<List<SessionModel>> getSessionsForStudentStream(String studentId);

  /// Bitta o'qituvchining barcha mashg'ulotlari.
  Stream<List<SessionModel>> getSessionsForTeacherStream(String teacherId);

  /// `COMPLETED` mashg'ulotlar bo'yicha umumiy moliyaviy summalar.
  Future<SessionTotals> getCompletedTotals();

  Future<List<SessionModel>> getSessions();

  /// Barcha yakunlangan mashg'ulotlar (bir martalik o'qish — balans jadvali
  /// uchun; doimiy listener ochilmaydi).
  Future<List<SessionModel>> getCompletedSessions();

  Future<List<SessionStudent>> getSessionStudents(String sessionId);

  /// To'lov kutayotgan yozuvlar: darsi boshlangan, lekin puli olinmagan
  /// o'quvchilar (`sessionStudents` collection group bo'yicha).
  Stream<List<SessionStudent>> getPendingPaymentsStream();

  /// Bitta o'quvchidan mashg'ulot uchun pul qabul qiladi.
  ///
  /// Atomik ravishda: `studentPayments` hujjatini yaratadi, `sessionStudents`
  /// yozuvini `paymentCollected` deb belgilaydi va mashg'ulotning umumiy
  /// to'lov holatini yangilaydi. Ikki marta chaqirilsa hech narsa qilmaydi.
  Future<void> collectStudentPayment({
    required String sessionId,
    required String sessionStudentId,
    required int amount,
    required String paymentMethod,
    required String adminUid,
    String note = '',
  });

  /// Bitta yoki guruhli mashg'ulot yaratadi (batch — atomik).
  Future<void> createSession({
    required SessionModel session,
    required List<SessionStudent> sessionStudents,
    required String adminUid,
  });

  /// Faqat `PLANNED` holatidagi mashg'ulotni tahrirlaydi.
  Future<void> updateSession({
    required String sessionId,
    required SessionModel session,
    required List<SessionStudent> sessionStudents,
    required String adminUid,
  });

  Future<void> completeSessionTransaction(String sessionId, String adminUid);

  Future<void> cancelCompletedSessionTransaction(
      String sessionId, String reason, String adminUid);

  Future<void> changeSessionStatus(
      String sessionId, String status, String adminUid);

  Future<void> startSession(String sessionId, String adminUid);

  Future<void> rescheduleSession({
    required String oldSessionId,
    required DateTime newStartTime,
    required DateTime newEndTime,
    required DateTime newSessionDate,
    required String reason,
    required String adminUid,
  });

  /// O'quvchidan mashg'ulot uchun pul qabul qilinganini belgilaydi.
  /// Bu `financialApplied` (paket soatlari) dan MUSTAQIL maydon.
  Future<void> markPaymentCollected({
    required String sessionId,
    required int amount,
    required String adminUid,
  });
}
