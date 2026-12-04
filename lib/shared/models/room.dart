import 'package:cloud_firestore/cloud_firestore.dart';

class Room {
  final String id;
  final String name;
  final int capacity;
  final String description;
  final bool isActive;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  Room({
    required this.id,
    required this.name,
    required this.capacity,
    required this.description,
    required this.isActive,
    this.createdAt,
    this.updatedAt,
  });

  factory Room.fromFirestore(Map<String, dynamic> map, String id) {
    return Room(
      id: id,
      name: map['name'] ?? '',
      capacity: map['capacity'] ?? 1,
      description: map['description'] ?? '',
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
