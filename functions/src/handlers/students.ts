import * as functions from 'firebase-functions';
import * as admin from 'firebase-admin';
import { assertAdmin, createAuditLog } from '../utils/helpers';

export const createStudent = functions.https.onCall(async (data, context) => {
  const adminInfo = assertAdmin(context);
  const db = admin.firestore();

  const {
    fullName,
    birthDate = '',
    phone = '',
    parentName = '',
    parentPhone = '',
    address = '',
    note = '',
  } = data;

  if (!fullName || typeof fullName !== 'string' || fullName.trim() === '') {
    throw new functions.https.HttpsError('invalid-argument', 'O‘quvchining ism-sharifi kiritilishi shart.');
  }

  const studentRef = db.collection('students').doc();
  const now = admin.firestore.FieldValue.serverTimestamp();

  const studentData = {
    id: studentRef.id,
    fullName: fullName.trim(),
    birthDate: String(birthDate).trim(),
    phone: String(phone).trim(),
    parentName: String(parentName).trim(),
    parentPhone: String(parentPhone).trim(),
    address: String(address).trim(),
    note: String(note).trim(),
    isActive: true,
    createdAt: now,
    updatedAt: now,
    createdBy: adminInfo.uid,
    updatedBy: adminInfo.uid,
  };

  await studentRef.set(studentData);

  await createAuditLog(
    db,
    adminInfo.uid,
    adminInfo.email || adminInfo.uid,
    'CREATE_STUDENT',
    'students',
    studentRef.id,
    null,
    studentData,
    `Yangi o‘quvchi yaratildi: ${fullName}`
  );

  return { success: true, id: studentRef.id, student: studentData };
});

export const updateStudent = functions.https.onCall(async (data, context) => {
  const adminInfo = assertAdmin(context);
  const db = admin.firestore();

  const { id, fullName, birthDate, phone, parentName, parentPhone, address, note } = data;

  if (!id) {
    throw new functions.https.HttpsError('invalid-argument', 'O‘quvchi ID ko‘rsatilishi shart.');
  }

  const studentRef = db.collection('students').doc(id);
  const studentDoc = await studentRef.get();

  if (!studentDoc.exists) {
    throw new functions.https.HttpsError('not-found', 'O‘quvchi topilmadi.');
  }

  const existingData = studentDoc.data()!;

  const updatedName = fullName !== undefined ? String(fullName).trim() : existingData.fullName;
  if (!updatedName) {
    throw new functions.https.HttpsError('invalid-argument', 'Ism-sharif bo‘sh bo‘lishi mumkin emas.');
  }

  const updateFields = {
    fullName: updatedName,
    birthDate: birthDate !== undefined ? String(birthDate).trim() : existingData.birthDate,
    phone: phone !== undefined ? String(phone).trim() : existingData.phone,
    parentName: parentName !== undefined ? String(parentName).trim() : existingData.parentName,
    parentPhone: parentPhone !== undefined ? String(parentPhone).trim() : existingData.parentPhone,
    address: address !== undefined ? String(address).trim() : existingData.address,
    note: note !== undefined ? String(note).trim() : existingData.note,
    updatedAt: admin.firestore.FieldValue.serverTimestamp(),
    updatedBy: adminInfo.uid,
  };

  await studentRef.update(updateFields);

  await createAuditLog(
    db,
    adminInfo.uid,
    adminInfo.email || adminInfo.uid,
    'UPDATE_STUDENT',
    'students',
    id,
    existingData,
    updateFields,
    `O‘quvchi tahrirlandi: ${updatedName}`
  );

  return { success: true, id };
});

export const changeStudentStatus = functions.https.onCall(async (data, context) => {
  const adminInfo = assertAdmin(context);
  const db = admin.firestore();

  const { id, isActive } = data;
  if (!id || typeof isActive !== 'boolean') {
    throw new functions.https.HttpsError('invalid-argument', 'O‘quvchi ID va isActive ko‘rsatilishi shart.');
  }

  const studentRef = db.collection('students').doc(id);
  const studentDoc = await studentRef.get();
  if (!studentDoc.exists) {
    throw new functions.https.HttpsError('not-found', 'O‘quvchi topilmadi.');
  }

  await studentRef.update({
    isActive,
    updatedAt: admin.firestore.FieldValue.serverTimestamp(),
    updatedBy: adminInfo.uid,
  });

  await createAuditLog(
    db,
    adminInfo.uid,
    adminInfo.email || adminInfo.uid,
    'CHANGE_STUDENT_STATUS',
    'students',
    id,
    { isActive: studentDoc.data()?.isActive },
    { isActive },
    `O‘quvchi holati ${isActive ? 'faol' : 'faol emas'} qilindi`
  );

  return { success: true, id, isActive };
});
