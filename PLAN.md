# ABA Academy - Flutter + Direct Firestore Admin Boshqaruv Tizimi Rejasi (PLAN.md)

## 1. REPOSITORY TAHLILI
- **Frontend Stack**: Flutter (Android + Web), Material 3, Riverpod, GoRouter, `intl`, `connectivity_plus`, `google_fonts`.
- **Backend & Database**: Firebase Authentication (Email/Password), Cloud Firestore (Direct Repository Pattern).
- **Muhim Qoidalar**:
  - Hozircha **Cloud Functions ISHLATILMAYDI**.
  - **Lokal database** (SQLite, Hive, Isar, SharedPreferences) ishlatilmaydi.
  - Firestore offline persistence **o'chiriladi** (`persistenceEnabled: false`).
  - Internet uzilganda connectivity listener orqali barcha yozish/tahrirlash amallari taqiqlanadi va *"Internet bilan aloqa mavjud emas. Qayta urinib ko‘ring."* xabari chiqariladi.
  - Barcha moliyaviy qiymatlar **integer (butun so'm)** shaklida saqlanadi.

---

## 2. TAKLIF QILINADIGAN ARXITEKTURA

Tizim modulli **Feature-based Clean Architecture** tamoyiliga asoslanadi:

```
lib/
  core/
    constants/
    errors/
    extensions/
    formatters/
    network/          # Connectivity check service (connectivity_plus)
    services/         # Pure calculations (Lesson, Session, Balance, Report, Audit)
    theme/
    utils/
  config/
  routes/
  shared/
  features/
    auth/             # SplashPage, LoginPage, Admin validation
    dashboard/        # DashboardPage (Quick stats, daily schedule)
    lessons/          # LessonsPage, LessonFormPage
    teachers/         # TeachersPage, TeacherDetailsPage
    students/         # StudentsPage, StudentDetailsPage
    teacher_assignments/ # TeacherLessonAssignmentPage
    student_packages/ # StudentLessonPackagePage
    sessions/         # SessionsPage, SessionFormPage (Transactions for Complete/Cancel)
    student_payments/ # StudentPaymentsPage
    teacher_payments/ # TeacherPaymentsPage
    reports/          # ReportsPage (Daily, Weekly, Monthly, Teacher, Student, Center Share)
    audit_logs/       # AuditLogService & history
```

### Future-Proof Design (Cloud Functions migration):
Biznes-mantiq UI va Riverpod provider-laridan to'liqligicha ajratilgan:
1. Interface Repositories (`LessonRepository`, `SessionRepository`, `PaymentRepository`, ...)
2. Implementations (`FirestoreLessonRepository`, `FirestoreSessionRepository`, ...)
3. Services (`LessonCalculationService`, `SessionCompletionService`, `StudentBalanceService`, ...)

Kelajakda Cloud Functions yoqilganda faqat Repository implementation-lari `FunctionsSessionRepository` ga almashtiriladi; UI va Riverpod provider-lar o'zgarmasdan qoladi.

---

## 3. FIRESTORE MA'LUMOTLAR MODELI

1. **`users`**: Admin profil va rol tekshiruvi (`uid`, `fullName`, `email`, `role`: "ADMIN", `isActive`: true, `createdAt`, `updatedAt`).
2. **`lessons`**: Xizmat turlari shabloni (`id`, `name`, `description`, `unitDurationMinutes` [default: 50], `totalUnits`, `pricePerUnit`, `totalDurationMinutes`, `totalPrice`, `defaultTeacherPercentage`, `isActive`, `createdAt`, `updatedAt`, `createdBy`, `updatedBy`).
3. **`teachers`**: O'qituvchilar (`id`, `fullName`, `phone`, `specialization`, `note`, `isActive`, `createdAt`, `updatedAt`, `createdBy`, `updatedBy`).
4. **`students`**: O'quvchilar (`id`, `fullName`, `birthDate`, `phone`, `parentName`, `parentPhone`, `address`, `note`, `isActive`, `createdAt`, `updatedAt`, `createdBy`, `updatedBy`).
5. **`teacherLessonAssignments`**: Dars-o'qituvchi biriktiruvi (`id`, `lessonId`, `lessonName`, `teacherId`, `teacherName`, `teacherPercentage`, `isActive`, `createdAt`, `updatedAt`, `createdBy`, `updatedBy`).
6. **`studentLessonPackages`**: O'quvchi dars paketlari (`id`, `studentId`, `studentName`, `lessonId`, `lessonNameSnapshot`, `unitDurationMinutesSnapshot`, `totalUnitsSnapshot`, `pricePerUnitSnapshot`, `totalDurationMinutesSnapshot`, `totalPriceSnapshot`, `usedUnits` [initial: 0], `remainingUnits` [initial: totalUnitsSnapshot], `status`: "ACTIVE" | "COMPLETED" | "CANCELLED", `isActive`, `createdAt`, `updatedAt`, `createdBy`, `updatedBy`).
7. **`sessions`**: Real mashg'ulotlar (`id`, `studentLessonPackageId`, `lessonId`, `teacherLessonAssignmentId`, `teacherId`, `studentId`, `lessonNameSnapshot`, `teacherNameSnapshot`, `studentNameSnapshot`, `sessionDate`, `startDateTime`, `endDateTime`, `unitsCount`, `unitDurationMinutesSnapshot`, `pricePerUnitSnapshot`, `sessionDurationMinutes`, `sessionPrice`, `teacherPercentageSnapshot`, `teacherAmount`, `centerAmount`, `status`: "PLANNED" | "COMPLETED" | "CANCELLED" | "STUDENT_ABSENT" | "TEACHER_ABSENT", `financialApplied`, `note`, `cancellationReason`, `createdAt`, `updatedAt`, `createdBy`, `updatedBy`, `completedAt`, `cancelledAt`).
8. **`studentPayments`**: O'quvchilar to'lovlari (`id`, `studentId`, `studentName`, `amount`, `paymentMethod`: "CASH" | "CARD" | "TRANSFER", `paymentDate`, `note`, `createdAt`, `createdBy`).
9. **`teacherPayments`**: O'qituvchilar to'lovlari (`id`, `teacherId`, `teacherName`, `amount`, `paymentMethod`, `paymentDate`, `note`, `createdAt`, `createdBy`).
10. **`auditLogs`**: Muhim admin amallari jurnali (`id`, `adminId`, `adminName`, `action`, `collectionName`, `documentId`, `oldData`, `newData`, `reason`, `createdAt`).

---

## 4. FLUTTER REPOSITORY VA SERVICE QATLAMI

### Services (Mantiq va Hisob-kitoblar):
- `LessonCalculationService`: `totalDurationMinutes = unitDurationMinutes * totalUnits` va `totalPrice = pricePerUnit * totalUnits` hisoblash va tekshirish.
- `SessionCalculationService`: `sessionDurationMinutes = unitsCount * unitDurationMinutesSnapshot`, `sessionPrice = unitsCount * pricePerUnitSnapshot`, `teacherAmount = round(sessionPrice * teacherPercentageSnapshot / 100)`, `centerAmount = sessionPrice - teacherAmount`, hamda `endDateTime` avtomatik vaqtini hisoblash.
- `SessionCompletionService`: Firestore Transaction orqali `remainingUnits >= unitsCount` tekshirib, `usedUnits` va `remainingUnits` larni o'zgartirish va `COMPLETED` qilish.
- `SessionCancellationService`: Firestore Transaction orqali `COMPLETED` session bekor qilinganda soatlarni paketga qaytarish va `CANCELLED` qilish.
- `StudentBalanceService`: `studentBalance = total studentPayments - COMPLETED sessionPrices`.
- `TeacherBalanceService`: `teacherBalance = COMPLETED teacherAmount - total teacherPayments`.
- `DashboardReportService`: Bugungi sessionlar, tushumlar, o'qituvchi va markaz ulushi, qarzdorliklar.
- `AuditLogService`: Barcha muhim amallarda `auditLogs` collection-ga yozuv qo'shadi.

### Repositories:
- `LessonRepository` -> `FirestoreLessonRepository`
- `TeacherRepository` -> `FirestoreTeacherRepository`
- `StudentRepository` -> `FirestoreStudentRepository`
- `TeacherAssignmentRepository` -> `FirestoreTeacherAssignmentRepository`
- `StudentPackageRepository` -> `FirestoreStudentPackageRepository`
- `SessionRepository` -> `FirestoreSessionRepository`
- `PaymentRepository` -> `FirestorePaymentRepository`

---

## 5. FLUTTER SAHIFALARI (16 ta)

1. `SplashPage`: Firebase initsializatsiyasi, Auth holati va Admin `users/{uid}` hujjatini (`role == ADMIN && isActive == true`) tekshirib yo'naltirish.
2. `LoginPage`: Admin uchun email va parol bilan login qilish.
3. `DashboardPage`: Asosiy ko'rsatkichlar va bugungi darslar jadvali.
4. `LessonsPage`: Dars turlari ro'yxati, qidiruv va faol/faol emas filtrlar.
5. `LessonFormPage`: Dars yaratish/tahrirlash (real-vaqt davomiylik va narx preview).
6. `TeachersPage`: O'qituvchilar ro'yxati va boshqaruv.
7. `TeacherDetailsPage`: O'qituvchi ma'lumotlari, biriktirilgan darslar, ishlagan va berilgan pul balansi.
8. `StudentsPage`: O'quvchilar ro'yxati va balans.
9. `StudentDetailsPage`: O'quvchi paketlari, qolgan soatlar, to'lovlar tarixi va joriy balans.
10. `TeacherLessonAssignmentPage`: Darsga o'qituvchini biriktirish va foiz belgilash.
11. `StudentLessonPackagePage`: O'quvchiga dars paketini snapshoti bilan biriktirish.
12. `SessionsPage`: Kunlik darslar jadvali (PLANNED, COMPLETED, CANCELLED).
13. `SessionFormPage`: O'quvchi -> Paket -> Dars -> Biriktirilgan O'qituvchi filterlash, sana va vaqt tanlash, avtomatik narxlar preview.
14. `StudentPaymentsPage`: O'quvchidan to'lov qabul qilish.
15. `TeacherPaymentsPage`: O'qituvchiga haq berish.
16. `ReportsPage`: Kunlik, haftalik, oylik va shaxsiy hisobotlar.

---

## 6. FIRESTORE SECURITY RULES REJASI

```javascript
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    
    function isAuthenticated() {
      return request.auth != null;
    }
    
    function getAdminData() {
      return get(/databases/$(database)/documents/users/$(request.auth.uid)).data;
    }
    
    function isActiveAdmin() {
      return isAuthenticated() && 
             getAdminData().role == "ADMIN" && 
             getAdminData().isActive == true;
    }

    match /users/{userId} {
      allow read: if isAuthenticated();
      // Role and isActive cannot be mutated from client!
      allow create: if isAuthenticated() && !request.resource.data.keys().hasAny(['role', 'isActive']);
      allow update: if isActiveAdmin() && 
                       request.resource.data.role == resource.data.role && 
                       request.resource.data.isActive == resource.data.isActive;
    }

    match /{document=**} {
      allow read, write: if isActiveAdmin();
    }
  }
}
```

---

## 7. IMPLEMENTATSIYA BOSQICHLARI

- **Bosqich 1**: Loyiha strukturasi, `pubspec.yaml` (`connectivity_plus`, `flutter_riverpod`, `go_router`, `cloud_firestore`, `firebase_auth`, `intl`), `firestore.rules` va `firestore.indexes.json` tayyorlash.
- **Bosqich 2**: Network Service (`ConnectivityService`) va Firestore offline persistence-ni o'chirish (`persistenceEnabled: false`).
- **Bosqich 3**: Core Calculations Services va Models qatlamini yaratish.
- **Bosqich 4**: Firestore Repositories va Auth Guard (`SplashPage`, `LoginPage`) ni qurish.
- **Bosqich 5**: Lessons, Teachers, Students, Assignments, Packages modullarini qurish.
- **Bosqich 6**: Sessions (Firestore Transactions complete/cancel bilan) va vaqt to'qnashuvi modulini qurish.
- **Bosqich 7**: Student & Teacher Payments hamda Reports va AuditLog modulini qurish.
- **Bosqich 8**: Unit va Widget testlarini yozish hamda muvaffaqiyatli ishga tushirish.
- **Bosqich 9**: README.md va barcha hujjatlarni yakunlash.

---

## 8. TEST REJASI (18 ta Unit + Widget Testlar)

1. Default dars vaqti 50 daqiqa bo'lishi.
2. Admin dars vaqtini o'zgartira olishi.
3. 10 x 50 = 500 daqiqa hisoblanishi.
4. 10 x 80 000 = 800 000 so'm hisoblanishi.
5. 4 x 80 000 = 320 000 so'm hisoblanishi.
6. 320 000 va 50% dan 160 000 teacherAmount chiqishi.
7. centerAmount 160 000 so'm bo'lishi.
8. unitsCount bo'yicha session davomiyligi hisoblanishi.
9. unitsCount bo'yicha session narxi hisoblanishi.
10. Paketda yetarli soat bo'lmasa COMPLETED qilinmasligi.
11. COMPLETED ikki marta ishlamasligi (idempotentness).
12. CANCELLED session hisobotga kirmasligi.
13. Darsga biriktirilmagan o'qituvchi tanlanmasligi.
14. O'quvchi balansi to'g'ri hisoblanishi.
15. O'qituvchi qoldig'i to'g'ri hisoblanishi.
16. Vaqt to'qnashuvi (`newStart < existingEnd && newEnd > existingStart`) aniqlanishi.
17. Lesson tahrirlanganda eski paket snapshot o'zgarmasligi.
18. Paket tahrirlanganda eski session snapshot o'zgarmasligi.
