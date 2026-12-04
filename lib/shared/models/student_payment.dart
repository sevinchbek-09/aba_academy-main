import 'package:cloud_firestore/cloud_firestore.dart';

class StudentPayment {
  final String id;
  final String studentId;
  final String studentName;
  final int amount;
  final String paymentMethod;
  final DateTime paymentDate;
  final String note;
  final DateTime? createdAt;

  StudentPayment({
    required this.id,
    required this.studentId,
    required this.studentName,
    required this.amount,
    required this.paymentMethod,
    required this.paymentDate,
    required this.note,
    this.createdAt,
  });

  factory StudentPayment.fromFirestore(Map<String, dynamic> map, String id) {
    return StudentPayment(
      id: id,
      studentId: map['studentId'] ?? '',
      studentName: map['studentName'] ?? '',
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
