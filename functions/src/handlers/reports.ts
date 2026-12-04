import * as functions from 'firebase-functions';
import * as admin from 'firebase-admin';
import { assertAdmin, parseTashkentDate } from '../utils/helpers';
import { DateTime } from 'luxon';

export const getDashboardReport = functions.https.onCall(async (data, context) => {
  assertAdmin(context);
  const db = admin.firestore();

  const nowTashkent = parseTashkentDate(new Date());
  const startOfDay = nowTashkent.startOf('day').toJSDate();
  const endOfDay = nowTashkent.endOf('day').toJSDate();

  const startTimestamp = admin.firestore.Timestamp.fromDate(startOfDay);
  const endTimestamp = admin.firestore.Timestamp.fromDate(endOfDay);

  // Today sessions
  const sessionsSnap = await db
    .collection('sessions')
    .where('startTime', '>=', startTimestamp)
    .where('startTime', '<=', endTimestamp)
    .get();

  let todayTotalSessions = 0;
  let todayCompletedSessions = 0;
  let todayIncome = 0;
  let todayTeacherShare = 0;
  let todayCenterShare = 0;
  const todaySessionsList: any[] = [];

  sessionsSnap.forEach((doc) => {
    const s = doc.data();
    todayTotalSessions++;
    todaySessionsList.push(s);

    if (s.status === 'COMPLETED') {
      todayCompletedSessions++;
      todayIncome += s.sessionPrice || 0;
      todayTeacherShare += s.teacherAmount || 0;
      todayCenterShare += s.centerAmount || 0;
    }
  });

  // Calculate overall student balance aggregate: total studentPayments - total COMPLETED sessionPrices
  const paymentsSnap = await db.collection('studentPayments').get();
  let totalPaymentsSum = 0;
  paymentsSnap.forEach((doc) => {
    totalPaymentsSum += doc.data().amount || 0;
  });

  const allCompletedSessionsSnap = await db.collection('sessions').where('status', '==', 'COMPLETED').get();
  let totalCompletedSessionsPriceSum = 0;
  let totalCompletedTeacherAmountSum = 0;

  allCompletedSessionsSnap.forEach((doc) => {
    const s = doc.data();
    totalCompletedSessionsPriceSum += s.sessionPrice || 0;
    totalCompletedTeacherAmountSum += s.teacherAmount || 0;
  });

  const totalStudentBalance = totalPaymentsSum - totalCompletedSessionsPriceSum;

  // Calculate overall teacher balance aggregate: total COMPLETED teacherAmount - total teacherPayments
  const teacherPaymentsSnap = await db.collection('teacherPayments').get();
  let totalTeacherPaymentsSum = 0;
  teacherPaymentsSnap.forEach((doc) => {
    totalTeacherPaymentsSum += doc.data().amount || 0;
  });

  const totalTeacherBalance = totalCompletedTeacherAmountSum - totalTeacherPaymentsSum;

  return {
    todayTotalSessions,
    todayCompletedSessions,
    todayIncome,
    todayTeacherShare,
    todayCenterShare,
    totalStudentBalance,
    totalTeacherBalance,
    todaySessionsList,
  };
});

export const getStudentReport = functions.https.onCall(async (data, context) => {
  assertAdmin(context);
  const db = admin.firestore();

  const { studentId } = data;
  if (!studentId) {
    throw new functions.https.HttpsError('invalid-argument', 'studentId kiritilishi shart.');
  }

  // Student payments
  const paymentsSnap = await db.collection('studentPayments').where('studentId', '==', studentId).get();
  let totalPaid = 0;
  const paymentsHistory: any[] = [];
  paymentsSnap.forEach((doc) => {
    const p = doc.data();
    totalPaid += p.amount || 0;
    paymentsHistory.push(p);
  });

  // Student completed sessions
  const sessionsSnap = await db.collection('sessions').where('studentId', '==', studentId).get();
  let completedSessionsCost = 0;
  let completedUnitsCount = 0;
  const sessionsHistory: any[] = [];

  sessionsSnap.forEach((doc) => {
    const s = doc.data();
    sessionsHistory.push(s);
    if (s.status === 'COMPLETED') {
      completedSessionsCost += s.sessionPrice || 0;
      completedUnitsCount += s.unitsCount || 0;
    }
  });

  // Student packages
  const packagesSnap = await db.collection('studentLessonPackages').where('studentId', '==', studentId).get();
  let packagesTotalCost = 0;
  const packagesList: any[] = [];
  packagesSnap.forEach((doc) => {
    const pkg = doc.data();
    packagesList.push(pkg);
    packagesTotalCost += pkg.totalPriceSnapshot || 0;
  });

  const studentBalance = totalPaid - completedSessionsCost;

  return {
    studentId,
    totalPaid,
    completedSessionsCost,
    completedUnitsCount,
    packagesTotalCost,
    studentBalance,
    packagesList,
    paymentsHistory,
    sessionsHistory,
  };
});

