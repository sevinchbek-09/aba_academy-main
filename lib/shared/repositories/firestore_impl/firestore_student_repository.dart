import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../core/utils/app_logger.dart';
import '../../models/student.dart';
import '../audit_log_repository.dart';
import '../student_repository.dart';

class FirestoreStudentRepository implements StudentRepository {
  final FirebaseFirestore _firestore;
  final AuditLogRepository _auditLogRepository;

  FirestoreStudentRepository(this._firestore, this._auditLogRepository);

  @override
  Stream<List<Student>> getStudentsStream() {
    AppLogger.logAction('FIRESTORE', 'Listening to students stream');
    return _firestore.collection('students').snapshots().map(
      (snap) {
        AppLogger.logAction('FIRESTORE',
            'Students stream updated with ${snap.docs.length} docs');
        return snap.docs
            .map((doc) => Student.fromFirestore(doc.data(), doc.id))
            .toList();
      },
    ).handleError((error, stackTrace) {
      AppLogger.logError(
          'FIRESTORE', 'Error in students stream', error, stackTrace);
    });
  }

  @override
  Future<List<Student>> getStudents() async {
    try {
      AppLogger.logAction('FIRESTORE', 'Fetching students');
      final snap = await _firestore.collection('students').get();
      AppLogger.logSuccess('FIRESTORE', 'Fetched ${snap.docs.length} students');
      return snap.docs
          .map((doc) => Student.fromFirestore(doc.data(), doc.id))
          .toList();
    } catch (e, stack) {
      AppLogger.logError('FIRESTORE', 'Failed to fetch students', e, stack);
      rethrow;
    }
  }

  @override
  Future<void> createStudent(Student student, String adminUid) async {
    AppLogger.logAction('FIRESTORE', 'Creating student: ${student.fullName}');
    if (student.fullName.trim().isEmpty) {
      final err = Exception('O‘quvchining ism-sharifi kiritilishi shart.');
      AppLogger.logError('FIRESTORE', 'Validation error creating student', err);
      throw err;
    }

    try {
      final docRef = _firestore.collection('students').doc();
      final data = {
        'id': docRef.id,
        'fullName': student.fullName.trim(),
        'birthDate': student.birthDate.trim(),
        'phone': student.phone.trim(),
        'parentName': student.parentName.trim(),
        'parentPhone': student.parentPhone.trim(),
        'address': student.address.trim(),
        'note': student.note.trim(),
        'isActive': true,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
        'createdBy': adminUid,
        'updatedBy': adminUid,
      };

      await docRef.set(data);
      AppLogger.logSuccess('FIRESTORE', 'Created student: ${docRef.id}');

      await _auditLogRepository.logAction(
        adminId: adminUid,
        adminName: adminUid,
        action: 'CREATE_STUDENT',
        collectionName: 'students',
        documentId: docRef.id,
        newData: data,
        reason: 'Yangi o‘quvchi yaratildi: ${student.fullName}',
      );
    } catch (e, stack) {
      AppLogger.logError('FIRESTORE',
          'Failed to create student ${student.fullName}', e, stack);
      rethrow;
    }
  }

  @override
  Future<void> updateStudent(Student student, String adminUid) async {
    AppLogger.logAction(
        'FIRESTORE', 'Updating student: ${student.id} (${student.fullName})');
    if (student.fullName.trim().isEmpty) {
      final err = Exception('Ism-sharif bo‘sh bo‘lishi mumkin emas.');
      AppLogger.logError('FIRESTORE', 'Validation error updating student', err);
      throw err;
    }

    try {
      final docRef = _firestore.collection('students').doc(student.id);
      final oldDoc = await docRef.get();

      final updateFields = {
        'fullName': student.fullName.trim(),
        'birthDate': student.birthDate.trim(),
        'phone': student.phone.trim(),
        'parentName': student.parentName.trim(),
        'parentPhone': student.parentPhone.trim(),
        'address': student.address.trim(),
        'note': student.note.trim(),
        'updatedAt': FieldValue.serverTimestamp(),
        'updatedBy': adminUid,
      };

      await docRef.update(updateFields);
      AppLogger.logSuccess('FIRESTORE', 'Updated student: ${student.id}');

      await _auditLogRepository.logAction(
        adminId: adminUid,
        adminName: adminUid,
        action: 'UPDATE_STUDENT',
        collectionName: 'students',
        documentId: student.id,
        oldData: oldDoc.data(),
        newData: updateFields,
        reason: 'O‘quvchi tahrirlandi: ${student.fullName}',
      );
    } catch (e, stack) {
      AppLogger.logError(
          'FIRESTORE', 'Failed to update student ${student.id}', e, stack);
      rethrow;
    }
  }

  @override
  Future<void> changeStudentStatus(
      String studentId, bool isActive, String adminUid) async {
    AppLogger.logAction(
        'FIRESTORE', 'Changing student status for $studentId to $isActive');
    try {
      final docRef = _firestore.collection('students').doc(studentId);
      await docRef.update({
        'isActive': isActive,
        'updatedAt': FieldValue.serverTimestamp(),
        'updatedBy': adminUid,
      });
      AppLogger.logSuccess(
          'FIRESTORE', 'Changed student status for $studentId to $isActive');

      await _auditLogRepository.logAction(
        adminId: adminUid,
        adminName: adminUid,
        action: 'CHANGE_STUDENT_STATUS',
        collectionName: 'students',
        documentId: studentId,
        newData: {'isActive': isActive},
        reason: 'O‘quvchi holati ${isActive ? "faol" : "faol emas"} qilindi',
      );
    } catch (e, stack) {
      AppLogger.logError('FIRESTORE',
          'Failed to change student status for $studentId', e, stack);
      rethrow;
    }
  }
}
