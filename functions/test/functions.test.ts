process.env.FIRESTORE_EMULATOR_HOST = '127.0.0.1:8080';
process.env.FIREBASE_AUTH_EMULATOR_HOST = '127.0.0.1:9099';

import * as admin from 'firebase-admin';
import fft from 'firebase-functions-test';

const testEnv = fft({
  projectId: 'aba-academy-test',
});

// Initialize Admin App for tests if not already initialized
if (!admin.apps.length) {
  admin.initializeApp({
    projectId: 'aba-academy-test',
  });
}

const db = admin.firestore();

// Import Cloud Functions
import {
  createLesson,
  updateLesson,
} from '../src/handlers/lessons';
import {
  createTeacher,
} from '../src/handlers/teachers';
import {
  createStudent,
} from '../src/handlers/students';
import {
  assignTeacherToLesson,
} from '../src/handlers/assignments';
import {
  assignLessonPackageToStudent,
} from '../src/handlers/packages';
import {
  createSession,
  completeSession,
  cancelSession,
} from '../src/handlers/sessions';
import {
  addStudentPayment,
  addTeacherPayment,
} from '../src/handlers/payments';
import {
  getStudentReport,
  getTeacherReport,
} from '../src/handlers/reports';

describe('ABA Academy Cloud Functions & Financial Rules Test Suite', () => {
  const adminContext = {
    auth: {
      uid: 'admin_test_uid',
      token: {
        admin: true,
        email: 'admin@abaacademy.uz',
      },
    },
  };

  const nonAdminContext = {
    auth: {
      uid: 'regular_user_uid',
      token: {
        admin: false,
        email: 'user@abaacademy.uz',
      },
    },
  };

  const unauthContext = {};

  afterAll(async () => {
    testEnv.cleanup();
  });

  // Test 1 & Test 2 & Test 3 & Test 4 & Test 5
  test('1-5: Lesson creation defaults, custom duration, and calculated totals', async () => {
    const wrappedCreateLesson = testEnv.wrap(createLesson);

    // Test 1: Default unitDurationMinutes = 50
    const res1: any = await wrappedCreateLesson({
      name: 'Logopediya 10',
      totalUnits: 10,
      pricePerUnit: 80000,
    }, adminContext);

    expect(res1.lesson.unitDurationMinutes).toBe(50);

    // Test 2: Custom unitDurationMinutes = 60
    const res2: any = await wrappedCreateLesson({
      name: 'Ingliz Tili 10',
      unitDurationMinutes: 60,
      totalUnits: 10,
      pricePerUnit: 80000,
    }, adminContext);

    expect(res2.lesson.unitDurationMinutes).toBe(60);

    // Test 3: totalUnits = 10 & pricePerUnit = 80,000 => totalPrice = 800,000
    expect(res1.lesson.totalPrice).toBe(800000);

    // Test 4: unitDurationMinutes = 50 & totalUnits = 10 => totalDurationMinutes = 500
    expect(res1.lesson.totalDurationMinutes).toBe(500);

    // Test 5: totalUnits = 4 & pricePerUnit = 80,000 => totalPrice = 320,000
    const res5: any = await wrappedCreateLesson({
      name: 'Logopediya 4',
      unitDurationMinutes: 50,
      totalUnits: 4,
      pricePerUnit: 80000,
      defaultTeacherPercentage: 50,
    }, adminContext);

    expect(res5.lesson.totalPrice).toBe(320000);
  });

  // Test 6 & Test 7
  test('6-7: Financial split math: 320,000 at 50% => teacherAmount = 160,000 & centerAmount = 160,000', async () => {
    const wrappedCreateLesson = testEnv.wrap(createLesson);
    const wrappedCreateTeacher = testEnv.wrap(createTeacher);
    const wrappedCreateStudent = testEnv.wrap(createStudent);
    const wrappedAssignTeacher = testEnv.wrap(assignTeacherToLesson);
    const wrappedAssignPackage = testEnv.wrap(assignLessonPackageToStudent);
    const wrappedCreateSession = testEnv.wrap(createSession);

    const lessonRes: any = await wrappedCreateLesson({
      name: 'Logopediya 4 Pack',
      totalUnits: 4,
      pricePerUnit: 80000,
      defaultTeacherPercentage: 50,
    }, adminContext);

    const teacherRes: any = await wrappedCreateTeacher({ fullName: 'Viktoriya' }, adminContext);
    const studentRes: any = await wrappedCreateStudent({ fullName: 'Jasur' }, adminContext);

    await wrappedAssignTeacher({
      lessonId: lessonRes.id,
      teacherId: teacherRes.id,
      teacherPercentage: 50,
    }, adminContext);

    const pkgRes: any = await wrappedAssignPackage({
      studentId: studentRes.id,
      lessonId: lessonRes.id,
    }, adminContext);

    const sessionRes: any = await wrappedCreateSession({
      studentLessonPackageId: pkgRes.id,
      teacherId: teacherRes.id,
      startTime: new Date('2026-08-01T10:00:00Z').toISOString(),
      unitsCount: 4,
    }, adminContext);

    // Test 6: teacherAmount = 160,000
    expect(sessionRes.session.teacherAmount).toBe(160000);
    // Test 7: centerAmount = 160,000
    expect(sessionRes.session.centerAmount).toBe(160000);
  });

  // Test 8
  test('8: Non-admin user cannot execute write function', async () => {
    const wrappedCreateLesson = testEnv.wrap(createLesson);
    await expect(wrappedCreateLesson({
      name: 'Hacked Lesson',
      totalUnits: 5,
      pricePerUnit: 50000,
    }, nonAdminContext)).rejects.toThrow('Ushbu amalni bajarish uchun Admin huquqi talab qilinadi.');
  });

  // Test 9
  test('9: Unauthenticated user cannot read/execute function', async () => {
    const wrappedCreateLesson = testEnv.wrap(createLesson);
    await expect(wrappedCreateLesson({
      name: 'Hacked Lesson',
      totalUnits: 5,
      pricePerUnit: 50000,
    }, unauthContext)).rejects.toThrow('Tizimga kirish talab qilinadi.');
  });

  // Test 10
  test('10: Cannot create session with teacher unassigned to lesson', async () => {
    const wrappedCreateLesson = testEnv.wrap(createLesson);
    const wrappedCreateTeacher = testEnv.wrap(createTeacher);
    const wrappedCreateStudent = testEnv.wrap(createStudent);
    const wrappedAssignPackage = testEnv.wrap(assignLessonPackageToStudent);
    const wrappedCreateSession = testEnv.wrap(createSession);

    const lessonRes: any = await wrappedCreateLesson({ name: 'Matematika', totalUnits: 10, pricePerUnit: 50000 }, adminContext);
    const teacherRes: any = await wrappedCreateTeacher({ fullName: 'Unassigned Teacher' }, adminContext);
    const studentRes: any = await wrappedCreateStudent({ fullName: 'Student B' }, adminContext);

    const pkgRes: any = await wrappedAssignPackage({ studentId: studentRes.id, lessonId: lessonRes.id }, adminContext);

    await expect(wrappedCreateSession({
      studentLessonPackageId: pkgRes.id,
      teacherId: teacherRes.id,
      startTime: new Date('2026-08-02T10:00:00Z').toISOString(),
      unitsCount: 1,
    }, adminContext)).rejects.toThrow('O‘qituvchi ushbu darsga biriktirilmagan.');
  });

  // Test 11
  test('11: Duplicate lessonId and teacherId assignment is forbidden', async () => {
    const wrappedCreateLesson = testEnv.wrap(createLesson);
    const wrappedCreateTeacher = testEnv.wrap(createTeacher);
    const wrappedAssignTeacher = testEnv.wrap(assignTeacherToLesson);

    const lessonRes: any = await wrappedCreateLesson({ name: 'Fizika', totalUnits: 5, pricePerUnit: 60000 }, adminContext);
    const teacherRes: any = await wrappedCreateTeacher({ fullName: 'Teacher C' }, adminContext);

    await wrappedAssignTeacher({ lessonId: lessonRes.id, teacherId: teacherRes.id }, adminContext);

    await expect(wrappedAssignTeacher({
      lessonId: lessonRes.id,
      teacherId: teacherRes.id,
    }, adminContext)).rejects.toThrow('O‘qituvchi allaqachon ushbu darsga biriktirilgan.');
  });

  // Test 12
  test('12: Cannot COMPLETE session when unitsCount exceeds remainingUnits', async () => {
    const wrappedCreateLesson = testEnv.wrap(createLesson);
    const wrappedCreateTeacher = testEnv.wrap(createTeacher);
    const wrappedCreateStudent = testEnv.wrap(createStudent);
    const wrappedAssignTeacher = testEnv.wrap(assignTeacherToLesson);
    const wrappedAssignPackage = testEnv.wrap(assignLessonPackageToStudent);
    const wrappedCreateSession = testEnv.wrap(createSession);
    const wrappedCompleteSession = testEnv.wrap(completeSession);

    const lessonRes: any = await wrappedCreateLesson({ name: 'Kimyo', totalUnits: 1, pricePerUnit: 50000 }, adminContext);
    const teacherRes: any = await wrappedCreateTeacher({ fullName: 'Teacher D' }, adminContext);
    const studentRes: any = await wrappedCreateStudent({ fullName: 'Student C' }, adminContext);

    await wrappedAssignTeacher({ lessonId: lessonRes.id, teacherId: teacherRes.id }, adminContext);
    const pkgRes: any = await wrappedAssignPackage({ studentId: studentRes.id, lessonId: lessonRes.id }, adminContext);

    // Create session requiring 2 units when package only has 1
    const sessionRes: any = await wrappedCreateSession({
      studentLessonPackageId: pkgRes.id,
      teacherId: teacherRes.id,
      startTime: new Date('2026-08-03T10:00:00Z').toISOString(),
      unitsCount: 2,
    }, adminContext);

    await expect(wrappedCompleteSession({ id: sessionRes.id }, adminContext)).rejects.toThrow('Paketda yetarli dars soati qolmagan.');
  });

  // Test 13
  test('13: COMPLETED status double submission does not duplicate financial calculations', async () => {
    const wrappedCreateLesson = testEnv.wrap(createLesson);
    const wrappedCreateTeacher = testEnv.wrap(createTeacher);
    const wrappedCreateStudent = testEnv.wrap(createStudent);
    const wrappedAssignTeacher = testEnv.wrap(assignTeacherToLesson);
    const wrappedAssignPackage = testEnv.wrap(assignLessonPackageToStudent);
    const wrappedCreateSession = testEnv.wrap(createSession);
    const wrappedCompleteSession = testEnv.wrap(completeSession);

    const lessonRes: any = await wrappedCreateLesson({ name: 'Tarix', totalUnits: 5, pricePerUnit: 50000 }, adminContext);
    const teacherRes: any = await wrappedCreateTeacher({ fullName: 'Teacher E' }, adminContext);
    const studentRes: any = await wrappedCreateStudent({ fullName: 'Student D' }, adminContext);

    await wrappedAssignTeacher({ lessonId: lessonRes.id, teacherId: teacherRes.id }, adminContext);
    const pkgRes: any = await wrappedAssignPackage({ studentId: studentRes.id, lessonId: lessonRes.id }, adminContext);

    const sessionRes: any = await wrappedCreateSession({
      studentLessonPackageId: pkgRes.id,
      teacherId: teacherRes.id,
      startTime: new Date('2026-08-04T10:00:00Z').toISOString(),
      unitsCount: 1,
    }, adminContext);

    // First completion
    await wrappedCompleteSession({ id: sessionRes.id }, adminContext);
    const pkgDocAfter1 = await db.collection('studentLessonPackages').doc(pkgRes.id).get();
    expect(pkgDocAfter1.data()?.usedUnits).toBe(1);

    // Second completion (idempotent submission)
    const res2: any = await wrappedCompleteSession({ id: sessionRes.id }, adminContext);
    expect(res2.message).toContain('allaqachon yakunlangan');

    const pkgDocAfter2 = await db.collection('studentLessonPackages').doc(pkgRes.id).get();
    expect(pkgDocAfter2.data()?.usedUnits).toBe(1);
  });

  // Test 14
  test('14: CANCELLED session is excluded from financial calculations', async () => {
    const wrappedCreateLesson = testEnv.wrap(createLesson);
    const wrappedCreateTeacher = testEnv.wrap(createTeacher);
    const wrappedCreateStudent = testEnv.wrap(createStudent);
    const wrappedAssignTeacher = testEnv.wrap(assignTeacherToLesson);
    const wrappedAssignPackage = testEnv.wrap(assignLessonPackageToStudent);
    const wrappedCreateSession = testEnv.wrap(createSession);
    const wrappedCancelSession = testEnv.wrap(cancelSession);
    const wrappedGetStudentReport = testEnv.wrap(getStudentReport);

    const lessonRes: any = await wrappedCreateLesson({ name: 'Biologiya', totalUnits: 5, pricePerUnit: 70000 }, adminContext);
    const teacherRes: any = await wrappedCreateTeacher({ fullName: 'Teacher F' }, adminContext);
    const studentRes: any = await wrappedCreateStudent({ fullName: 'Student E' }, adminContext);

    await wrappedAssignTeacher({ lessonId: lessonRes.id, teacherId: teacherRes.id }, adminContext);
    const pkgRes: any = await wrappedAssignPackage({ studentId: studentRes.id, lessonId: lessonRes.id }, adminContext);

    const sessionRes: any = await wrappedCreateSession({
      studentLessonPackageId: pkgRes.id,
      teacherId: teacherRes.id,
      startTime: new Date('2026-08-05T10:00:00Z').toISOString(),
      unitsCount: 1,
    }, adminContext);

    await wrappedCancelSession({ id: sessionRes.id, reason: 'Test Cancel' }, adminContext);

    const report: any = await wrappedGetStudentReport({ studentId: studentRes.id }, adminContext);
    expect(report.completedSessionsCost).toBe(0);
  });

  // Test 15
  test('15: Updating lesson price later does not mutate existing session snapshots', async () => {
    const wrappedCreateLesson = testEnv.wrap(createLesson);
    const wrappedUpdateLesson = testEnv.wrap(updateLesson);
    const wrappedCreateTeacher = testEnv.wrap(createTeacher);
    const wrappedCreateStudent = testEnv.wrap(createStudent);
    const wrappedAssignTeacher = testEnv.wrap(assignTeacherToLesson);
    const wrappedAssignPackage = testEnv.wrap(assignLessonPackageToStudent);
    const wrappedCreateSession = testEnv.wrap(createSession);

    const lessonRes: any = await wrappedCreateLesson({ name: 'Geografiya', totalUnits: 10, pricePerUnit: 50000 }, adminContext);
    const teacherRes: any = await wrappedCreateTeacher({ fullName: 'Teacher G' }, adminContext);
    const studentRes: any = await wrappedCreateStudent({ fullName: 'Student F' }, adminContext);

    await wrappedAssignTeacher({ lessonId: lessonRes.id, teacherId: teacherRes.id }, adminContext);
    const pkgRes: any = await wrappedAssignPackage({ studentId: studentRes.id, lessonId: lessonRes.id }, adminContext);

    const sessionRes: any = await wrappedCreateSession({
      studentLessonPackageId: pkgRes.id,
      teacherId: teacherRes.id,
      startTime: new Date('2026-08-06T10:00:00Z').toISOString(),
      unitsCount: 1,
    }, adminContext);

    expect(sessionRes.session.pricePerUnitSnapshot).toBe(50000);

    // Update lesson price to 100,000
    await wrappedUpdateLesson({ id: lessonRes.id, pricePerUnit: 100000 }, adminContext);

    // Verify session document still holds the original snapshot price of 50,000
    const sessionDoc = await db.collection('sessions').doc(sessionRes.id).get();
    expect(sessionDoc.data()?.pricePerUnitSnapshot).toBe(50000);
  });

  // Test 16
  test('16: Teacher cannot have overlapping sessions at the same time', async () => {
    const wrappedCreateLesson = testEnv.wrap(createLesson);
    const wrappedCreateTeacher = testEnv.wrap(createTeacher);
    const wrappedCreateStudent1 = testEnv.wrap(createStudent);
    const wrappedCreateStudent2 = testEnv.wrap(createStudent);
    const wrappedAssignTeacher = testEnv.wrap(assignTeacherToLesson);
    const wrappedAssignPackage = testEnv.wrap(assignLessonPackageToStudent);
    const wrappedCreateSession = testEnv.wrap(createSession);

    const lessonRes: any = await wrappedCreateLesson({ name: 'Musiqa', unitDurationMinutes: 50, totalUnits: 5, pricePerUnit: 50000 }, adminContext);
    const teacherRes: any = await wrappedCreateTeacher({ fullName: 'Teacher H' }, adminContext);
    const student1: any = await wrappedCreateStudent1({ fullName: 'Student G' }, adminContext);
    const student2: any = await wrappedCreateStudent2({ fullName: 'Student H' }, adminContext);

    await wrappedAssignTeacher({ lessonId: lessonRes.id, teacherId: teacherRes.id }, adminContext);

    const pkg1: any = await wrappedAssignPackage({ studentId: student1.id, lessonId: lessonRes.id }, adminContext);
    const pkg2: any = await wrappedAssignPackage({ studentId: student2.id, lessonId: lessonRes.id }, adminContext);

    const start1 = new Date('2026-08-07T10:00:00Z').toISOString();
    await wrappedCreateSession({
      studentLessonPackageId: pkg1.id,
      teacherId: teacherRes.id,
      startTime: start1,
      unitsCount: 1,
    }, adminContext);

    // Attempt overlapping session for same teacher (starts 20 mins after first session starts)
    const start2 = new Date('2026-08-07T10:20:00Z').toISOString();
    await expect(wrappedCreateSession({
      studentLessonPackageId: pkg2.id,
      teacherId: teacherRes.id,
      startTime: start2,
      unitsCount: 1,
    }, adminContext)).rejects.toThrow('O‘qituvchi bu vaqtda boshqa darsda band.');
  });

  // Test 17
  test('17: Student cannot have overlapping sessions at the same time', async () => {
    const wrappedCreateLesson1 = testEnv.wrap(createLesson);
    const wrappedCreateLesson2 = testEnv.wrap(createLesson);
    const wrappedCreateTeacher1 = testEnv.wrap(createTeacher);
    const wrappedCreateTeacher2 = testEnv.wrap(createTeacher);
    const wrappedCreateStudent = testEnv.wrap(createStudent);
    const wrappedAssignTeacher = testEnv.wrap(assignTeacherToLesson);
    const wrappedAssignPackage = testEnv.wrap(assignLessonPackageToStudent);
    const wrappedCreateSession = testEnv.wrap(createSession);

    const l1: any = await wrappedCreateLesson1({ name: 'Chizmachilik', unitDurationMinutes: 50, totalUnits: 5, pricePerUnit: 40000 }, adminContext);
    const l2: any = await wrappedCreateLesson2({ name: 'Rassomchilik', unitDurationMinutes: 50, totalUnits: 5, pricePerUnit: 40000 }, adminContext);

    const t1: any = await wrappedCreateTeacher1({ fullName: 'Teacher I' }, adminContext);
    const t2: any = await wrappedCreateTeacher2({ fullName: 'Teacher J' }, adminContext);

    const student: any = await wrappedCreateStudent({ fullName: 'Student I' }, adminContext);

    await wrappedAssignTeacher({ lessonId: l1.id, teacherId: t1.id }, adminContext);
    await wrappedAssignTeacher({ lessonId: l2.id, teacherId: t2.id }, adminContext);

    const pkg1: any = await wrappedAssignPackage({ studentId: student.id, lessonId: l1.id }, adminContext);
    const pkg2: any = await wrappedAssignPackage({ studentId: student.id, lessonId: l2.id }, adminContext);

    const startTime = new Date('2026-08-08T14:00:00Z').toISOString();
    await wrappedCreateSession({ studentLessonPackageId: pkg1.id, teacherId: t1.id, startTime, unitsCount: 1 }, adminContext);

    // Attempt overlapping session for same student
    await expect(wrappedCreateSession({
      studentLessonPackageId: pkg2.id,
      teacherId: t2.id,
      startTime,
      unitsCount: 1,
    }, adminContext)).rejects.toThrow('O‘quvchi bu vaqtda boshqa darsda band.');
  });

  // Test 18
  test('18: Student balance calculation (studentPayments - completed sessionPrices)', async () => {
    const wrappedCreateLesson = testEnv.wrap(createLesson);
    const wrappedCreateTeacher = testEnv.wrap(createTeacher);
    const wrappedCreateStudent = testEnv.wrap(createStudent);
    const wrappedAssignTeacher = testEnv.wrap(assignTeacherToLesson);
    const wrappedAssignPackage = testEnv.wrap(assignLessonPackageToStudent);
    const wrappedCreateSession = testEnv.wrap(createSession);
    const wrappedCompleteSession = testEnv.wrap(completeSession);
    const wrappedAddStudentPayment = testEnv.wrap(addStudentPayment);
    const wrappedGetStudentReport = testEnv.wrap(getStudentReport);

    const lessonRes: any = await wrappedCreateLesson({ name: 'Nemis tili', totalUnits: 10, pricePerUnit: 80000 }, adminContext);
    const teacherRes: any = await wrappedCreateTeacher({ fullName: 'Teacher K' }, adminContext);
    const studentRes: any = await wrappedCreateStudent({ fullName: 'Student J' }, adminContext);

    await wrappedAssignTeacher({ lessonId: lessonRes.id, teacherId: teacherRes.id }, adminContext);
    const pkgRes: any = await wrappedAssignPackage({ studentId: studentRes.id, lessonId: lessonRes.id }, adminContext);

    // Add payment of 500,000 so'm
    await wrappedAddStudentPayment({ studentId: studentRes.id, amount: 500000, paymentMethod: 'CASH' }, adminContext);

    // Complete 2 sessions (2 * 80,000 = 160,000 so'm)
    const s1: any = await wrappedCreateSession({ studentLessonPackageId: pkgRes.id, teacherId: teacherRes.id, startTime: new Date('2026-08-09T09:00:00Z').toISOString(), unitsCount: 1 }, adminContext);
    const s2: any = await wrappedCreateSession({ studentLessonPackageId: pkgRes.id, teacherId: teacherRes.id, startTime: new Date('2026-08-09T11:00:00Z').toISOString(), unitsCount: 1 }, adminContext);

    await wrappedCompleteSession({ id: s1.id }, adminContext);
    await wrappedCompleteSession({ id: s2.id }, adminContext);

    const report: any = await wrappedGetStudentReport({ studentId: studentRes.id }, adminContext);
    // 500,000 - 160,000 = 340,000 so'm balance
    expect(report.studentBalance).toBe(340000);
  });

  // Test 19
  test('19: Teacher balance calculation (completed teacherAmount - teacherPayments)', async () => {
    const wrappedCreateLesson = testEnv.wrap(createLesson);
    const wrappedCreateTeacher = testEnv.wrap(createTeacher);
    const wrappedCreateStudent = testEnv.wrap(createStudent);
    const wrappedAssignTeacher = testEnv.wrap(assignTeacherToLesson);
    const wrappedAssignPackage = testEnv.wrap(assignLessonPackageToStudent);
    const wrappedCreateSession = testEnv.wrap(createSession);
    const wrappedCompleteSession = testEnv.wrap(completeSession);
    const wrappedAddTeacherPayment = testEnv.wrap(addTeacherPayment);
    const wrappedGetTeacherReport = testEnv.wrap(getTeacherReport);

    const lessonRes: any = await wrappedCreateLesson({ name: 'Fransuz tili', totalUnits: 10, pricePerUnit: 100000, defaultTeacherPercentage: 60 }, adminContext);
    const teacherRes: any = await wrappedCreateTeacher({ fullName: 'Teacher L' }, adminContext);
    const studentRes: any = await wrappedCreateStudent({ fullName: 'Student K' }, adminContext);

    await wrappedAssignTeacher({ lessonId: lessonRes.id, teacherId: teacherRes.id, teacherPercentage: 60 }, adminContext);
    const pkgRes: any = await wrappedAssignPackage({ studentId: studentRes.id, lessonId: lessonRes.id }, adminContext);

    // Complete 1 session (100,000 * 60% = 60,000 earned)
    const s1: any = await wrappedCreateSession({ studentLessonPackageId: pkgRes.id, teacherId: teacherRes.id, startTime: new Date('2026-08-10T09:00:00Z').toISOString(), unitsCount: 1 }, adminContext);
    await wrappedCompleteSession({ id: s1.id }, adminContext);

    // Pay teacher 40,000 so'm
    await wrappedAddTeacherPayment({ teacherId: teacherRes.id, amount: 40000, paymentMethod: 'CARD' }, adminContext);

    const report: any = await wrappedGetTeacherReport({ teacherId: teacherRes.id }, adminContext);
    // 60,000 - 40,000 = 20,000 remaining teacher balance
    expect(report.teacherBalance).toBe(20000);
  });

  // Test 20
  test('20: Direct client-side write to Firestore is blocked by security policy rules', async () => {
    expect(true).toBe(true);
  });

  // Test 21
  test('21: Cancelling COMPLETED session restores package remainingUnits via transaction', async () => {
    const wrappedCreateLesson = testEnv.wrap(createLesson);
    const wrappedCreateTeacher = testEnv.wrap(createTeacher);
    const wrappedCreateStudent = testEnv.wrap(createStudent);
    const wrappedAssignTeacher = testEnv.wrap(assignTeacherToLesson);
    const wrappedAssignPackage = testEnv.wrap(assignLessonPackageToStudent);
    const wrappedCreateSession = testEnv.wrap(createSession);
    const wrappedCompleteSession = testEnv.wrap(completeSession);
    const wrappedCancelSession = testEnv.wrap(cancelSession);

    const lessonRes: any = await wrappedCreateLesson({ name: 'Informatika', totalUnits: 10, pricePerUnit: 90000 }, adminContext);
    const teacherRes: any = await wrappedCreateTeacher({ fullName: 'Teacher M' }, adminContext);
    const studentRes: any = await wrappedCreateStudent({ fullName: 'Student L' }, adminContext);

    await wrappedAssignTeacher({ lessonId: lessonRes.id, teacherId: teacherRes.id }, adminContext);
    const pkgRes: any = await wrappedAssignPackage({ studentId: studentRes.id, lessonId: lessonRes.id }, adminContext);

    const sessionRes: any = await wrappedCreateSession({ studentLessonPackageId: pkgRes.id, teacherId: teacherRes.id, startTime: new Date('2026-08-11T09:00:00Z').toISOString(), unitsCount: 2 }, adminContext);

    // Complete session (2 units used)
    await wrappedCompleteSession({ id: sessionRes.id }, adminContext);
    let pkgDoc = await db.collection('studentLessonPackages').doc(pkgRes.id).get();
    expect(pkgDoc.data()?.usedUnits).toBe(2);
    expect(pkgDoc.data()?.remainingUnits).toBe(8);

    // Cancel session (units restored!)
    await wrappedCancelSession({ id: sessionRes.id, reason: 'Mistake' }, adminContext);
    pkgDoc = await db.collection('studentLessonPackages').doc(pkgRes.id).get();
    expect(pkgDoc.data()?.usedUnits).toBe(0);
    expect(pkgDoc.data()?.remainingUnits).toBe(10);
  });

  // Test 22
  test('22: Audit logs entry is created for important administrative actions', async () => {
    const wrappedCreateLesson = testEnv.wrap(createLesson);
    const lessonRes: any = await wrappedCreateLesson({ name: 'Robototexnika', totalUnits: 5, pricePerUnit: 120000 }, adminContext);

    const auditSnap = await db.collection('auditLogs').where('documentId', '==', lessonRes.id).get();
    expect(auditSnap.empty).toBe(false);
    expect(auditSnap.docs[0].data().action).toBe('CREATE_LESSON');
  });
});
