import '../models/student_payment.dart';
import '../models/teacher_payment.dart';

abstract class PaymentRepository {
  /// DIQQAT: butun kolleksiyani o'qiydi - faqat to'lovlar ro'yxati
  /// sahifalarida ishlatiladi. Hisobotlarda oraliqli oqimni tanlang.
  Stream<List<StudentPayment>> getStudentPaymentsStream();
  Stream<List<TeacherPayment>> getTeacherPaymentsStream();

  /// [from] (kiritilgan) va [to] (kiritilmagan) oralig'idagi to'lovlar.
  Stream<List<StudentPayment>> getStudentPaymentsInRangeStream(
      DateTime from, DateTime to);
  Stream<List<TeacherPayment>> getTeacherPaymentsInRangeStream(
      DateTime from, DateTime to);

  /// Barcha to'lovlar yig'indisi (aggregate query - hujjatlar o'qilmaydi).
  Future<int> getStudentPaymentsTotal();
  Future<int> getTeacherPaymentsTotal();

  /// Barcha o'quvchi to'lovlari (bir martalik o'qish — balans jadvali uchun).
  Future<List<StudentPayment>> getStudentPayments();

  /// Bitta o'quvchining to'lovlari tarixi (eng yangisi birinchi).
  Stream<List<StudentPayment>> getPaymentsForStudentStream(String studentId);
  Future<void> addStudentPayment(StudentPayment payment, String adminUid);
  Future<void> addTeacherPayment(TeacherPayment payment, String adminUid);
}
