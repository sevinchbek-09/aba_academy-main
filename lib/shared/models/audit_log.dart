import 'package:cloud_firestore/cloud_firestore.dart';

class AuditLog {
  final String id;
  final String adminId;
  final String adminName;
  final String action;
  final String collectionName;
  final String documentId;
  final Map<String, dynamic>? oldData;
  final Map<String, dynamic>? newData;
  final String reason;
  final DateTime? createdAt;

  AuditLog({
    required this.id,
    required this.adminId,
    required this.adminName,
    required this.action,
    required this.collectionName,
    required this.documentId,
    this.oldData,
    this.newData,
    required this.reason,
    this.createdAt,
  });

  factory AuditLog.fromFirestore(Map<String, dynamic> map, String id) {
    return AuditLog(
      id: id,
      adminId: map['adminId'] ?? '',
      adminName: map['adminName'] ?? '',
      action: map['action'] ?? '',
      collectionName: map['collectionName'] ?? '',
      documentId: map['documentId'] ?? '',
      oldData: map['oldData'] is Map
          ? Map<String, dynamic>.from(map['oldData'])
          : null,
      newData: map['newData'] is Map
          ? Map<String, dynamic>.from(map['newData'])
          : null,
      reason: map['reason'] ?? '',
      createdAt: map['createdAt'] is Timestamp
          ? (map['createdAt'] as Timestamp).toDate()
          : null,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'adminId': adminId,
      'adminName': adminName,
      'action': action,
      'collectionName': collectionName,
      'documentId': documentId,
      'oldData': oldData,
      'newData': newData,
      'reason': reason,
      'createdAt': FieldValue.serverTimestamp(),
    };
  }
}
