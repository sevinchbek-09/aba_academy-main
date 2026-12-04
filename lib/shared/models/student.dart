import 'package:cloud_firestore/cloud_firestore.dart';

class Student {
  final String id;
  final String fullName;
  final String birthDate;
  final String phone;
  final String parentName;
  final String parentPhone;
  final String address;
  final String note;
  final bool isActive;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  Student({
    required this.id,
    required this.fullName,
    required this.birthDate,
    required this.phone,
    required this.parentName,
    required this.parentPhone,
    required this.address,
    required this.note,
    required this.isActive,
    this.createdAt,
    this.updatedAt,
  });

  factory Student.fromFirestore(Map<String, dynamic> map, String id) {
    return Student(
      id: id,
      fullName: map['fullName'] ?? '',
      birthDate: map['birthDate'] ?? '',
      phone: map['phone'] ?? '',
      parentName: map['parentName'] ?? '',
      parentPhone: map['parentPhone'] ?? '',
      address: map['address'] ?? '',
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
