import * as functions from 'firebase-functions';
import * as admin from 'firebase-admin';
import { assertAdmin, createAuditLog, checkTimeOverlap, calculateFinancials } from '../utils/helpers';

export const createSession = functions.https.onCall(async (data, context) => {
  const adminInfo = assertAdmin(context);
  const db = admin.firestore();

  const {
    studentLessonPackageId,
    teacherId,
    startTime, // ISO string or timestamp millis
    unitsCount = 1,
    note = '',
  } = data;

  if (!studentLessonPackageId || !teacherId || !startTime) {
    throw new functions.https.HttpsError(
      'invalid-argument',
      'studentLessonPackageId, teacherId va startTime kiritilishi shart.'
    );
  }

  const parsedUnitsCount = Number(unitsCount);
  if (isNaN(parsedUnitsCount) || parsedUnitsCount < 1 || !Number.isInteger(parsedUnitsCount)) {
    throw new functions.https.HttpsError('invalid-argument', 'Mashg‘ulot birligi (unitsCount) musbat integer bo‘lishi kerak.');
  }

  // 1. Fetch package
  const pkgDoc = await db.collection('studentLessonPackages').doc(studentLessonPackageId).get();
  if (!pkgDoc.exists || pkgDoc.data()?.status !== 'ACTIVE') {
    throw new functions.https.HttpsError('not-found', 'Faol dars paketi topilmadi.');
  }

  const pkgData = pkgDoc.data()!;
  const { studentId, lessonId, unitDurationMinutesSnapshot, pricePerUnitSnapshot, lessonNameSnapshot } = pkgData;

  // 2. Fetch teacher assignment
  const assignSnap = await db
    .collection('teacherLessonAssignments')
    .where('lessonId', '==', lessonId)
    .where('teacherId', '==', teacherId)
    .where('isActive', '==', true)
    .limit(1)
    .get();

  if (assignSnap.empty) {
    throw new functions.https.HttpsError(
      'failed-precondition',
      'O‘qituvchi ushbu darsga biriktirilmagan.'
    );
  }

  const assignData = assignSnap.docs[0].data();
  const teacherPercentageSnapshot = assignData.teacherPercentage;

  // 3. Time calculations
  const startDate = typeof startTime === 'number' ? new Date(startTime) : new Date(startTime);
  if (isNaN(startDate.getTime())) {
    throw new functions.https.HttpsError('invalid-argument', 'Boshlanish vaqti (startTime) noto‘g‘ri formatda.');
  }

  const sessionDurationMinutes = parsedUnitsCount * unitDurationMinutesSnapshot;
  const endDate = new Date(startDate.getTime() + sessionDurationMinutes * 60 * 1000);

  const startTimestamp = admin.firestore.Timestamp.fromDate(startDate);
  const endTimestamp = admin.firestore.Timestamp.fromDate(endDate);

  // 4. Overlap Check for Teacher (PLANNED or COMPLETED sessions)
  const teacherSessionsSnap = await db
    .collection('sessions')
    .where('teacherId', '==', teacherId)
    .where('status', 'in', ['PLANNED', 'COMPLETED'])
    .get();

  for (const doc of teacherSessionsSnap.docs) {
    const s = doc.data();
    if (checkTimeOverlap(startTimestamp, endTimestamp, s.startTime, s.endTime)) {
      throw new functions.https.HttpsError(
        'already-exists',
        'O‘qituvchi bu vaqtda boshqa darsda band.'
      );
    }
  }

  // 5. Overlap Check for Student
  const studentSessionsSnap = await db
    .collection('sessions')
    .where('studentId', '==', studentId)
    .where('status', 'in', ['PLANNED', 'COMPLETED'])
    .get();

  for (const doc of studentSessionsSnap.docs) {
    const s = doc.data();
    if (checkTimeOverlap(startTimestamp, endTimestamp, s.startTime, s.endTime)) {
      throw new functions.https.HttpsError(
        'already-exists',
        'O‘quvchi bu vaqtda boshqa darsda band.'
      );
    }
  }

  // 6. Financial Snapshots
  const sessionPrice = parsedUnitsCount * pricePerUnitSnapshot;
  const { teacherAmount, centerAmount } = calculateFinancials(sessionPrice, teacherPercentageSnapshot);

  const sessionRef = db.collection('sessions').doc();
  const now = admin.firestore.FieldValue.serverTimestamp();

  const sessionData = {
    id: sessionRef.id,
    studentLessonPackageId,
    lessonId,
    teacherId,
    studentId,
    sessionDate: startTimestamp,
    startTime: startTimestamp,
    endTime: endTimestamp,
    unitsCount: parsedUnitsCount,
    status: 'PLANNED',
    lessonNameSnapshot,
    unitDurationMinutesSnapshot,
    pricePerUnitSnapshot,
    sessionDurationMinutes,
    sessionPrice,
    teacherPercentageSnapshot,
    teacherAmount,
    centerAmount,
    financialApplied: false,
    note: String(note).trim(),
    createdAt: now,
    updatedAt: now,
    createdBy: adminInfo.uid,
    updatedBy: adminInfo.uid,
  };

  await sessionRef.set(sessionData);

  await createAuditLog(
    db,
    adminInfo.uid,
    adminInfo.email || adminInfo.uid,
    'CREATE_SESSION',
    'sessions',
    sessionRef.id,
    null,
    sessionData,
    `Yangi mashg‘ulot yaratildi: ${lessonNameSnapshot}`
  );

  return { success: true, id: sessionRef.id, session: sessionData };
});

