import * as functions from 'firebase-functions';
import * as admin from 'firebase-admin';
import { assertAdmin, createAuditLog } from '../utils/helpers';

export const assignLessonPackageToStudent = functions.https.onCall(async (data, context) => {
  const adminInfo = assertAdmin(context);
  const db = admin.firestore();

  const { studentId, lessonId } = data;

  if (!studentId || !lessonId) {
    throw new functions.https.HttpsError('invalid-argument', 'studentId va lessonId kiritilishi shart.');
  }

  // Check student
  const studentDoc = await db.collection('students').doc(studentId).get();
  if (!studentDoc.exists || !studentDoc.data()?.isActive) {
    throw new functions.https.HttpsError('not-found', 'Faol o‘quvchi topilmadi.');
  }

  // Check lesson
  const lessonDoc = await db.collection('lessons').doc(lessonId).get();
  if (!lessonDoc.exists || !lessonDoc.data()?.isActive) {
    throw new functions.https.HttpsError('not-found', 'Faol dars turi topilmadi.');
  }

  const lessonData = lessonDoc.data()!;
  const pkgRef = db.collection('studentLessonPackages').doc();
  const now = admin.firestore.FieldValue.serverTimestamp();

  const pkgData = {
    id: pkgRef.id,
    studentId,
    lessonId,
    lessonNameSnapshot: lessonData.name,
    unitDurationMinutesSnapshot: lessonData.unitDurationMinutes,
    totalUnitsSnapshot: lessonData.totalUnits,
    pricePerUnitSnapshot: lessonData.pricePerUnit,
    totalDurationMinutesSnapshot: lessonData.totalDurationMinutes,
    totalPriceSnapshot: lessonData.totalPrice,
    usedUnits: 0,
    remainingUnits: lessonData.totalUnits,
    status: 'ACTIVE',
    isActive: true,
    createdAt: now,
    updatedAt: now,
    createdBy: adminInfo.uid,
    updatedBy: adminInfo.uid,
  };

  await pkgRef.set(pkgData);

  await createAuditLog(
    db,
    adminInfo.uid,
    adminInfo.email || adminInfo.uid,
    'ASSIGN_LESSON_PACKAGE_TO_STUDENT',
    'studentLessonPackages',
    pkgRef.id,
    null,
    pkgData,
    `O‘quvchiga (${studentDoc.data()?.fullName}) paket (${lessonData.name}) biriktirildi`
  );

  return { success: true, id: pkgRef.id, package: pkgData };
});

export const cancelStudentLessonPackage = functions.https.onCall(async (data, context) => {
  const adminInfo = assertAdmin(context);
  const db = admin.firestore();

  const { id, reason = '' } = data;
  if (!id) {
    throw new functions.https.HttpsError('invalid-argument', 'Paket ID kiritilishi shart.');
  }

  const pkgRef = db.collection('studentLessonPackages').doc(id);
  const pkgDoc = await pkgRef.get();

  if (!pkgDoc.exists) {
    throw new functions.https.HttpsError('not-found', 'Paket topilmadi.');
  }

  const existingData = pkgDoc.data()!;

  await pkgRef.update({
    status: 'CANCELLED',
    isActive: false,
    updatedAt: admin.firestore.FieldValue.serverTimestamp(),
    updatedBy: adminInfo.uid,
  });

  await createAuditLog(
    db,
    adminInfo.uid,
    adminInfo.email || adminInfo.uid,
    'CANCEL_STUDENT_LESSON_PACKAGE',
    'studentLessonPackages',
    id,
    existingData,
    { status: 'CANCELLED', isActive: false },
    reason || 'Paket bekor qilindi'
  );

  return { success: true, id };
});
