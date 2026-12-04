import 'package:cloud_firestore/cloud_firestore.dart';

/// Guruhli (yoki yakka) mashg'ulotdagi bitta o'quvchi yozuvi.
///
/// `sessions/{sessionId}/sessionStudents/{id}` sub-kolleksiyasida saqlanadi.
/// Har bir a'zoning o'z paketi, o'z narxi va o'z to'lov holati bo'ladi.
class SessionStudent {
  final String id;
  final String sessionId;
  final String studentId;
  final String studentNameSnapshot;
  final String studentLessonPackageId;
  final int unitsCount;
  final int pricePerUnitSnapshot;
  final int sessionPrice;

  /// Paketdan dars soatlari yechib olinganini bildiradi (pul emas!).
  final bool financialApplied;

  /// Dars boshlangan — shu o'quvchidan pul olinishi kerak.
  final bool paymentDue;
  final DateTime? paymentDueAt;

  /// Pul qabul qilingani va summasi.
  final bool paymentCollected;
  final int collectedAmount;
  final DateTime? paymentCollectedAt;

  /// Yaratilgan `studentPayments` hujjati id'si (bog'lanish uchun).
  final String? studentPaymentId;

  // Mashg'ulot haqidagi nusxa maydonlar — to'lov ro'yxatini ko'rsatishda
  // har bir yozuv uchun alohida `sessions` hujjatini o'qimaslik uchun.
  final String lessonNameSnapshot;
  final String teacherNameSnapshot;
  final DateTime? sessionStartTime;

  final DateTime? createdAt;

  SessionStudent({
    required this.id,
    required this.sessionId,
    required this.studentId,
    required this.studentNameSnapshot,
    required this.studentLessonPackageId,
    required this.unitsCount,
    required this.pricePerUnitSnapshot,
    required this.sessionPrice,
    required this.financialApplied,
    this.paymentDue = false,
    this.paymentDueAt,
    this.paymentCollected = false,
    this.collectedAmount = 0,
    this.paymentCollectedAt,
    this.studentPaymentId,
    this.lessonNameSnapshot = '',
    this.teacherNameSnapshot = '',
    this.sessionStartTime,
    this.createdAt,
  });

  /// Hali to'lanmagan qoldiq.
  int get outstandingAmount {
    final left = sessionPrice - collectedAmount;
    return left > 0 ? left : 0;
  }

  static DateTime? _date(dynamic value) =>
      value is Timestamp ? value.toDate() : null;

  factory SessionStudent.fromFirestore(Map<String, dynamic> map, String id) {
    return SessionStudent(
      id: id,
      sessionId: map['sessionId'] ?? '',
      studentId: map['studentId'] ?? '',
      studentNameSnapshot: map['studentNameSnapshot'] ?? '',
      studentLessonPackageId: map['studentLessonPackageId'] ?? '',
      unitsCount: map['unitsCount'] ?? 1,
      pricePerUnitSnapshot: map['pricePerUnitSnapshot'] ?? 0,
      sessionPrice: map['sessionPrice'] ?? 0,
      financialApplied: map['financialApplied'] ?? false,
      paymentDue: map['paymentDue'] ?? false,
      paymentDueAt: _date(map['paymentDueAt']),
      paymentCollected: map['paymentCollected'] ?? false,
      collectedAmount: map['collectedAmount'] ?? 0,
      paymentCollectedAt: _date(map['paymentCollectedAt']),
      studentPaymentId: map['studentPaymentId'],
      lessonNameSnapshot: map['lessonNameSnapshot'] ?? '',
      teacherNameSnapshot: map['teacherNameSnapshot'] ?? '',
      sessionStartTime: _date(map['sessionStartTime']),
      createdAt: _date(map['createdAt']),
    );
  }
}
