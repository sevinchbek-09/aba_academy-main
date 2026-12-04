import 'package:cloud_firestore/cloud_firestore.dart';

class TeacherPayment {
  final String id;
  final String teacherId;
  final String teacherName;
  final int amount;
  final String paymentMethod;
  final DateTime paymentDate;
  final String note;
  final DateTime? createdAt;

  TeacherPayment({
    required this.id,
    required this.teacherId,
    required this.teacherName,
    required this.amount,
    required this.paymentMethod,
    required this.paymentDate,
    required this.note,
    this.createdAt,
  });

  factory TeacherPayment.fromFirestore(Map<String, dynamic> map, String id) {
    return TeacherPayment(
      id: id,
      teacherId: map['teacherId'] ?? '',
      teacherName: map['teacherName'] ?? '',
      amount: map['amount'] ?? 0,
      paymentMethod: map['paymentMethod'] ?? 'CASH',
      paymentDate: map['paymentDate'] is Timestamp
          ? (map['paymentDate'] as Timestamp).toDate()
          : DateTime.now(),
      note: map['note'] ?? '',
      createdAt: map['createdAt'] is Timestamp
          ? (map['createdAt'] as Timestamp).toDate()
          : null,
    );
  }
}
