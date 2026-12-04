import * as functions from 'firebase-functions';
import * as admin from 'firebase-admin';
import { assertAdmin, createAuditLog } from '../utils/helpers';

export const createLesson = functions.https.onCall(async (data, context) => {
  const adminInfo = assertAdmin(context);
  const db = admin.firestore();

  const {
    name,
    description = '',
    unitDurationMinutes = 50,
    totalUnits,
    pricePerUnit,
    defaultTeacherPercentage = 50,
  } = data;

  if (!name || typeof name !== 'string' || name.trim() === '') {
    throw new functions.https.HttpsError('invalid-argument', 'Dars nomi bo‘sh bo‘lishi mumkin emas.');
  }

  const parsedUnitDuration = Number(unitDurationMinutes);
  if (isNaN(parsedUnitDuration) || parsedUnitDuration < 1) {
    throw new functions.https.HttpsError('invalid-argument', 'Bitta soat davomiyligi kamida 1 daqiqa bo‘lishi kerak.');
  }

  const parsedTotalUnits = Number(totalUnits);
  if (isNaN(parsedTotalUnits) || parsedTotalUnits < 1 || !Number.isInteger(parsedTotalUnits)) {
    throw new functions.https.HttpsError('invalid-argument', 'Jami dars soatlari musbat butun son bo‘lishi kerak.');
  }

  const parsedPricePerUnit = Number(pricePerUnit);
  if (isNaN(parsedPricePerUnit) || parsedPricePerUnit < 0 || !Number.isInteger(parsedPricePerUnit)) {
    throw new functions.https.HttpsError('invalid-argument', 'Har bir soat narxi musbat butun son (so‘mda) bo‘lishi kerak.');
  }

  const parsedTeacherPercentage = Number(defaultTeacherPercentage);
  if (isNaN(parsedTeacherPercentage) || parsedTeacherPercentage < 0 || parsedTeacherPercentage > 100) {
    throw new functions.https.HttpsError('invalid-argument', 'O‘qituvchi ulush foizi 0 dan 100 gacha bo‘lishi kerak.');
  }

  // Server-side calculation of totalDurationMinutes and totalPrice
  const totalDurationMinutes = parsedUnitDuration * parsedTotalUnits;
  const totalPrice = parsedPricePerUnit * parsedTotalUnits;

  const lessonRef = db.collection('lessons').doc();
  const now = admin.firestore.FieldValue.serverTimestamp();

  const lessonData = {
    id: lessonRef.id,
    name: name.trim(),
    description: description.trim(),
    unitDurationMinutes: parsedUnitDuration,
    totalUnits: parsedTotalUnits,
    pricePerUnit: parsedPricePerUnit,
    totalDurationMinutes,
    totalPrice,
    defaultTeacherPercentage: parsedTeacherPercentage,
    isActive: true,
    createdAt: now,
    updatedAt: now,
    createdBy: adminInfo.uid,
    updatedBy: adminInfo.uid,
  };

  await lessonRef.set(lessonData);

  await createAuditLog(
    db,
    adminInfo.uid,
    adminInfo.email || adminInfo.uid,
    'CREATE_LESSON',
    'lessons',
    lessonRef.id,
    null,
    lessonData,
    `Yangi dars turi yaratildi: ${name}`
  );

  return { success: true, id: lessonRef.id, lesson: lessonData };
});

