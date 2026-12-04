import 'package:cloud_firestore/cloud_firestore.dart';
import '../../models/student_payment.dart';
import '../../models/teacher_payment.dart';
import '../audit_log_repository.dart';
import '../payment_repository.dart';

class FirestorePaymentRepository implements PaymentRepository {
  final FirebaseFirestore _firestore;
  final AuditLogRepository _auditLogRepository;

  FirestorePaymentRepository(this._firestore, this._auditLogRepository);

  @override
  Stream<List<StudentPayment>> getStudentPaymentsStream() {
    return _firestore.collection('studentPayments').snapshots().map(
          (snap) => snap.docs
              .map((doc) => StudentPayment.fromFirestore(doc.data(), doc.id))
              .toList(),
        );
  }

  @override
  Stream<List<TeacherPayment>> getTeacherPaymentsStream() {
    return _firestore.collection('teacherPayments').snapshots().map(
          (snap) => snap.docs
              .map((doc) => TeacherPayment.fromFirestore(doc.data(), doc.id))
              .toList(),
        );
  }

  @override
  Stream<List<StudentPayment>> getStudentPaymentsInRangeStream(
      DateTime from, DateTime to) {
    return _firestore
        .collection('studentPayments')
        .where('paymentDate', isGreaterThanOrEqualTo: Timestamp.fromDate(from))
        .where('paymentDate', isLessThan: Timestamp.fromDate(to))
        .snapshots()
        .map((snap) => snap.docs
            .map((doc) => StudentPayment.fromFirestore(doc.data(), doc.id))
            .toList());
  }

  @override
  Stream<List<TeacherPayment>> getTeacherPaymentsInRangeStream(
      DateTime from, DateTime to) {
    return _firestore
        .collection('teacherPayments')
        .where('paymentDate', isGreaterThanOrEqualTo: Timestamp.fromDate(from))
        .where('paymentDate', isLessThan: Timestamp.fromDate(to))
        .snapshots()
        .map((snap) => snap.docs
            .map((doc) => TeacherPayment.fromFirestore(doc.data(), doc.id))
            .toList());
  }

  @override
  Future<List<StudentPayment>> getStudentPayments() async {
    final snap = await _firestore.collection('studentPayments').get();
    return snap.docs
        .map((doc) => StudentPayment.fromFirestore(doc.data(), doc.id))
        .toList();
  }

  @override
  Stream<List<StudentPayment>> getPaymentsForStudentStream(String studentId) {
    return _firestore
        .collection('studentPayments')
        .where('studentId', isEqualTo: studentId)
        .orderBy('paymentDate', descending: true)
        .snapshots()
        .map((snap) => snap.docs
            .map((doc) => StudentPayment.fromFirestore(doc.data(), doc.id))
            .toList());
  }

  @override
  Future<int> getStudentPaymentsTotal() async {
    final snap = await _firestore
        .collection('studentPayments')
        .aggregate(sum('amount'))
        .get();
    return (snap.getSum('amount') ?? 0).toInt();
  }

  @override
  Future<int> getTeacherPaymentsTotal() async {
    final snap = await _firestore
        .collection('teacherPayments')
        .aggregate(sum('amount'))
        .get();
    return (snap.getSum('amount') ?? 0).toInt();
  }

  @override
  Future<void> addStudentPayment(
      StudentPayment payment, String adminUid) async {
    if (payment.amount <= 0) {
      throw Exception('To‘lov summasi musbat integer bo‘lishi kerak.');
    }

    final docRef = _firestore.collection('studentPayments').doc();
    final data = {
      'id': docRef.id,
      'studentId': payment.studentId,
      'studentName': payment.studentName,
      'amount': payment.amount,
      'paymentMethod': payment.paymentMethod,
      'paymentDate': Timestamp.fromDate(payment.paymentDate),
      'note': payment.note.trim(),
      'createdAt': FieldValue.serverTimestamp(),
      'createdBy': adminUid,
    };

    await docRef.set(data);

    await _auditLogRepository.logAction(
      adminId: adminUid,
      adminName: adminUid,
      action: 'ADD_STUDENT_PAYMENT',
      collectionName: 'studentPayments',
      documentId: docRef.id,
      newData: data,
      reason:
          'O‘quvchidan (${payment.studentName}) ${payment.amount} so‘m to‘lov qabul qilindi',
    );
  }

  @override
  Future<void> addTeacherPayment(
      TeacherPayment payment, String adminUid) async {
    if (payment.amount <= 0) {
      throw Exception('To‘lov summasi musbat integer bo‘lishi kerak.');
    }

    final docRef = _firestore.collection('teacherPayments').doc();
    final data = {
      'id': docRef.id,
      'teacherId': payment.teacherId,
      'teacherName': payment.teacherName,
      'amount': payment.amount,
      'paymentMethod': payment.paymentMethod,
      'paymentDate': Timestamp.fromDate(payment.paymentDate),
      'note': payment.note.trim(),
      'createdAt': FieldValue.serverTimestamp(),
      'createdBy': adminUid,
    };

    await docRef.set(data);

    await _auditLogRepository.logAction(
      adminId: adminUid,
      adminName: adminUid,
      action: 'ADD_TEACHER_PAYMENT',
      collectionName: 'teacherPayments',
      documentId: docRef.id,
      newData: data,
      reason:
          'O‘qituvchiga (${payment.teacherName}) ${payment.amount} so‘m to‘lov berildi',
    );
  }
}
