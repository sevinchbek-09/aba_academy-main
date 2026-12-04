import * as functions from 'firebase-functions';
import * as admin from 'firebase-admin';
import { DateTime } from 'luxon';

export const TIMEZONE = 'Asia/Tashkent';

export function assertAdmin(context: functions.https.CallableContext): { uid: string; email?: string } {
  if (!context.auth) {
    throw new functions.https.HttpsError(
      'unauthenticated',
      'Tizimga kirish talab qilinadi.'
    );
  }
  if (context.auth.token.admin !== true) {
    throw new functions.https.HttpsError(
      'permission-denied',
      'Ushbu amalni bajarish uchun Admin huquqi talab qilinadi.'
    );
  }
  return {
    uid: context.auth.uid,
    email: context.auth.token.email,
  };
}

export async function createAuditLog(
  db: admin.firestore.Firestore,
  adminId: string,
  adminName: string,
  action: string,
  collectionName: string,
  documentId: string,
  oldData: any = null,
  newData: any = null,
  reason: string = ''
): Promise<void> {
  const logRef = db.collection('auditLogs').doc();
  await logRef.set({
    id: logRef.id,
    adminId,
    adminName: adminName || adminId,
    action,
    collectionName,
    documentId,
    oldData: oldData ? JSON.parse(JSON.stringify(oldData)) : null,
    newData: newData ? JSON.parse(JSON.stringify(newData)) : null,
    reason,
    createdAt: admin.firestore.FieldValue.serverTimestamp(),
  });
}

export function checkTimeOverlap(
  startA: Date | admin.firestore.Timestamp,
  endA: Date | admin.firestore.Timestamp,
  startB: Date | admin.firestore.Timestamp,
  endB: Date | admin.firestore.Timestamp
): boolean {
  const dateStartA = startA instanceof admin.firestore.Timestamp ? startA.toDate() : new Date(startA);
  const dateEndA = endA instanceof admin.firestore.Timestamp ? endA.toDate() : new Date(endA);
  const dateStartB = startB instanceof admin.firestore.Timestamp ? startB.toDate() : new Date(startB);
  const dateEndB = endB instanceof admin.firestore.Timestamp ? endB.toDate() : new Date(endB);

  return dateStartA < dateEndB && dateEndA > dateStartB;
}

export function parseTashkentDate(isoOrMillis: string | number | Date): DateTime {
  if (typeof isoOrMillis === 'number') {
    return DateTime.fromMillis(isoOrMillis, { zone: TIMEZONE });
  }
  if (typeof isoOrMillis === 'string') {
    return DateTime.fromISO(isoOrMillis, { zone: TIMEZONE });
  }
  return DateTime.fromJSDate(isoOrMillis, { zone: TIMEZONE });
}

export function calculateFinancials(sessionPrice: number, teacherPercentage: number): { teacherAmount: number; centerAmount: number } {
  const teacherAmount = Math.round((sessionPrice * teacherPercentage) / 100);
  const centerAmount = sessionPrice - teacherAmount; // Yaxlitlashdan keyin qolgan summa markazda qoladi
  return { teacherAmount, centerAmount };
}