export const getTeacherReport = functions.https.onCall(async (data, context) => {
  assertAdmin(context);
  const db = admin.firestore();

  const { teacherId } = data;
  if (!teacherId) {
    throw new functions.https.HttpsError('invalid-argument', 'teacherId kiritilishi shart.');
  }

  // Teacher completed sessions
  const sessionsSnap = await db
    .collection('sessions')
    .where('teacherId', '==', teacherId)
    .where('status', '==', 'COMPLETED')
    .get();

  let completedSessionsCount = 0;
  let completedUnitsTotal = 0;
  let totalEarned = 0;
  const sessionsHistory: any[] = [];

  sessionsSnap.forEach((doc) => {
    const s = doc.data();
    completedSessionsCount++;
    completedUnitsTotal += s.unitsCount || 0;
    totalEarned += s.teacherAmount || 0;
    sessionsHistory.push(s);
  });

  // Teacher payouts received
  const paymentsSnap = await db.collection('teacherPayments').where('teacherId', '==', teacherId).get();
  let totalPaidOut = 0;
  const paymentsHistory: any[] = [];

  paymentsSnap.forEach((doc) => {
    const p = doc.data();
    totalPaidOut += p.amount || 0;
    paymentsHistory.push(p);
  });

  const teacherBalance = totalEarned - totalPaidOut;

  return {
    teacherId,
    completedSessionsCount,
    completedUnitsTotal,
    totalEarned,
    totalPaidOut,
    teacherBalance,
    sessionsHistory,
    paymentsHistory,
  };
});

export const getDailyReport = functions.https.onCall(async (data, context) => {
  assertAdmin(context);
  const db = admin.firestore();

  const { date } = data; // YYYY-MM-DD string or timestamp millis
  const dateObj = date ? parseTashkentDate(date) : parseTashkentDate(new Date());

  const startOfDay = dateObj.startOf('day').toJSDate();
  const endOfDay = dateObj.endOf('day').toJSDate();

  const startTimestamp = admin.firestore.Timestamp.fromDate(startOfDay);
  const endTimestamp = admin.firestore.Timestamp.fromDate(endOfDay);

  const sessionsSnap = await db
    .collection('sessions')
    .where('startTime', '>=', startTimestamp)
    .where('startTime', '<=', endTimestamp)
    .get();

  let totalIncome = 0;
  let totalTeacherShare = 0;
  let totalCenterShare = 0;
  let completedCount = 0;

  const sessions: any[] = [];
  sessionsSnap.forEach((doc) => {
    const s = doc.data();
    sessions.push(s);
    if (s.status === 'COMPLETED') {
      completedCount++;
      totalIncome += s.sessionPrice || 0;
      totalTeacherShare += s.teacherAmount || 0;
      totalCenterShare += s.centerAmount || 0;
    }
  });

  return {
    date: dateObj.toISODate(),
    totalSessions: sessions.length,
    completedCount,
    totalIncome,
    totalTeacherShare,
    totalCenterShare,
    sessions,
  };
});

export const getMonthlyReport = functions.https.onCall(async (data, context) => {
  assertAdmin(context);
  const db = admin.firestore();

  const { year, month } = data; // month 1-12
  const now = DateTime.now().setZone('Asia/Tashkent');
  const targetYear = year || now.year;
  const targetMonth = month || now.month;

  const startOfMonth = DateTime.fromObject({ year: targetYear, month: targetMonth, day: 1 }, { zone: 'Asia/Tashkent' }).startOf('month').toJSDate();
  const endOfMonth = DateTime.fromObject({ year: targetYear, month: targetMonth, day: 1 }, { zone: 'Asia/Tashkent' }).endOf('month').toJSDate();

  const startTimestamp = admin.firestore.Timestamp.fromDate(startOfMonth);
  const endTimestamp = admin.firestore.Timestamp.fromDate(endOfMonth);

  const sessionsSnap = await db
    .collection('sessions')
    .where('startTime', '>=', startTimestamp)
    .where('startTime', '<=', endTimestamp)
    .get();

  let totalIncome = 0;
  let totalTeacherShare = 0;
  let totalCenterShare = 0;
  let completedCount = 0;

  sessionsSnap.forEach((doc) => {
    const s = doc.data();
    if (s.status === 'COMPLETED') {
      completedCount++;
      totalIncome += s.sessionPrice || 0;
      totalTeacherShare += s.teacherAmount || 0;
      totalCenterShare += s.centerAmount || 0;
    }
  });

  return {
    year: targetYear,
    month: targetMonth,
    totalSessions: sessionsSnap.size,
    completedCount,
    totalIncome,
    totalTeacherShare,
    totalCenterShare,
  };
});
