import 'package:cloud_firestore/cloud_firestore.dart';
import '../../models/student_package.dart';
import '../audit_log_repository.dart';
import '../student_package_repository.dart';

class FirestoreStudentPackageRepository implements StudentPackageRepository {
  final FirebaseFirestore _firestore;
  final AuditLogRepository _auditLogRepository;

  FirestoreStudentPackageRepository(this._firestore, this._auditLogRepository);

  @override
  Stream<List<StudentPackage>> getPackagesStream() {
    return _firestore.collection('studentLessonPackages').snapshots().map(
          (snap) => snap.docs
              .map((doc) => StudentPackage.fromFirestore(doc.data(), doc.id))
              .toList(),
        );
  }

  @override
  Future<List<StudentPackage>> getPackages() async {
    final snap = await _firestore.collection('studentLessonPackages').get();
    return snap.docs
        .map((doc) => StudentPackage.fromFirestore(doc.data(), doc.id))
        .toList();
  }

  @override
  Future<void> createPackage(StudentPackage package, String adminUid) async {
    final docRef = _firestore.collection('studentLessonPackages').doc();
    final data = {
      'id': docRef.id,
      'studentId': package.studentId,
      'studentName': package.studentName,
      'lessonId': package.lessonId,
      'lessonNameSnapshot': package.lessonNameSnapshot,
      'unitDurationMinutesSnapshot': package.unitDurationMinutesSnapshot,
      'totalUnitsSnapshot': package.totalUnitsSnapshot,
      'pricePerUnitSnapshot': package.pricePerUnitSnapshot,
      'totalDurationMinutesSnapshot': package.totalDurationMinutesSnapshot,
      'totalPriceSnapshot': package.totalPriceSnapshot,
      'usedUnits': 0,
      'remainingUnits': package.totalUnitsSnapshot,
      'status': 'ACTIVE',
      'isActive': true,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
      'createdBy': adminUid,
      'updatedBy': adminUid,
    };

    await docRef.set(data);

    await _auditLogRepository.logAction(
      adminId: adminUid,
      adminName: adminUid,
      action: 'ASSIGN_LESSON_PACKAGE_TO_STUDENT',
      collectionName: 'studentLessonPackages',
      documentId: docRef.id,
      newData: data,
      reason:
          'O‘quvchiga (${package.studentName}) dars paketi (${package.lessonNameSnapshot}) biriktirildi',
    );
  }

  @override
  Future<void> cancelPackage(
      String packageId, String reason, String adminUid) async {
    final docRef =
        _firestore.collection('studentLessonPackages').doc(packageId);
    final oldDoc = await docRef.get();

    final updateFields = {
      'status': 'CANCELLED',
      'isActive': false,
      'updatedAt': FieldValue.serverTimestamp(),
      'updatedBy': adminUid,
    };

    await docRef.update(updateFields);

    await _auditLogRepository.logAction(
      adminId: adminUid,
      adminName: adminUid,
      action: 'CANCEL_STUDENT_LESSON_PACKAGE',
      collectionName: 'studentLessonPackages',
      documentId: packageId,
      oldData: oldDoc.data(),
      newData: updateFields,
      reason: reason.trim().isEmpty ? 'Paket bekor qilindi' : reason.trim(),
    );
  }
}
