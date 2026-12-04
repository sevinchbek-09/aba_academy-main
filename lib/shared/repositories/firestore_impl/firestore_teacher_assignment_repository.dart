import 'package:cloud_firestore/cloud_firestore.dart';
import '../../models/teacher_assignment.dart';
import '../audit_log_repository.dart';
import '../teacher_assignment_repository.dart';

class FirestoreTeacherAssignmentRepository
    implements TeacherAssignmentRepository {
  final FirebaseFirestore _firestore;
  final AuditLogRepository _auditLogRepository;

  FirestoreTeacherAssignmentRepository(
      this._firestore, this._auditLogRepository);

  @override
  Stream<List<TeacherAssignment>> getAssignmentsStream() {
    return _firestore.collection('teacherLessonAssignments').snapshots().map(
          (snap) => snap.docs
              .map((doc) => TeacherAssignment.fromFirestore(doc.data(), doc.id))
              .toList(),
        );
  }

  @override
  Future<List<TeacherAssignment>> getAssignments() async {
    final snap = await _firestore.collection('teacherLessonAssignments').get();
    return snap.docs
        .map((doc) => TeacherAssignment.fromFirestore(doc.data(), doc.id))
        .toList();
  }

  @override
  Future<void> assignTeacher(
      TeacherAssignment assignment, String adminUid) async {
    final dupSnap = await _firestore
        .collection('teacherLessonAssignments')
        .where('lessonId', isEqualTo: assignment.lessonId)
        .where('teacherId', isEqualTo: assignment.teacherId)
        .where('isActive', isEqualTo: true)
        .limit(1)
        .get();

    if (dupSnap.docs.isNotEmpty) {
      throw Exception('O‘qituvchi allaqachon ushbu darsga biriktirilgan.');
    }

    final docRef = _firestore.collection('teacherLessonAssignments').doc();
    final data = {
      'id': docRef.id,
      'lessonId': assignment.lessonId,
      'lessonName': assignment.lessonName,
      'teacherId': assignment.teacherId,
      'teacherName': assignment.teacherName,
      'teacherPercentage': assignment.teacherPercentage,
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
      action: 'ASSIGN_TEACHER_TO_LESSON',
      collectionName: 'teacherLessonAssignments',
      documentId: docRef.id,
      newData: data,
      reason:
          'O‘qituvchi (${assignment.teacherName}) darsga (${assignment.lessonName}) biriktirildi. Foiz: ${assignment.teacherPercentage}%',
    );
  }

  @override
  Future<void> updateAssignment(
      String id, int teacherPercentage, String adminUid) async {
    if (teacherPercentage < 0 || teacherPercentage > 100) {
      throw Exception('O‘qituvchi foizi 0 va 100 orasida bo‘lishi kerak.');
    }

    final docRef = _firestore.collection('teacherLessonAssignments').doc(id);
    final oldDoc = await docRef.get();

    final updateFields = {
      'teacherPercentage': teacherPercentage,
      'updatedAt': FieldValue.serverTimestamp(),
      'updatedBy': adminUid,
    };

    await docRef.update(updateFields);

    await _auditLogRepository.logAction(
      adminId: adminUid,
      adminName: adminUid,
      action: 'UPDATE_TEACHER_LESSON_ASSIGNMENT',
      collectionName: 'teacherLessonAssignments',
      documentId: id,
      oldData: oldDoc.data(),
      newData: updateFields,
      reason: 'O‘qituvchi ulush foizi o‘zgartirildi: $teacherPercentage%',
    );
  }

  @override
  Future<void> deactivateAssignment(String id, String adminUid) async {
    final docRef = _firestore.collection('teacherLessonAssignments').doc(id);
    await docRef.update({
      'isActive': false,
      'updatedAt': FieldValue.serverTimestamp(),
      'updatedBy': adminUid,
    });

    await _auditLogRepository.logAction(
      adminId: adminUid,
      adminName: adminUid,
      action: 'DEACTIVATE_TEACHER_LESSON_ASSIGNMENT',
      collectionName: 'teacherLessonAssignments',
      documentId: id,
      newData: {'isActive': false},
      reason: 'O‘qituvchining darsga biriktiruvi o‘chirildi',
    );
  }
}
