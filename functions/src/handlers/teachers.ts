import * as functions from 'firebase-functions';
import * as admin from 'firebase-admin';
import { assertAdmin, createAuditLog } from '../utils/helpers';

export const createTeacher = functions.https.onCall(async (data, context) => {
  const adminInfo = assertAdmin(context);
  const db = admin.firestore();

  const { fullName, phone = '', specialization = '', note = '' } = data;

  if (!fullName || typeof fullName !== 'string' || fullName.trim() === '') {
    throw new functions.https.HttpsError('invalid-argument', 'O‘qituvchining ism-sharifi kiritilishi shart.');
  }

  const teacherRef = db.collection('teachers').doc();
  const now = admin.firestore.FieldValue.serverTimestamp();

  const teacherData = {
    id: teacherRef.id,
    fullName: fullName.trim(),
    phone: phone.trim(),
    specialization: specialization.trim(),
    note: note.trim(),
    isActive: true,
    createdAt: now,
    updatedAt: now,
    createdBy: adminInfo.uid,
    updatedBy: adminInfo.uid,
  };

  await teacherRef.set(teacherData);

  await createAuditLog(
    db,
    adminInfo.uid,
    adminInfo.email || adminInfo.uid,
    'CREATE_TEACHER',
    'teachers',
    teacherRef.id,
    null,
    teacherData,
    `Yangi o‘qituvchi yaratildi: ${fullName}`
  );

  return { success: true, id: teacherRef.id, teacher: teacherData };
});

export const updateTeacher = functions.https.onCall(async (data, context) => {
  const adminInfo = assertAdmin(context);
  const db = admin.firestore();

  const { id, fullName, phone, specialization, note } = data;

  if (!id) {
    throw new functions.https.HttpsError('invalid-argument', 'O‘qituvchi ID ko‘rsatilishi shart.');
  }

  const teacherRef = db.collection('teachers').doc(id);
  const teacherDoc = await teacherRef.get();

  if (!teacherDoc.exists) {
    throw new functions.https.HttpsError('not-found', 'O‘qituvchi topilmadi.');
  }

  const existingData = teacherDoc.data()!;

  const updatedName = fullName !== undefined ? String(fullName).trim() : existingData.fullName;
  if (!updatedName) {
    throw new functions.https.HttpsError('invalid-argument', 'Ism-sharif bo‘sh bo‘lishi mumkin emas.');
  }

  const updateFields = {
    fullName: updatedName,
    phone: phone !== undefined ? String(phone).trim() : existingData.phone,
    specialization: specialization !== undefined ? String(specialization).trim() : existingData.specialization,
    note: note !== undefined ? String(note).trim() : existingData.note,
    updatedAt: admin.firestore.FieldValue.serverTimestamp(),
    updatedBy: adminInfo.uid,
  };

  await teacherRef.update(updateFields);

  await createAuditLog(
    db,
    adminInfo.uid,
    adminInfo.email || adminInfo.uid,
    'UPDATE_TEACHER',
    'teachers',
    id,
    existingData,
    updateFields,
    `O‘qituvchi tahrirlandi: ${updatedName}`
  );

  return { success: true, id };
});

export const changeTeacherStatus = functions.https.onCall(async (data, context) => {
  const adminInfo = assertAdmin(context);
  const db = admin.firestore();

  const { id, isActive } = data;
  if (!id || typeof isActive !== 'boolean') {
    throw new functions.https.HttpsError('invalid-argument', 'O‘qituvchi ID va isActive ko‘rsatilishi shart.');
  }

  const teacherRef = db.collection('teachers').doc(id);
  const teacherDoc = await teacherRef.get();
  if (!teacherDoc.exists) {
    throw new functions.https.HttpsError('not-found', 'O‘qituvchi topilmadi.');
  }

  await teacherRef.update({
    isActive,
    updatedAt: admin.firestore.FieldValue.serverTimestamp(),
    updatedBy: adminInfo.uid,
  });

  await createAuditLog(
    db,
    adminInfo.uid,
    adminInfo.email || adminInfo.uid,
    'CHANGE_TEACHER_STATUS',
    'teachers',
    id,
    { isActive: teacherDoc.data()?.isActive },
    { isActive },
    `O‘qituvchi holati ${isActive ? 'faol' : 'faol emas'} qilindi`
  );

  return { success: true, id, isActive };
});
