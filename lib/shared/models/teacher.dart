import 'package:cloud_firestore/cloud_firestore.dart';

class Teacher {
  final String id;
  final String fullName;
  final String phone;
  final String specialization;
  final String note;
  final bool isActive;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  Teacher({
    required this.id,
    required this.fullName,
    required this.phone,
    required this.specialization,
    required this.note,
    required this.isActive,
    this.createdAt,
    this.updatedAt,
  });

  factory Teacher.fromFirestore(Map<String, dynamic> map, String id) {
    return Teacher(
      id: id,
      fullName: map['fullName'] ?? '',
      phone: map['phone'] ?? '',
      specialization: map['specialization'] ?? '',
      note: map['note'] ?? '',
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
