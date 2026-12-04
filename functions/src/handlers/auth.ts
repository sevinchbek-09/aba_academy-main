import * as functions from 'firebase-functions';
import * as admin from 'firebase-admin';
import { assertAdmin, createAuditLog } from '../utils/helpers';

export const createFirstAdmin = functions.https.onCall(async (data, context) => {
  const db = admin.firestore();
  const usersSnap = await db.collection('users').where('role', '==', 'ADMIN').limit(1).get();

  // If admins already exist, enforce auth & admin checks
  if (!usersSnap.empty) {
    assertAdmin(context);
  }

  const { email, password, fullName } = data;
  if (!email || !password || !fullName) {
    throw new functions.https.HttpsError('invalid-argument', 'Email, parol va ism-sharif kiritilishi shart.');
  }

  let userRecord;
  try {
    userRecord = await admin.auth().getUserByEmail(email);
  } catch (e) {
    userRecord = await admin.auth().createUser({
      email,
      password,
      displayName: fullName,
    });
  }

  await admin.auth().setCustomUserClaims(userRecord.uid, { admin: true });

  const userDocRef = db.collection('users').doc(userRecord.uid);
  const now = admin.firestore.FieldValue.serverTimestamp();
  const userData = {
    id: userRecord.uid,
    fullName,
    email,
    role: 'ADMIN',
    isActive: true,
    createdAt: now,
    updatedAt: now,
  };

  await userDocRef.set(userData, { merge: true });

  await createAuditLog(
    db,
    context.auth?.uid || userRecord.uid,
    context.auth?.token.email || fullName,
    'CREATE_FIRST_ADMIN',
    'users',
    userRecord.uid,
    null,
    userData,
    'Ilk Admin foydalanuvchisi yaratildi'
  );

  return { success: true, uid: userRecord.uid, email: userRecord.email };
});

export const setAdminClaim = functions.https.onCall(async (data, context) => {
  const adminInfo = assertAdmin(context);
  const db = admin.firestore();

  const { targetUid, isAdmin: makeAdmin } = data;
  if (!targetUid || typeof makeAdmin !== 'boolean') {
    throw new functions.https.HttpsError('invalid-argument', 'targetUid va isAdmin mantiqiy qiymat bo‘lishi shart.');
  }

  await admin.auth().setCustomUserClaims(targetUid, { admin: makeAdmin });

  await db.collection('users').doc(targetUid).update({
    role: makeAdmin ? 'ADMIN' : 'USER',
    updatedAt: admin.firestore.FieldValue.serverTimestamp(),
  });

  await createAuditLog(
    db,
    adminInfo.uid,
    adminInfo.email || adminInfo.uid,
    'SET_ADMIN_CLAIM',
    'users',
    targetUid,
    null,
    { isAdmin: makeAdmin },
    `Admin huquqi ${makeAdmin ? 'berildi' : 'olib tashlandi'}`
  );

  return { success: true, uid: targetUid, isAdmin: makeAdmin };
});

export const getCurrentAdmin = functions.https.onCall(async (data, context) => {
  const adminInfo = assertAdmin(context);
  const db = admin.firestore();

  const userDoc = await db.collection('users').doc(adminInfo.uid).get();
  if (!userDoc.exists) {
    throw new functions.https.HttpsError('not-found', 'Foydalanuvchi profili topilmadi.');
  }

  return { id: userDoc.id, ...userDoc.data() };
});