export const updateLesson = functions.https.onCall(async (data, context) => {
  const adminInfo = assertAdmin(context);
  const db = admin.firestore();

  const {
    id,
    name,
    description,
    unitDurationMinutes,
    totalUnits,
    pricePerUnit,
    defaultTeacherPercentage,
  } = data;

  if (!id) {
    throw new functions.https.HttpsError('invalid-argument', 'Dars ID ko‘rsatilishi shart.');
  }

  const lessonRef = db.collection('lessons').doc(id);
  const lessonDoc = await lessonRef.get();

  if (!lessonDoc.exists) {
    throw new functions.https.HttpsError('not-found', 'Dars topilmadi.');
  }

  const existingData = lessonDoc.data()!;

  const updatedName = name !== undefined ? String(name).trim() : existingData.name;
  if (!updatedName) {
    throw new functions.https.HttpsError('invalid-argument', 'Dars nomi bo‘sh bo‘lishi mumkin emas.');
  }

  const updatedUnitDuration = unitDurationMinutes !== undefined ? Number(unitDurationMinutes) : existingData.unitDurationMinutes;
  if (isNaN(updatedUnitDuration) || updatedUnitDuration < 1) {
    throw new functions.https.HttpsError('invalid-argument', 'Bitta soat davomiyligi kamida 1 daqiqa bo‘lishi kerak.');
  }

  const updatedTotalUnits = totalUnits !== undefined ? Number(totalUnits) : existingData.totalUnits;
  if (isNaN(updatedTotalUnits) || updatedTotalUnits < 1 || !Number.isInteger(updatedTotalUnits)) {
    throw new functions.https.HttpsError('invalid-argument', 'Jami dars soatlari musbat butun son bo‘lishi kerak.');
  }

  const updatedPricePerUnit = pricePerUnit !== undefined ? Number(pricePerUnit) : existingData.pricePerUnit;
  if (isNaN(updatedPricePerUnit) || updatedPricePerUnit < 0 || !Number.isInteger(updatedPricePerUnit)) {
    throw new functions.https.HttpsError('invalid-argument', 'Har bir soat narxi musbat integer bo‘lishi kerak.');
  }

  const updatedTeacherPercentage = defaultTeacherPercentage !== undefined ? Number(defaultTeacherPercentage) : existingData.defaultTeacherPercentage;
  if (isNaN(updatedTeacherPercentage) || updatedTeacherPercentage < 0 || updatedTeacherPercentage > 100) {
    throw new functions.https.HttpsError('invalid-argument', 'O‘qituvchi foizi 0 va 100 orasida bo‘lishi kerak.');
  }

  // Recalculate totals on server
  const totalDurationMinutes = updatedUnitDuration * updatedTotalUnits;
  const totalPrice = updatedPricePerUnit * updatedTotalUnits;

  const updateFields = {
    name: updatedName,
    description: description !== undefined ? String(description).trim() : existingData.description,
    unitDurationMinutes: updatedUnitDuration,
    totalUnits: updatedTotalUnits,
    pricePerUnit: updatedPricePerUnit,
    totalDurationMinutes,
    totalPrice,
    defaultTeacherPercentage: updatedTeacherPercentage,
    updatedAt: admin.firestore.FieldValue.serverTimestamp(),
    updatedBy: adminInfo.uid,
  };

  await lessonRef.update(updateFields);

  await createAuditLog(
    db,
    adminInfo.uid,
    adminInfo.email || adminInfo.uid,
    'UPDATE_LESSON',
    'lessons',
    id,
    existingData,
    updateFields,
    `Dars turi tahrirlandi: ${updatedName}`
  );

  return { success: true, id };
});

export const changeLessonStatus = functions.https.onCall(async (data, context) => {
  const adminInfo = assertAdmin(context);
  const db = admin.firestore();

  const { id, isActive } = data;
  if (!id || typeof isActive !== 'boolean') {
    throw new functions.https.HttpsError('invalid-argument', 'Dars ID va isActive ko‘rsatilishi shart.');
  }

  const lessonRef = db.collection('lessons').doc(id);
  const lessonDoc = await lessonRef.get();
  if (!lessonDoc.exists) {
    throw new functions.https.HttpsError('not-found', 'Dars topilmadi.');
  }

  await lessonRef.update({
    isActive,
    updatedAt: admin.firestore.FieldValue.serverTimestamp(),
    updatedBy: adminInfo.uid,
  });

  await createAuditLog(
    db,
    adminInfo.uid,
    adminInfo.email || adminInfo.uid,
    'CHANGE_LESSON_STATUS',
    'lessons',
    id,
    { isActive: lessonDoc.data()?.isActive },
    { isActive },
    `Dars holati ${isActive ? 'faol' : 'faol emas'} qilindi`
  );

  return { success: true, id, isActive };
});
