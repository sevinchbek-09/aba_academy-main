import * as functions from 'firebase-functions';
import * as admin from 'firebase-admin';
import { assertAdmin, createAuditLog } from '../utils/helpers';

export const addStudentPayment = functions.https.onCall(async (data, context) => {
  const adminInfo = assertAdmin(context);
  const db = admin.firestore();

  const { studentId, amount, paymentMethod = 'CASH', paymentDate, note = '' } = data;

  if (!studentId) {
    throw new functions.https.HttpsError('invalid-argument', 'O‘quvchi ID kiritilishi shart.');
  }

  const parsedAmount = Number(amount);
  if (isNaN(parsedAmount) || parsedAmount <= 0 || !Number.isInteger(parsedAmount)) {
    throw new functions.https.HttpsError('invalid-argument', 'To‘lov summasi musbat integer (so‘mda) bo‘lishi kerak.');
  }

  const validMethods = ['CASH', 'CARD', 'TRANSFER'];
  if (!validMethods.includes(paymentMethod)) {
    throw new functions.https.HttpsError('invalid-argument', 'To‘lov usuli (CASH, CARD, TRANSFER) noto‘g‘ri.');
  }

  const studentDoc = await db.collection('students').doc(studentId).get();
  if (!studentDoc.exists) {
    throw new functions.https.HttpsError('not-found', 'O‘quvchi topilmadi.');
  }

  const paymentRef = db.collection('studentPayments').doc();
  const dateTimestamp = paymentDate ? admin.firestore.Timestamp.fromDate(new Date(paymentDate)) : admin.firestore.Timestamp.now();

  const paymentData = {
    id: paymentRef.id,
    studentId,
    amount: parsedAmount,
    paymentMethod,
    paymentDate: dateTimestamp,
    note: String(note).trim(),
    createdAt: admin.firestore.FieldValue.serverTimestamp(),
    createdBy: adminInfo.uid,
  };

  await paymentRef.set(paymentData);

  await createAuditLog(
    db,
    adminInfo.uid,
    adminInfo.email || adminInfo.uid,
    'ADD_STUDENT_PAYMENT',
    'studentPayments',
    paymentRef.id,
    null,
    paymentData,
    `O‘quvchidan (${studentDoc.data()?.fullName}) ${parsedAmount} so‘m to‘lov qabul qilindi`
  );

  return { success: true, id: paymentRef.id, payment: paymentData };
});

export const addTeacherPayment = functions.https.onCall(async (data, context) => {
  const adminInfo = assertAdmin(context);
  const db = admin.firestore();

  const { teacherId, amount, paymentMethod = 'CASH', paymentDate, note = '' } = data;

  if (!teacherId) {
    throw new functions.https.HttpsError('invalid-argument', 'O‘qituvchi ID kiritilishi shart.');
  }

  const parsedAmount = Number(amount);
  if (isNaN(parsedAmount) || parsedAmount <= 0 || !Number.isInteger(parsedAmount)) {
    throw new functions.https.HttpsError('invalid-argument', 'To‘lov summasi musbat integer (so‘mda) bo‘lishi kerak.');
  }

  const validMethods = ['CASH', 'CARD', 'TRANSFER'];
  if (!validMethods.includes(paymentMethod)) {
    throw new functions.https.HttpsError('invalid-argument', 'To‘lov usuli (CASH, CARD, TRANSFER) noto‘g‘ri.');
  }

  const teacherDoc = await db.collection('teachers').doc(teacherId).get();
  if (!teacherDoc.exists) {
    throw new functions.https.HttpsError('not-found', 'O‘qituvchi topilmadi.');
  }

  const paymentRef = db.collection('teacherPayments').doc();
  const dateTimestamp = paymentDate ? admin.firestore.Timestamp.fromDate(new Date(paymentDate)) : admin.firestore.Timestamp.now();

  const paymentData = {
    id: paymentRef.id,
    teacherId,
    amount: parsedAmount,
    paymentMethod,
    paymentDate: dateTimestamp,
    note: String(note).trim(),
    createdAt: admin.firestore.FieldValue.serverTimestamp(),
    createdBy: adminInfo.uid,
  };

  await paymentRef.set(paymentData);

  await createAuditLog(
    db,
    adminInfo.uid,
    adminInfo.email || adminInfo.uid,
    'ADD_TEACHER_PAYMENT',
    'teacherPayments',
    paymentRef.id,
    null,
    paymentData,
    `O‘qituvchiga (${teacherDoc.data()?.fullName}) ${parsedAmount} so‘m to‘lov berildi`
  );

  return { success: true, id: paymentRef.id, payment: paymentData };
});
