import '../../shared/models/session.dart';
import '../../shared/models/student.dart';
import '../../shared/models/student_payment.dart';

/// Bitta o'quvchining moliyaviy xulosasi (balanslar jadvali uchun).
class StudentBalanceSummary {
  final Student student;

  /// Jami qabul qilingan pul.
  final int totalPaid;

  /// O'tilgan (COMPLETED) darslar qiymati — o'quvchining o'z ulushi.
  final int completedCost;

  /// Yakunlangan darslar soni.
  final int completedSessions;

  const StudentBalanceSummary({
    required this.student,
    required this.totalPaid,
    required this.completedCost,
    required this.completedSessions,
  });

  /// Musbat — oldindan to'langan; manfiy — qarzdor.
  int get balance => totalPaid - completedCost;

  /// To'lanishi kerak bo'lgan qarz (manfiy balansning moduli).
  int get debt => balance < 0 ? -balance : 0;

  /// Ortiqcha to'langan (avans) summa.
  int get prepaid => balance > 0 ? balance : 0;

  bool get hasDebt => debt > 0;
}

/// O'quvchi balansi = qabul qilingan to'lovlar - o'tilgan darslar qiymati.
///
/// Guruhli mashg'ulotda har bir a'zoning o'z narxi hisobga olinadi
/// ([SessionModel.priceForStudent]), shuning uchun hisob-kitob har doim
/// aniq `studentId` bo'yicha bajariladi.
class StudentBalanceService {
  /// [sessions] ichidan [studentId] qatnashgan `COMPLETED` darslar qiymati.
  static int calculateCompletedSessionsCost({
    required String studentId,
    required List<SessionModel> sessions,
  }) {
    return sessions
        .where((s) => s.status == 'COMPLETED' && s.includesStudent(studentId))
        .fold<int>(0, (total, s) => total + s.priceForStudent(studentId));
  }

  static int calculateStudentBalance({
    required String studentId,
    required List<StudentPayment> payments,
    required List<SessionModel> sessions,
  }) {
    final totalPayments = payments
        .where((p) => p.studentId == studentId)
        .fold<int>(0, (total, p) => total + p.amount);

    return totalPayments -
        calculateCompletedSessionsCost(
            studentId: studentId, sessions: sessions);
  }

  /// Barcha o'quvchilar uchun balans jadvalini quradi.
  ///
  /// Ro'yxat avval qarzdorlar (eng katta qarz yuqorida), keyin qolganlar
  /// tartibida qaytariladi.
  static List<StudentBalanceSummary> buildSummaries({
    required List<Student> students,
    required List<StudentPayment> payments,
    required List<SessionModel> completedSessions,
  }) {
    // Bir marta guruhlash — har bir o'quvchi uchun ro'yxatni qayta
    // aylanib chiqmaslik uchun (O(n) o'rniga O(n*m) bo'lmasin).
    final paidByStudent = <String, int>{};
    for (final p in payments) {
      paidByStudent[p.studentId] = (paidByStudent[p.studentId] ?? 0) + p.amount;
    }

    final costByStudent = <String, int>{};
    final countByStudent = <String, int>{};
    for (final s in completedSessions) {
      if (s.status != 'COMPLETED') continue;
      for (final studentId in s.studentIds) {
        costByStudent[studentId] =
            (costByStudent[studentId] ?? 0) + s.priceForStudent(studentId);
        countByStudent[studentId] = (countByStudent[studentId] ?? 0) + 1;
      }
    }

    final summaries = students
        .map((student) => StudentBalanceSummary(
              student: student,
              totalPaid: paidByStudent[student.id] ?? 0,
              completedCost: costByStudent[student.id] ?? 0,
              completedSessions: countByStudent[student.id] ?? 0,
            ))
        .toList();

    summaries.sort((a, b) {
      if (a.hasDebt != b.hasDebt) return a.hasDebt ? -1 : 1;
      if (a.hasDebt) return b.debt.compareTo(a.debt);
      return a.student.fullName
          .toLowerCase()
          .compareTo(b.student.fullName.toLowerCase());
    });

    return summaries;
  }
}
