import * as admin from 'firebase-admin';

// Initialize Firebase Admin
admin.initializeApp();

export {
  createFirstAdmin,
  setAdminClaim,
  getCurrentAdmin,
} from './handlers/auth';

export {
  createLesson,
  updateLesson,
  changeLessonStatus,
} from './handlers/lessons';

export {
  createTeacher,
  updateTeacher,
  changeTeacherStatus,
} from './handlers/teachers';

export {
  createStudent,
  updateStudent,
  changeStudentStatus,
} from './handlers/students';

export {
  assignTeacherToLesson,
  updateTeacherLessonAssignment,
  deactivateTeacherLessonAssignment,
} from './handlers/assignments';

export {
  assignLessonPackageToStudent,
  cancelStudentLessonPackage,
} from './handlers/packages';

export {
  createSession,
  updatePlannedSession,
  completeSession,
  cancelSession,
  changeSessionStatus,
} from './handlers/sessions';

export {
  addStudentPayment,
  addTeacherPayment,
} from './handlers/payments';

export {
  getDashboardReport,
  getDailyReport,
  getMonthlyReport,
  getTeacherReport,
  getStudentReport,
} from './handlers/reports';
