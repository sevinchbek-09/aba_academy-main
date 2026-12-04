import * as admin from 'firebase-admin';

if (!admin.apps.length) {
  admin.initializeApp({
    projectId: process.env.FIREBASE_PROJECT_ID || 'aba-academy-prod',
  });
}

const db = admin.firestore();

export async function seedDemoData() {
  console.log('Seeding demo data...');
  const now = admin.firestore.FieldValue.serverTimestamp();

  // 1. Lessons
  const lesson1Ref = db.collection('lessons').doc('lesson_logopedics');
  await lesson1Ref.set({
    id: 'lesson_logopedics',
    name: 'Logopediya',
    description: 'Nutq o‘stirish va talaffuz mashg‘ulotlari',
    unitDurationMinutes: 50,
    totalUnits: 10,
    pricePerUnit: 80000,
    totalDurationMinutes: 500,
    totalPrice: 800000,
    defaultTeacherPercentage: 50,
    isActive: true,
    createdAt: now,
    updatedAt: now,
    createdBy: 'system_seed',
    updatedBy: 'system_seed',
  });

  const lesson2Ref = db.collection('lessons').doc('lesson_psychology');
  await lesson2Ref.set({
    id: 'lesson_psychology',
    name: 'Psixologiya',
    description: 'Bolalar psixologiyasi mashg‘uloti',
    unitDurationMinutes: 45,
    totalUnits: 8,
    pricePerUnit: 100000,
    totalDurationMinutes: 360,
    totalPrice: 800000,
    defaultTeacherPercentage: 60,
    isActive: true,
    createdAt: now,
    updatedAt: now,
    createdBy: 'system_seed',
    updatedBy: 'system_seed',
  });

  // 2. Teachers
  const teacher1Ref = db.collection('teachers').doc('teacher_viktoriya');
  await teacher1Ref.set({
    id: 'teacher_viktoriya',
    fullName: 'Viktoriya Alimova',
    phone: '+998901234567',
    specialization: 'Logoped',
    note: 'Oliy ma’lumotli mutaxassis',
    isActive: true,
    createdAt: now,
    updatedAt: now,
    createdBy: 'system_seed',
    updatedBy: 'system_seed',
  });

  const teacher2Ref = db.collection('teachers').doc('teacher_makhliyo');
  await teacher2Ref.set({
    id: 'teacher_makhliyo',
    fullName: 'Maxliyo Usmonova',
    phone: '+998907654321',
    specialization: 'Psixolog',
    note: '5 yillik tajribaga ega',
    isActive: true,
    createdAt: now,
    updatedAt: now,
    createdBy: 'system_seed',
    updatedBy: 'system_seed',
  });

  // 3. Students
  const student1Ref = db.collection('students').doc('student_jasur');
  await student1Ref.set({
    id: 'student_jasur',
    fullName: 'Jasur Karimov',
    birthDate: '2018-05-12',
    phone: '+998931112233',
    parentName: 'Dilshod Karimov',
    parentPhone: '+998931112233',
    address: 'Toshkent sh., Chilonzor t.',
    note: 'Logopediya va Psixologiya darslariga qatnashadi',
    isActive: true,
    createdAt: now,
    updatedAt: now,
    createdBy: 'system_seed',
    updatedBy: 'system_seed',
  });

  // 4. Assignments
  const assign1Ref = db.collection('teacherLessonAssignments').doc('assign_logopedics_viktoriya');
  await assign1Ref.set({
    id: 'assign_logopedics_viktoriya',
    lessonId: 'lesson_logopedics',
    teacherId: 'teacher_viktoriya',
    teacherPercentage: 50,
    isActive: true,
    createdAt: now,
    updatedAt: now,
    createdBy: 'system_seed',
    updatedBy: 'system_seed',
  });

  const assign2Ref = db.collection('teacherLessonAssignments').doc('assign_psychology_makhliyo');
  await assign2Ref.set({
    id: 'assign_psychology_makhliyo',
    lessonId: 'lesson_psychology',
    teacherId: 'teacher_makhliyo',
    teacherPercentage: 60,
    isActive: true,
    createdAt: now,
    updatedAt: now,
    createdBy: 'system_seed',
    updatedBy: 'system_seed',
  });

  console.log('Demo data seeded successfully!');
}

if (require.main === module) {
  seedDemoData()
    .then(() => process.exit(0))
    .catch((err) => {
      console.error('Failed to seed demo data:', err);
      process.exit(1);
    });
}
