import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../core/utils/app_logger.dart';
import '../../models/audit_log.dart';
import '../audit_log_repository.dart';

class FirestoreAuditLogRepository implements AuditLogRepository {
  final FirebaseFirestore _firestore;

  /// `uid -> fullName` keshi: har bir audit yozuvida `users` hujjatini
  /// qayta o'qimaslik uchun.
  final Map<String, String> _adminNameCache = {};

  FirestoreAuditLogRepository(this._firestore);

  Future<String> _resolveAdminName(String adminId) async {
    if (adminId.isEmpty) return 'Noma’lum';

    final cached = _adminNameCache[adminId];
    if (cached != null) return cached;

    try {
      final doc = await _firestore.collection('users').doc(adminId).get();
      final name = (doc.data()?['fullName'] as String?)?.trim();
      final resolved = (name == null || name.isEmpty) ? adminId : name;
      _adminNameCache[adminId] = resolved;
      return resolved;
    } catch (e, stack) {
      AppLogger.logWarning(
          'AUDIT', 'Admin ismini aniqlab bo‘lmadi: $adminId', e, stack);
      return adminId;
    }
  }

  @override
  Future<void> logAction({
    required String adminId,
    String? adminName,
    required String action,
    required String collectionName,
    required String documentId,
    Map<String, dynamic>? oldData,
    Map<String, dynamic>? newData,
    String reason = '',
  }) async {
    try {
      final resolvedName = (adminName != null && adminName.trim().isNotEmpty)
          ? adminName.trim()
          : await _resolveAdminName(adminId);

      final docRef = _firestore.collection('auditLogs').doc();
      final log = AuditLog(
        id: docRef.id,
        adminId: adminId,
        adminName: resolvedName,
        action: action,
        collectionName: collectionName,
        documentId: documentId,
        oldData: _sanitize(oldData),
        newData: _sanitize(newData),
        reason: reason,
      );
      await docRef.set(log.toMap());
    } catch (e, stack) {
      // Audit yozuvi asosiy amalni bekor qilmasligi kerak.
      AppLogger.logError(
          'AUDIT', 'Audit log yozishda xatolik ($action)', e, stack);
    }
  }

  /// `FieldValue.serverTimestamp()` kabi sentinel qiymatlar `oldData`/`newData`
  /// ichida saqlanishi mumkin emas — ularni matnga aylantiramiz.
  Map<String, dynamic>? _sanitize(Map<String, dynamic>? data) {
    if (data == null) return null;
    return data.map((key, value) {
      if (value is FieldValue) return MapEntry(key, '<server-timestamp>');
      if (value is Timestamp) return MapEntry(key, value.toDate().toIso8601String());
      if (value is DateTime) return MapEntry(key, value.toIso8601String());
      return MapEntry(key, value);
    });
  }

  @override
  Stream<List<AuditLog>> getAuditLogsStream() {
    return _firestore
        .collection('auditLogs')
        .orderBy('createdAt', descending: true)
        .limit(200)
        .snapshots()
        .map(
          (snap) => snap.docs
              .map((doc) => AuditLog.fromFirestore(doc.data(), doc.id))
              .toList(),
        );
  }
}
