import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../core/services/lesson_calculation_service.dart';
import '../../models/lesson.dart';
import '../audit_log_repository.dart';
import '../lesson_repository.dart';

class FirestoreLessonRepository implements LessonRepository {
  final FirebaseFirestore _firestore;
  final AuditLogRepository _auditLogRepository;

  FirestoreLessonRepository(this._firestore, this._auditLogRepository);

  @override
  Stream<List<Lesson>> getLessonsStream() {
    return _firestore.collection('lessons').snapshots().map(
          (snap) => snap.docs
              .map((doc) => Lesson.fromFirestore(doc.data(), doc.id))
              .toList(),
        );
  }

  @override
  Future<List<Lesson>> getLessons() async {
    final snap = await _firestore.collection('lessons').get();
    return snap.docs
        .map((doc) => Lesson.fromFirestore(doc.data(), doc.id))
        .toList();
  }

  @override
  Future<void> createLesson(Lesson lesson, String adminUid) async {
    LessonCalculationService.validateLessonInput(
      name: lesson.name,
      unitDurationMinutes: lesson.unitDurationMinutes,
      totalUnits: lesson.totalUnits,
      pricePerUnit: lesson.pricePerUnit,
      defaultTeacherPercentage: lesson.defaultTeacherPercentage,
    );

    final totalDuration = LessonCalculationService.calculateTotalDuration(
      lesson.unitDurationMinutes,
      lesson.totalUnits,
    );
    final totalPrice = LessonCalculationService.calculateTotalPrice(
      lesson.pricePerUnit,
      lesson.totalUnits,
    );

    final docRef = _firestore.collection('lessons').doc();
    final data = {
      'id': docRef.id,
      'name': lesson.name.trim(),
      'description': lesson.description.trim(),
      'unitDurationMinutes': lesson.unitDurationMinutes,
      'totalUnits': lesson.totalUnits,
      'pricePerUnit': lesson.pricePerUnit,
      'totalDurationMinutes': totalDuration,
      'totalPrice': totalPrice,
      'defaultTeacherPercentage': lesson.defaultTeacherPercentage,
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
      action: 'CREATE_LESSON',
      collectionName: 'lessons',
      documentId: docRef.id,
      newData: data,
      reason: 'Yangi dars turi yaratildi: ${lesson.name}',
    );
  }

  @override
  Future<void> updateLesson(Lesson lesson, String adminUid) async {
    LessonCalculationService.validateLessonInput(
      name: lesson.name,
      unitDurationMinutes: lesson.unitDurationMinutes,
      totalUnits: lesson.totalUnits,
      pricePerUnit: lesson.pricePerUnit,
      defaultTeacherPercentage: lesson.defaultTeacherPercentage,
    );

    final totalDuration = LessonCalculationService.calculateTotalDuration(
      lesson.unitDurationMinutes,
      lesson.totalUnits,
    );
    final totalPrice = LessonCalculationService.calculateTotalPrice(
      lesson.pricePerUnit,
      lesson.totalUnits,
    );

    final docRef = _firestore.collection('lessons').doc(lesson.id);
    final oldDoc = await docRef.get();

    final updateFields = {
      'name': lesson.name.trim(),
      'description': lesson.description.trim(),
      'unitDurationMinutes': lesson.unitDurationMinutes,
      'totalUnits': lesson.totalUnits,
      'pricePerUnit': lesson.pricePerUnit,
      'totalDurationMinutes': totalDuration,
      'totalPrice': totalPrice,
      'defaultTeacherPercentage': lesson.defaultTeacherPercentage,
      'updatedAt': FieldValue.serverTimestamp(),
      'updatedBy': adminUid,
    };

    await docRef.update(updateFields);

    await _auditLogRepository.logAction(
      adminId: adminUid,
      adminName: adminUid,
      action: 'UPDATE_LESSON',
      collectionName: 'lessons',
      documentId: lesson.id,
      oldData: oldDoc.data(),
      newData: updateFields,
      reason: 'Dars turi tahrirlandi: ${lesson.name}',
    );
  }

  @override
  Future<void> changeLessonStatus(
      String lessonId, bool isActive, String adminUid) async {
    final docRef = _firestore.collection('lessons').doc(lessonId);
    await docRef.update({
      'isActive': isActive,
      'updatedAt': FieldValue.serverTimestamp(),
      'updatedBy': adminUid,
    });

    await _auditLogRepository.logAction(
      adminId: adminUid,
      adminName: adminUid,
      action: 'CHANGE_LESSON_STATUS',
      collectionName: 'lessons',
      documentId: lessonId,
      newData: {'isActive': isActive},
      reason: 'Dars holati ${isActive ? "faol" : "faol emas"} qilindi',
    );
  }
}