export const updatePlannedSession = functions.https.onCall(async (data, context) => {
  const adminInfo = assertAdmin(context);
  const db = admin.firestore();

  const { id, teacherId, startTime, unitsCount, note } = data;
  if (!id) {
    throw new functions.https.HttpsError('invalid-argument', 'Session ID kiritilishi shart.');
  }

  const sessionRef = db.collection('sessions').doc(id);
  const sessionDoc = await sessionRef.get();
  if (!sessionDoc.exists) {
    throw new functions.https.HttpsError('not-found', 'Mashg‘ulot topilmadi.');
  }

  const existingData = sessionDoc.data()!;
  if (existingData.status !== 'PLANNED') {
    throw new functions.https.HttpsError(
      'failed-precondition',
      'Faqat PLANNED holatidagi mashg‘ulotlarni tahrirlash mumkin.'
    );
  }

  const targetTeacherId = teacherId || existingData.teacherId;
  const targetUnitsCount = unitsCount !== undefined ? Number(unitsCount) : existingData.unitsCount;
  const targetStartDate = startTime ? new Date(startTime) : existingData.startTime.toDate();

  const sessionDurationMinutes = targetUnitsCount * existingData.unitDurationMinutesSnapshot;
  const targetEndDate = new Date(targetStartDate.getTime() + sessionDurationMinutes * 60 * 1000);

  const startTimestamp = admin.firestore.Timestamp.fromDate(targetStartDate);
  const endTimestamp = admin.firestore.Timestamp.fromDate(targetEndDate);

  // Overlap checks excluding current session
  const teacherSessionsSnap = await db
    .collection('sessions')
    .where('teacherId', '==', targetTeacherId)
    .where('status', 'in', ['PLANNED', 'COMPLETED'])
    .get();

  for (const doc of teacherSessionsSnap.docs) {
    if (doc.id === id) continue;
    const s = doc.data();
    if (checkTimeOverlap(startTimestamp, endTimestamp, s.startTime, s.endTime)) {
      throw new functions.https.HttpsError('already-exists', 'O‘qituvchi bu vaqtda boshqa darsda band.');
    }
  }

  const studentSessionsSnap = await db
    .collection('sessions')
    .where('studentId', '==', existingData.studentId)
    .where('status', 'in', ['PLANNED', 'COMPLETED'])
    .get();

  for (const doc of studentSessionsSnap.docs) {
    if (doc.id === id) continue;
    const s = doc.data();
    if (checkTimeOverlap(startTimestamp, endTimestamp, s.startTime, s.endTime)) {
      throw new functions.https.HttpsError('already-exists', 'O‘quvchi bu vaqtda boshqa darsda band.');
    }
  }

  const sessionPrice = targetUnitsCount * existingData.pricePerUnitSnapshot;
  const { teacherAmount, centerAmount } = calculateFinancials(sessionPrice, existingData.teacherPercentageSnapshot);

  const updateFields = {
    teacherId: targetTeacherId,
    sessionDate: startTimestamp,
    startTime: startTimestamp,
    endTime: endTimestamp,
    unitsCount: targetUnitsCount,
    sessionDurationMinutes,
    sessionPrice,
    teacherAmount,
    centerAmount,
    note: note !== undefined ? String(note).trim() : existingData.note,
    updatedAt: admin.firestore.FieldValue.serverTimestamp(),
    updatedBy: adminInfo.uid,
  };

  await sessionRef.update(updateFields);

  await createAuditLog(
    db,
    adminInfo.uid,
    adminInfo.email || adminInfo.uid,
    'UPDATE_PLANNED_SESSION',
    'sessions',
    id,
    existingData,
    updateFields,
    'Rejalashtirilgan mashg‘ulot tahrirlandi'
  );

  return { success: true, id };
});

