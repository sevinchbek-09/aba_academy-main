import 'package:cloud_firestore/cloud_firestore.dart';

class Lesson {
  final String id;
  final String name;
  final String description;
  final int unitDurationMinutes;
  final int totalUnits;
  final int pricePerUnit;
  final int totalDurationMinutes;
  final int totalPrice;
  final int defaultTeacherPercentage;
  final bool isActive;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  Lesson({
    required this.id,
    required this.name,
    required this.description,
    required this.unitDurationMinutes,
    required this.totalUnits,
    required this.pricePerUnit,
    required this.totalDurationMinutes,
    required this.totalPrice,
    required this.defaultTeacherPercentage,
    required this.isActive,
    this.createdAt,
    this.updatedAt,
  });

  factory Lesson.fromFirestore(Map<String, dynamic> map, String id) {
    return Lesson(
      id: id,
      name: map['name'] ?? '',
      description: map['description'] ?? '',
      unitDurationMinutes: map['unitDurationMinutes'] ?? 50,
      totalUnits: map['totalUnits'] ?? 0,
      pricePerUnit: map['pricePerUnit'] ?? 0,
      totalDurationMinutes: map['totalDurationMinutes'] ?? 0,
      totalPrice: map['totalPrice'] ?? 0,
      defaultTeacherPercentage: map['defaultTeacherPercentage'] ?? 50,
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
