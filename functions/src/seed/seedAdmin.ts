import * as admin from 'firebase-admin';

if (!admin.apps.length) {
  admin.initializeApp({
    projectId: process.env.FIREBASE_PROJECT_ID || 'aba-academy-prod',
  });
}

const db = admin.firestore();

export async function seedAdminUser(email = 'admin@abaacademy.uz', password = 'AdminSecurePassword123!', fullName = 'Super Admin') {
  console.log(`Creating Admin account for ${email}...`);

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

  await db.collection('users').doc(userRecord.uid).set({
    id: userRecord.uid,
    fullName,
    email,
    role: 'ADMIN',
    isActive: true,
    createdAt: admin.firestore.FieldValue.serverTimestamp(),
    updatedAt: admin.firestore.FieldValue.serverTimestamp(),
  }, { merge: true });

  console.log(`Successfully created Admin with UID: ${userRecord.uid}`);
  return userRecord;
}

if (require.main === module) {
  seedAdminUser()
    .then(() => process.exit(0))
    .catch((err) => {
      console.error('Failed to seed admin:', err);
      process.exit(1);
    });
}