export const completeSession = functions.https.onCall(async (data, context) => {
  const adminInfo = assertAdmin(context);
  const db = admin.firestore();

  const { id } = data;
  if (!id) {
    throw new functions.https.HttpsError('invalid-argument', 'Session ID kiritilishi shart.');
  }

  const sessionRef = db.collection('sessions').doc(id);

  return db.runTransaction(async (transaction) => {
    const sessionDoc = await transaction.get(sessionRef);
    if (!sessionDoc.exists) {
      throw new functions.https.HttpsError('not-found', 'Mashg‘ulot topilmadi.');
    }

    const sessionData = sessionDoc.data()!;

    // Idempotency check: if already COMPLETED and financialApplied, return cleanly without duplicating logic
    if (sessionData.status === 'COMPLETED' && sessionData.financialApplied === true) {
      return { success: true, id, message: 'Mashg‘ulot allaqachon yakunlangan.' };
    }

    if (sessionData.status === 'CANCELLED') {
      throw new functions.https.HttpsError('failed-precondition', 'Bekor qilingan mashg‘ulotni yakunlab bo‘lmaydi.');
    }

    const pkgRef = db.collection('studentLessonPackages').doc(sessionData.studentLessonPackageId);
    const pkgDoc = await transaction.get(pkgRef);

    if (!pkgDoc.exists) {
      throw new functions.https.HttpsError('not-found', 'Dars paketi topilmadi.');
    }

    const pkgData = pkgDoc.data()!;

    // Unit balance validation check
    if (pkgData.remainingUnits < sessionData.unitsCount) {
      throw new functions.https.HttpsError(
        'failed-precondition',
        'Paketda yetarli dars soati qolmagan.'
      );
    }

    const newUsedUnits = pkgData.usedUnits + sessionData.unitsCount;
    const newRemainingUnits = pkgData.remainingUnits - sessionData.unitsCount;
    const isPkgCompleted = newRemainingUnits === 0;

    // Transaction updates
    transaction.update(pkgRef, {
      usedUnits: newUsedUnits,
      remainingUnits: newRemainingUnits,
      status: isPkgCompleted ? 'COMPLETED' : pkgData.status,
      updatedAt: admin.firestore.FieldValue.serverTimestamp(),
      updatedBy: adminInfo.uid,
    });

    const now = admin.firestore.FieldValue.serverTimestamp();
    transaction.update(sessionRef, {
      status: 'COMPLETED',
      financialApplied: true,
      completedAt: now,
      updatedAt: now,
      updatedBy: adminInfo.uid,
    });

    await createAuditLog(
      db,
      adminInfo.uid,
      adminInfo.email || adminInfo.uid,
      'COMPLETE_SESSION',
      'sessions',
      id,
      sessionData,
      { status: 'COMPLETED', financialApplied: true },
      `Mashg‘ulot yakunlandi (COMPLETED). ${sessionData.unitsCount} soat ayirildi.`
    );

    return { success: true, id };
  });
});

