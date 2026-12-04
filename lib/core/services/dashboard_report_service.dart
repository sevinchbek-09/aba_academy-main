import '../../shared/models/session.dart';
import '../../shared/models/student_payment.dart';

class DashboardReportService {
  static int calculateTotalIncome(List<StudentPayment> payments) {
    return payments.fold<int>(0, (sum, p) => sum + p.amount);
  }

  static int calculateTodayIncome(List<StudentPayment> payments) {
    // Asia/Tashkent time zone offset is UTC +05:00
    final nowTashkent = DateTime.now().toUtc().add(const Duration(hours: 5));

    return payments.where((p) {
      final pTashkent = p.paymentDate.toUtc().add(const Duration(hours: 5));
      return pTashkent.year == nowTashkent.year &&
          pTashkent.month == nowTashkent.month &&
          pTashkent.day == nowTashkent.day;
    }).fold<int>(0, (sum, p) => sum + p.amount);
  }

  static int calculateTodayExpectedIncome(List<SessionModel> sessions) {
    // Asia/Tashkent time zone offset is UTC +05:00
    final nowTashkent = DateTime.now().toUtc().add(const Duration(hours: 5));

    return sessions.where((s) {
      final sTashkent = s.sessionDate.toUtc().add(const Duration(hours: 5));
      final isToday = sTashkent.year == nowTashkent.year &&
          sTashkent.month == nowTashkent.month &&
          sTashkent.day == nowTashkent.day;

      if (!isToday) return false;

      // Only count status: PLANNED, IN_PROGRESS, COMPLETED
      return s.status == 'PLANNED' ||
          s.status == 'IN_PROGRESS' ||
          s.status == 'COMPLETED';
      // Guruhli darsda barcha a'zolar summasi hisobga olinadi.
    }).fold<int>(0, (total, s) => total + s.totalSessionPrice);
  }
}
