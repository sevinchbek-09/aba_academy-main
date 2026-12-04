import '../models/audit_log.dart';

abstract class AuditLogRepository {
  /// [adminName] berilmasa, `users/{adminId}` hujjatidan `fullName` o'qiladi
  /// (natija keshlanadi).
  Future<void> logAction({
    required String adminId,
    String? adminName,
    required String action,
    required String collectionName,
    required String documentId,
    Map<String, dynamic>? oldData,
    Map<String, dynamic>? newData,
    String reason = '',
  });

  Stream<List<AuditLog>> getAuditLogsStream();
}
