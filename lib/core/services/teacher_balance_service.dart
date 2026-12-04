import '../../shared/models/session.dart';
import '../../shared/models/teacher_payment.dart';

/// O'qituvchi qoldig'i = yakunlangan darslardan ishlagani - berilgan pul.
///
/// `teacherAmount` hujjat darajasida guruhning BARCHA a'zolari bo'yicha
/// yig'ilgan bo'ladi, shuning uchun uni bo'lish shart emas.
class TeacherBalanceService {
  static int calculateTeacherBalance({
    required List<SessionModel> completedSessions,
    required List<TeacherPayment> payments,
  }) {
    final totalEarned = completedSessions
        .where((s) => s.status == 'COMPLETED')
        .fold<int>(0, (sum, s) => sum + s.teacherAmount);

    final totalPaidOut = payments.fold<int>(0, (sum, p) => sum + p.amount);

    return totalEarned - totalPaidOut;
  }
}
