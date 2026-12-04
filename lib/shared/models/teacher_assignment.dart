import 'package:cloud_firestore/cloud_firestore.dart';

class TeacherAssignment {
  final String id;
  final String lessonId;
  final String lessonName;
  final String teacherId;
  final String teacherName;
  final int teacherPercentage;
  final bool isActive;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  TeacherAssignment({
    required this.id,
    required this.lessonId,
    required this.lessonName,
    required this.teacherId,
    required this.teacherName,
    required this.teacherPercentage,
    required this.isActive,
    this.createdAt,
    this.updatedAt,
  });

  factory TeacherAssignment.fromFirestore(Map<String, dynamic> map, String id) {
    return TeacherAssignment(
      id: id,
      lessonId: map['lessonId'] ?? '',
      lessonName: map['lessonName'] ?? '',
      teacherId: map['teacherId'] ?? '',
      teacherName: map['teacherName'] ?? '',
      teacherPercentage: map['teacherPercentage'] ?? 50,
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
