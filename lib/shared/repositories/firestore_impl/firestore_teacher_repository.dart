import 'package:cloud_firestore/cloud_firestore.dart';
import '../../models/teacher.dart';
import '../audit_log_repository.dart';
import '../teacher_repository.dart';

class FirestoreTeacherRepository implements TeacherRepository {
  final FirebaseFirestore _firestore;
  final AuditLogRepository _auditLogRepository;

  FirestoreTeacherRepository(this._firestore, this._auditLogRepository);

  @override
  Stream<List<Teacher>> getTeachersStream() {
    return _firestore.collection('teachers').snapshots().map(
          (snap) => snap.docs
              .map((doc) => Teacher.fromFirestore(doc.data(), doc.id))
              .toList(),
        );
  }

  @override
  Future<List<Teacher>> getTeachers() async {
    final snap = await _firestore.collection('teachers').get();
    return snap.docs
        .map((doc) => Teacher.fromFirestore(doc.data(), doc.id))
        .toList();
  }

  @override
  Future<void> createTeacher(Teacher teacher, String adminUid) async {
    if (teacher.fullName.trim().isEmpty) {
      throw Exception('O‘qituvchining ism-sharifi kiritilishi shart.');
    }

    final docRef = _firestore.collection('teachers').doc();
    final data = {
      'id': docRef.id,
      'fullName': teacher.fullName.trim(),
      'phone': teacher.phone.trim(),
      'specialization': teacher.specialization.trim(),
      'note': teacher.note.trim(),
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
      action: 'CREATE_TEACHER',
      collectionName: 'teachers',
      documentId: docRef.id,
      newData: data,
      reason: 'Yangi o‘qituvchi yaratildi: ${teacher.fullName}',
    );
  }

  @override
  Future<void> updateTeacher(Teacher teacher, String adminUid) async {
    if (teacher.fullName.trim().isEmpty) {
      throw Exception('Ism-sharif bo‘sh bo‘lishi mumkin emas.');
    }

    final docRef = _firestore.collection('teachers').doc(teacher.id);
    final oldDoc = await docRef.get();

    final updateFields = {
      'fullName': teacher.fullName.trim(),
      'phone': teacher.phone.trim(),
      'specialization': teacher.specialization.trim(),
      'note': teacher.note.trim(),
      'updatedAt': FieldValue.serverTimestamp(),
      'updatedBy': adminUid,
    };

    await docRef.update(updateFields);

    await _auditLogRepository.logAction(
      adminId: adminUid,
      adminName: adminUid,
      action: 'UPDATE_TEACHER',
      collectionName: 'teachers',
      documentId: teacher.id,
      oldData: oldDoc.data(),
      newData: updateFields,
      reason: 'O‘qituvchi tahrirlandi: ${teacher.fullName}',
    );
  }

  @override
  Future<void> changeTeacherStatus(
      String teacherId, bool isActive, String adminUid) async {
    final docRef = _firestore.collection('teachers').doc(teacherId);
    await docRef.update({
      'isActive': isActive,
      'updatedAt': FieldValue.serverTimestamp(),
      'updatedBy': adminUid,
    });

    await _auditLogRepository.logAction(
      adminId: adminUid,
      adminName: adminUid,
      action: 'CHANGE_TEACHER_STATUS',
      collectionName: 'teachers',
      documentId: teacherId,
      newData: {'isActive': isActive},
      reason: 'O‘qituvchi holati ${isActive ? "faol" : "faol emas"} qilindi',
    );
  }
}