export const cancelSession = functions.https.onCall(async (data, context) => {
  const adminInfo = assertAdmin(context);
  const db = admin.firestore();

  const { id, reason = '' } = data;
  if (!id) {
    throw new functions.https.HttpsError('invalid-argument', 'Session ID kiritilishi shart.');
  }

  const sessionRef = db.collection('sessions').doc(id);

  return db.runTransaction(async (transaction) => {
    const sessionDoc = await transaction.get(sessionRef);
    if (!sessionDoc.exists) {
      throw new functions.https.HttpsError('not-found', 'Mashg‘ulot topilmadi.');
    }

    const sessionData = sessionDoc.data()!;

    if (sessionData.status === 'CANCELLED') {
      return { success: true, id, message: 'Mashg‘ulot allaqachon bekor qilingan.' };
    }

    const wasCompleted = sessionData.status === 'COMPLETED' && sessionData.financialApplied === true;

    if (wasCompleted) {
      const pkgRef = db.collection('studentLessonPackages').doc(sessionData.studentLessonPackageId);
      const pkgDoc = await transaction.get(pkgRef);

      if (pkgDoc.exists) {
        const pkgData = pkgDoc.data()!;
        const restoredUsedUnits = Math.max(0, pkgData.usedUnits - sessionData.unitsCount);
        const restoredRemainingUnits = pkgData.remainingUnits + sessionData.unitsCount;

        transaction.update(pkgRef, {
          usedUnits: restoredUsedUnits,
          remainingUnits: restoredRemainingUnits,
          status: 'ACTIVE',
          updatedAt: admin.firestore.FieldValue.serverTimestamp(),
          updatedBy: adminInfo.uid,
        });
      }
    }

    const now = admin.firestore.FieldValue.serverTimestamp();
    transaction.update(sessionRef, {
      status: 'CANCELLED',
      financialApplied: false,
      cancelledAt: now,
      cancellationReason: String(reason).trim(),
      updatedAt: now,
      updatedBy: adminInfo.uid,
    });

    await createAuditLog(
      db,
      adminInfo.uid,
      adminInfo.email || adminInfo.uid,
      'CANCEL_SESSION',
      'sessions',
      id,
      sessionData,
      { status: 'CANCELLED', financialApplied: false, cancellationReason: reason },
      `Mashg‘ulot bekor qilindi. Sabab: ${reason || 'Kiritilmagan'}`
    );

    return { success: true, id };
  });
});

export const changeSessionStatus = functions.https.onCall(async (data, context) => {
  const adminInfo = assertAdmin(context);
  const db = admin.firestore();

  const { id, status } = data;
  const validStatuses = ['PLANNED', 'COMPLETED', 'CANCELLED', 'STUDENT_ABSENT', 'TEACHER_ABSENT'];

  if (!id || !validStatuses.includes(status)) {
    throw new functions.https.HttpsError('invalid-argument', 'Yaroqli status ko‘rsatilishi shart.');
  }

  if (status === 'COMPLETED') {
    return completeSession.run(data, context);
  }
  if (status === 'CANCELLED') {
    return cancelSession.run(data, context);
  }

  const sessionRef = db.collection('sessions').doc(id);
  const sessionDoc = await sessionRef.get();
  if (!sessionDoc.exists) {
    throw new functions.https.HttpsError('not-found', 'Mashg‘ulot topilmadi.');
  }

  await sessionRef.update({
    status,
    updatedAt: admin.firestore.FieldValue.serverTimestamp(),
    updatedBy: adminInfo.uid,
  });

  await createAuditLog(
    db,
    adminInfo.uid,
    adminInfo.email || adminInfo.uid,
    'CHANGE_SESSION_STATUS',
    'sessions',
    id,
    { status: sessionDoc.data()?.status },
    { status },
    `Mashg‘ulot holati ${status} ga o‘zgartirildi`
  );

  return { success: true, id, status };
});
