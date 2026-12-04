import 'package:cloud_firestore/cloud_firestore.dart';

class StudentPackage {
  final String id;
  final String studentId;
  final String studentName;
  final String lessonId;
  final String lessonNameSnapshot;
  final int unitDurationMinutesSnapshot;
  final int totalUnitsSnapshot;
  final int pricePerUnitSnapshot;
  final int totalDurationMinutesSnapshot;
  final int totalPriceSnapshot;
  final int usedUnits;
  final int remainingUnits;
  final String status;
  final bool isActive;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  StudentPackage({
    required this.id,
    required this.studentId,
    required this.studentName,
    required this.lessonId,
    required this.lessonNameSnapshot,
    required this.unitDurationMinutesSnapshot,
    required this.totalUnitsSnapshot,
    required this.pricePerUnitSnapshot,
    required this.totalDurationMinutesSnapshot,
    required this.totalPriceSnapshot,
    required this.usedUnits,
    required this.remainingUnits,
    required this.status,
    required this.isActive,
    this.createdAt,
    this.updatedAt,
  });

  factory StudentPackage.fromFirestore(Map<String, dynamic> map, String id) {
    return StudentPackage(
      id: id,
      studentId: map['studentId'] ?? '',
      studentName: map['studentName'] ?? '',
      lessonId: map['lessonId'] ?? '',
      lessonNameSnapshot: map['lessonNameSnapshot'] ?? '',
      unitDurationMinutesSnapshot: map['unitDurationMinutesSnapshot'] ?? 50,
      totalUnitsSnapshot: map['totalUnitsSnapshot'] ?? 0,
      pricePerUnitSnapshot: map['pricePerUnitSnapshot'] ?? 0,
      totalDurationMinutesSnapshot: map['totalDurationMinutesSnapshot'] ?? 0,
      totalPriceSnapshot: map['totalPriceSnapshot'] ?? 0,
      usedUnits: map['usedUnits'] ?? 0,
      remainingUnits: map['remainingUnits'] ?? 0,
      status: map['status'] ?? 'ACTIVE',
      isActive: map['isActive'] ?? true,
      createdAt: map['createdAt'] is Timestamp
          ? (map['createdAt'] as Timestamp).toDate()
          : null,
      updatedAt: map['updatedAt'] is Timestamp
          ? (map['updatedAt'] as Timestamp).toDate()
          : null,
    );
  }
}
