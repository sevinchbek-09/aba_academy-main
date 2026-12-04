import * as functions from 'firebase-functions';
import * as admin from 'firebase-admin';
import { assertAdmin, createAuditLog } from '../utils/helpers';

export const assignTeacherToLesson = functions.https.onCall(async (data, context) => {
  const adminInfo = assertAdmin(context);
  const db = admin.firestore();

  const { lessonId, teacherId, teacherPercentage } = data;

  if (!lessonId || !teacherId) {
    throw new functions.https.HttpsError('invalid-argument', 'lessonId va teacherId kiritilishi shart.');
  }

  // Check if lesson exists
  const lessonDoc = await db.collection('lessons').doc(lessonId).get();
  if (!lessonDoc.exists) {
    throw new functions.https.HttpsError('not-found', 'Dars topilmadi.');
  }

  // Check if teacher exists
  const teacherDoc = await db.collection('teachers').doc(teacherId).get();
  if (!teacherDoc.exists) {
    throw new functions.https.HttpsError('not-found', 'O‘qituvchi topilmadi.');
  }

  // Check duplicate assignment (must not duplicate active or inactive combination)
  const existingAssignSnap = await db
    .collection('teacherLessonAssignments')
    .where('lessonId', '==', lessonId)
    .where('teacherId', '==', teacherId)
    .where('isActive', '==', true)
    .limit(1)
    .get();

  if (!existingAssignSnap.empty) {
    throw new functions.https.HttpsError(
      'already-exists',
      'O‘qituvchi allaqachon ushbu darsga biriktirilgan.'
    );
  }

  const lessonData = lessonDoc.data()!;
  const percentage = teacherPercentage !== undefined ? Number(teacherPercentage) : lessonData.defaultTeacherPercentage;

  if (isNaN(percentage) || percentage < 0 || percentage > 100) {
    throw new functions.https.HttpsError('invalid-argument', 'O‘qituvchi foizi 0 va 100 orasida bo‘lishi kerak.');
  }

  const assignRef = db.collection('teacherLessonAssignments').doc();
  const now = admin.firestore.FieldValue.serverTimestamp();

  const assignData = {
    id: assignRef.id,
    lessonId,
    teacherId,
    teacherPercentage: percentage,
    isActive: true,
    createdAt: now,
    updatedAt: now,
    createdBy: adminInfo.uid,
    updatedBy: adminInfo.uid,
  };

  await assignRef.set(assignData);

  await createAuditLog(
    db,
    adminInfo.uid,
    adminInfo.email || adminInfo.uid,
    'ASSIGN_TEACHER_TO_LESSON',
    'teacherLessonAssignments',
    assignRef.id,
    null,
    assignData,
    `O‘qituvchi (${teacherDoc.data()?.fullName}) darsga (${lessonData.name}) biriktirildi. Foiz: ${percentage}%`
  );

  return { success: true, id: assignRef.id, assignment: assignData };
});

export const updateTeacherLessonAssignment = functions.https.onCall(async (data, context) => {
  const adminInfo = assertAdmin(context);
  const db = admin.firestore();

  const { id, teacherPercentage } = data;

  if (!id || teacherPercentage === undefined) {
    throw new functions.https.HttpsError('invalid-argument', 'Biriktirish ID va teacherPercentage kiritilishi shart.');
  }

  const percentage = Number(teacherPercentage);
  if (isNaN(percentage) || percentage < 0 || percentage > 100) {
    throw new functions.https.HttpsError('invalid-argument', 'O‘qituvchi foizi 0 va 100 orasida bo‘lishi kerak.');
  }

  const assignRef = db.collection('teacherLessonAssignments').doc(id);
  const assignDoc = await assignRef.get();

  if (!assignDoc.exists) {
    throw new functions.https.HttpsError('not-found', 'Biriktirish topilmadi.');
  }

  const existingData = assignDoc.data()!;

  await assignRef.update({
    teacherPercentage: percentage,
    updatedAt: admin.firestore.FieldValue.serverTimestamp(),
    updatedBy: adminInfo.uid,
  });

  await createAuditLog(
    db,
    adminInfo.uid,
    adminInfo.email || adminInfo.uid,
    'UPDATE_TEACHER_LESSON_ASSIGNMENT',
    'teacherLessonAssignments',
    id,
    existingData,
    { teacherPercentage: percentage },
    `O‘qituvchi ulush foizi o‘zgartirildi: ${percentage}%`
  );

  return { success: true, id, teacherPercentage: percentage };
});

export const deactivateTeacherLessonAssignment = functions.https.onCall(async (data, context) => {
  const adminInfo = assertAdmin(context);
  const db = admin.firestore();

  const { id } = data;
  if (!id) {
    throw new functions.https.HttpsError('invalid-argument', 'Biriktirish ID kiritilishi shart.');
  }

  const assignRef = db.collection('teacherLessonAssignments').doc(id);
  const assignDoc = await assignRef.get();
  if (!assignDoc.exists) {
    throw new functions.https.HttpsError('not-found', 'Biriktirish topilmadi.');
  }

  await assignRef.update({
    isActive: false,
    updatedAt: admin.firestore.FieldValue.serverTimestamp(),
    updatedBy: adminInfo.uid,
  });

  await createAuditLog(
    db,
    adminInfo.uid,
    adminInfo.email || adminInfo.uid,
    'DEACTIVATE_TEACHER_LESSON_ASSIGNMENT',
    'teacherLessonAssignments',
    id,
    { isActive: true },
    { isActive: false },
    'O‘qituvchining darsga biriktiruvi o‘chirildi'
  );

  return { success: true, id };
});
