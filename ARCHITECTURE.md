# ABA Academy — Dastur Qo'llanmasi (nima qayerda?)

> Bu fayl loyihaning **texnik xaritasi**. Yangi vazifa boshlashdan oldin shu yerdan
> kerakli fayl va qoidani toping. Oxirgi yangilanish: **2026-09-02**.
>
> - Foydalanuvchi uchun o'rnatish yo'riqnomasi: [README.md](README.md)
> - Dastlabki reja (tarixiy hujjat): [PLAN.md](PLAN.md)

---

## 1. Loyiha nima qiladi

O'quv markazi uchun **admin boshqaruv paneli**: darslar, o'qituvchilar, o'quvchilar,
xonalar, dars paketlari, kunlik mashg'ulotlar jadvali, to'lovlar va moliyaviy
hisobotlar.

> **Kirish:** Firebase Auth'da hisobi bor **har qanday** foydalanuvchi ilovaga
> kira oladi. `role == "ADMIN"` tekshiruvi 2026-09-02 da o'chirilgan
> ([auth_controller.dart](lib/core/auth/auth_controller.dart) va
> [firestore.rules](firestore.rules)). `users/{uid}` hujjati endi majburiy emas —
> u faqat foydalanuvchi ismini ko'rsatish uchun o'qiladi. Tekshiruvni qaytarish
> yo'li ikkala faylda izoh sifatida yozib qo'yilgan.

**Stack:** Flutter (Web + Android + Desktop) · Material 3 (dark) · Riverpod ·
GoRouter · Firebase Auth · Cloud Firestore.

**Arxitektura qoidalari:**

| Qoida | Izoh |
|---|---|
| Lokal DB yo'q | SQLite / Hive / SharedPreferences ishlatilmaydi |
| Offline persistence o'chirilgan | `persistenceEnabled: false` ([main.dart](lib/main.dart)) |
| Internet majburiy | Har bir yozishdan oldin `assertConnected()` |
| Pul — butun son | Barcha summalar `int` (so'm), `double` ishlatilmaydi |
| Snapshot printsipi | Narx/davomiylik paketga va mashg'ulotga **nusxalanadi**; dars keyin o'zgarsa eski yozuvlar o'zgarmaydi |
| Repository pattern | UI hech qachon Firestore'ga to'g'ridan-to'g'ri murojaat qilmaydi |

---

## 2. Papka xaritasi — nima qayerda

```
lib/
├── main.dart                  Firebase init, Firestore sozlamalari, MaterialApp
├── firebase_options.dart      flutterfire configure natijasi (qo'lda tahrirlamang)
│
├── core/
│   ├── auth/auth_controller.dart        Auth + ADMIN tekshiruvi, router guard manbasi
│   ├── firebase/app_firestore.dart      FirebaseFirestore instansiyasi (databaseId: 'default')
│   ├── network/connectivity_service.dart  assertConnected() — internet tekshiruvi
│   ├── routes/app_router.dart           Barcha yo'llar (GoRouter) va redirect qoidalari
│   ├── theme/app_theme.dart             Dizayn tizimi: YORUG' va QORONG'I tema
│   ├── theme/theme_controller.dart      Rejimni o'qish/saqlash (settings/appearance)
│   ├── services/                        SOF hisob-kitoblar (Firestore'siz, testlanadigan)
│   │   ├── lesson_calculation_service.dart      davomiylik/narx + validatsiya
│   │   ├── session_calculation_service.dart     narx, ulush, endTime, vaqt to'qnashuvi
│   │   ├── student_balance_service.dart         o'quvchi balansi (guruhni hisobga oladi)
│   │   ├── teacher_balance_service.dart         o'qituvchi qoldig'i
│   │   ├── dashboard_report_service.dart        dashboard summalari
│   │   └── session_status_automation_service.dart  avtomatik status (MISSED/COMPLETED)
│   └── utils/                           AppLogger, AppFormatters, AppResponsive
│
├── shared/
│   ├── models/                Firestore hujjatlarining Dart ko'rinishi (fromFirestore)
│   ├── repositories/          Interfeyslar (abstract class)
│   │   └── firestore_impl/    Firestore implementatsiyalari
│   ├── providers/providers.dart   BARCHA Riverpod providerlar shu yerda
│   ├── services/functions_service.dart  Cloud Functions kliyenti (HOZIRCHA ISHLATILMAYDI)
│   └── widgets/main_layout.dart   Chap menyu (NavigationRail) + sahifa ramkasi
│
└── features/<modul>/presentation/<sahifa>.dart   UI sahifalari
```

**Sahifa ↔ yo'l jadvali** ([app_router.dart](lib/core/routes/app_router.dart)):

| Yo'l | Sahifa | Fayl |
|---|---|---|
| `/splash`, `/login` | Kirish | [splash_page.dart](lib/features/auth/presentation/splash_page.dart), [login_page.dart](lib/features/auth/presentation/login_page.dart) |
| `/dashboard` | Bosh sahifa | [dashboard_page.dart](lib/features/dashboard/presentation/dashboard_page.dart) |
| `/lessons`, `/lessons/new`, `/lessons/edit` | Darslar | [lessons_page.dart](lib/features/lessons/presentation/lessons_page.dart), [lesson_form_page.dart](lib/features/lessons/presentation/lesson_form_page.dart) |
| `/teachers`, `/teachers/details` | O'qituvchilar | [teachers_page.dart](lib/features/teachers/presentation/teachers_page.dart), [teacher_details_page.dart](lib/features/teachers/presentation/teacher_details_page.dart) |
| `/students`, `/students/details` | O'quvchilar | [students_page.dart](lib/features/students/presentation/students_page.dart), [student_details_page.dart](lib/features/students/presentation/student_details_page.dart) |
| `/assignments` | Dars↔o'qituvchi biriktirish | [teacher_assignment_page.dart](lib/features/teacher_assignments/presentation/teacher_assignment_page.dart) |
| `/packages` | O'quvchi dars paketlari | [student_package_page.dart](lib/features/student_packages/presentation/student_package_page.dart) |
| `/rooms` | Xonalar | [rooms_page.dart](lib/features/rooms/presentation/rooms_page.dart) |
| `/sessions`, `/sessions/new`, `/sessions/edit` | Kalendar + forma | [sessions_page.dart](lib/features/sessions/presentation/sessions_page.dart), [session_form_page.dart](lib/features/sessions/presentation/session_form_page.dart) |
| `/student-payments` | To'lov qabul qilish + kutayotgan darslar | [student_payments_page.dart](lib/features/student_payments/presentation/student_payments_page.dart) |
| `/balances` | Har bir o'quvchi balansi (to'lagan / qarzi) | [student_balances_page.dart](lib/features/students/presentation/student_balances_page.dart) |
| `/teacher-payments` | O'qituvchiga haq berish | [teacher_payments_page.dart](lib/features/teacher_payments/presentation/teacher_payments_page.dart) |
| `/reports` | Hisobotlar | [reports_page.dart](lib/features/reports/presentation/reports_page.dart) |

`/splash` va `/login` — ochiq; qolgan barchasi `ShellRoute` ichida va faqat faol
admin uchun. Yo'naltirish mantig'i: `_guardRedirect()` in [app_router.dart](lib/core/routes/app_router.dart).

---

## 3. Firestore ma'lumotlar modeli

| Kolleksiya | Nima saqlaydi | Model fayli |
|---|---|---|
| `users/{uid}` | Admin profili (`role`, `isActive`) | [admin_user.dart](lib/shared/models/admin_user.dart) |
| `lessons` | Dars turi shabloni (narx, soat, davomiylik) | [lesson.dart](lib/shared/models/lesson.dart) |
| `teachers` | O'qituvchilar | [teacher.dart](lib/shared/models/teacher.dart) |
| `students` | O'quvchilar | [student.dart](lib/shared/models/student.dart) |
| `rooms` | Xonalar (`capacity` — sig'im) | [room.dart](lib/shared/models/room.dart) |
| `teacherLessonAssignments` | Kim qaysi darsni, necha foizga o'tadi | [teacher_assignment.dart](lib/shared/models/teacher_assignment.dart) |
| `studentLessonPackages` | O'quvchiga sotilgan paket + `usedUnits`/`remainingUnits` | [student_package.dart](lib/shared/models/student_package.dart) |
| `sessions` | Real mashg'ulot | [session.dart](lib/shared/models/session.dart) |
| `sessions/{id}/sessionStudents` | Darsdagi har bir o'quvchi: narxi va **to'lov holati** | [session_student.dart](lib/shared/models/session_student.dart) |
| `studentPayments` / `teacherPayments` | Pul kirimi / chiqimi | [student_payment.dart](lib/shared/models/student_payment.dart), [teacher_payment.dart](lib/shared/models/teacher_payment.dart) |
| `auditLogs` | Muhim amallar jurnali (o'chirib bo'lmaydi) | [audit_log.dart](lib/shared/models/audit_log.dart) |
| `settings/calendar` | Kalendar ish vaqti va slot uzunligi | [calendar_settings.dart](lib/shared/models/calendar_settings.dart) |
| `settings/automation` | Avtomatika qulfi (`lastRunAt`) | — |

### `sessions` hujjatidagi muhim maydonlar

| Maydon | Ma'nosi |
|---|---|
| `status` | PLANNED / IN_PROGRESS / COMPLETED / MISSED / RESCHEDULED / CANCELLED / STUDENT_ABSENT / TEACHER_ABSENT |
| `studentIds` | Darsdagi barcha o'quvchilar (yakka darsda 1 ta) |
| `studentPrices` | `{studentId: narx}` — **har bir a'zoning o'z narxi** |
| `totalSessionPrice` | Butun dars tushumi (barcha a'zolar yig'indisi) |
| `sessionPrice` | Eski (legacy) maydon — faqat 1-o'quvchining narxi. **Hisob-kitobda ishlatmang** |
| `teacherAmount` / `centerAmount` | Ulushlar (butun dars bo'yicha) |
| `financialApplied` | Paketdan soat **yechilgani** (pul emas!) |
| `paymentCollected` / `collectedAmount` | O'quvchidan pul **olingani** |
| `rescheduledFromSessionId` / `rescheduledToSessionId` | Ko'chirish zanjiri |

> ⚠️ `financialApplied` va `paymentCollected` — ikki xil narsa. `financialApplied`
> ni UI'dan qo'lda `true` qilish **paketni buzadi** (bekor qilishda mavjud
> bo'lmagan soatlar qaytariladi). To'lov uchun faqat
> `SessionRepository.collectStudentPayment()` ishlating.

### `sessionStudents` hujjatidagi to'lov maydonlari

| Maydon | Ma'nosi |
|---|---|
| `sessionPrice` | Shu o'quvchining shu dars uchun narxi |
| `financialApplied` | Uning paketidan soat yechilgani |
| `paymentDue` / `paymentDueAt` | Dars boshlangan (yoki yakunlangan) — **pul olinishi kerak** |
| `paymentCollected` / `collectedAmount` | Pul olingani va summasi |
| `paymentCollectedAt` / `paymentCollectedBy` | Kim va qachon qabul qilgani |
| `studentPaymentId` | Yaratilgan `studentPayments` hujjatiga havola |
| `lessonNameSnapshot`, `teacherNameSnapshot`, `sessionStartTime` | To'lovlar ro'yxatida ko'rsatish uchun nusxa (mashg'ulot hujjatini qayta o'qimaslik uchun) |

---

## 4. Biznes mantiq

### 4.1 Zanjir

```
Lesson (shablon)
  └─ TeacherLessonAssignment (o'qituvchi + foiz)
  └─ StudentLessonPackage (o'quvchiga sotilgan soatlar, narx snapshot)
        └─ Session (real mashg'ulot)
              └─ sessionStudents/* (guruh a'zolari)
```

### 4.2 Formulalar — [session_calculation_service.dart](lib/core/services/session_calculation_service.dart)

```
sessionDurationMinutes = unitsCount × unitDurationMinutesSnapshot
sessionPrice           = unitsCount × pricePerUnitSnapshot        (har bir o'quvchi uchun)
teacherAmount          = round(sessionPrice × teacherPercentage / 100)
centerAmount           = sessionPrice − teacherAmount             (qoldiq markazga)
endDateTime            = startDateTime + sessionDurationMinutes
vaqt to'qnashuvi       = startA < endB && endA > startB
```

Balanslar:

```
O'quvchi balansi = uning to'lovlari − COMPLETED darslardagi O'Z ulushi
O'qituvchi qoldig'i = COMPLETED darslardan teacherAmount − unga berilgan pul
```

### 4.3 Mashg'ulot hayotiy sikli — [firestore_session_repository.dart](lib/shared/repositories/firestore_impl/firestore_session_repository.dart)

| O'tish | Metod | Nima bo'ladi |
|---|---|---|
| yaratish | `createSession` | Batch: `sessions` + `sessionStudents`. Oldin `_assertNoConflicts` |
| tahrirlash | `updateSession` | Faqat `PLANNED`. Eski `sessionStudents` o'chib, yangisi yoziladi |
| `PLANNED → IN_PROGRESS` | `startSession` | Faqat bugungi dars, boshlanishiga ≤10 daqiqa qolganda (UI qoidasi) |
| `→ COMPLETED` | `completeSessionTransaction` | Transaction: har bir a'zoning paketidan `unitsCount` yechiladi. **Idempotent** |
| `→ CANCELLED` | `cancelCompletedSessionTransaction` | Soatlar paketga **qaytariladi** (agar yechilgan bo'lsa) |
| `→ RESCHEDULED` | `rescheduleSession` | Eskisi yopiladi, yangi PLANNED nusxa yaratiladi (sub-collection ham) |
| `→ MISSED` va avto-COMPLETED | avtomatika | 4.5-bo'limga qarang |

**Konflikt tekshiruvi ikki qavatli:**
1. UI — band xona/o'qituvchi/o'quvchi dropdown'dan yashiriladi
   ([session_form_page.dart](lib/features/sessions/presentation/session_form_page.dart));
2. Repository — `_assertNoConflicts()` yozishdan oldin Firestore'dan **shu kun**
   bo'yicha qayta so'raydi. Bir vaqtda ikki admin ishlaganda ham himoya qiladi.

### 4.4 Guruhli mashg'ulot

Bitta xonada bir nechta o'quvchi. Har birining **o'z paketi va o'z narxi** bor:

- `sessionStudents` sub-kolleksiyasi — a'zolar ro'yxati;
- `studentPrices` — hujjat darajasidagi `{studentId: narx}` nusxasi (tez o'qish uchun);
- `SessionModel.priceForStudent(id)` — balans hisobi shu metodga tayanadi;
- `SessionModel.includesStudent(id)` — a'zolikni tekshiradi.

> **Eski hujjatlar:** 2026-09-02 dan oldin yaratilgan guruhli darslarda
> `studentPrices` yo'q. Ular uchun `priceForStudent` `totalSessionPrice` ni
> a'zolar soniga teng bo'ladi (taxminiy). Aniq qiymat kerak bo'lsa, bir martalik
> migratsiya skripti bilan `sessionStudents` dan `studentPrices` ni to'ldirish kerak.

### 4.5 To'lov oqimi (o'quvchidan pul qabul qilish)

```
Admin "Boshlash" ni bosdi
   └─ startSession(): status = IN_PROGRESS
      va har bir sessionStudents yozuviga  paymentDue = true
          ↓
Dars vaqti tugadi (admin "Yakunlash" ni bosmasa ham)
   └─ avtomatika: status = COMPLETED, paketdan soat yechiladi
          ↓
Bildirishnoma: "Dars tugadi — to'lovni qabul qiling"
   (MainLayout dagi SnackBar + menyudagi qizil belgi)
          ↓
/student-payments → "To'lov kutilmoqda" ro'yxati
   └─ admin "Oldim" ni bosadi
      └─ collectStudentPayment():  studentPayments yozuvi yaratiladi
         + sessionStudents.paymentCollected = true
         + sessions.collectedAmount yangilanadi
```

- Ro'yxat `collectionGroup('sessionStudents')` so'rovi bilan olinadi:
  `paymentDue == true && paymentCollected == false`.
- Har bir dars va undagi **har bir o'quvchi alohida** ko'rinadi — guruhli
  darsda kim to'lagani va kim to'lamagani aniq bo'ladi.
- `collectStudentPayment` idempotent: ikki marta bosilsa ikkinchi to'lov
  yozilmaydi.
- Dars bekor qilinsa `paymentDue = false` bo'ladi (pul kutilmaydi), lekin
  allaqachon olingan to'lov kassada qoladi.

### 4.6 O'quvchilar balansi — [/balances](lib/features/students/presentation/student_balances_page.dart)

Har bir faol o'quvchi uchun: jami to'lagan, o'tilgan darslar qiymati,
yakunlangan darslar soni va balans (**qarzi** yoki **avansi**). Qarzdorlar
ro'yxatning boshida turadi; qidiruv va "Hammasi / Qarzdor / Avans" filtri bor.

Hisob-kitob [StudentBalanceService.buildSummaries()](lib/core/services/student_balance_service.dart)
da — sof funksiya, testlar bilan qoplangan. Ma'lumot **bir martalik** o'qiladi
(doimiy listener yo'q), yangilash uchun sahifadagi 🔄 tugmasi.

**Hisobni to'ldirish:** har bir qatordagi 🟢 tugma (yoki tarix oynasidagi
"Hisobni to'ldirish") to'lov oynasini ochadi — summa qarz bo'yicha oldindan
to'ldirilgan bo'ladi. Saqlangach `studentPayments` yozuvi yaratiladi va
`studentBalancesProvider` yangilanadi.

**Hisob tarixi:** qator ustiga bosilganda pastdan oyna ochiladi — o'quvchining
**barcha to'lovlari (+)** va **o'tilgan darslari (−)** bitta vaqt o'qida,
sanasi, usuli va izohi bilan. To'lovlar `studentPaymentHistoryProvider`,
darslar `studentSessionsStreamProvider` orqali jonli o'qiladi.

### 4.7 Avtomatik statuslar — [session_status_automation_service.dart](lib/core/services/session_status_automation_service.dart)

- `PLANNED` + tugash vaqti o'tdi → `MISSED`
- `IN_PROGRESS` + tugash vaqti keldi → `COMPLETED` (paketdan soat yechiladi va
  to'lov "kutilmoqda" holatiga o'tadi)

Har 60 sekundda ishlaydi, faqat faol admin ilovani ochib turganda. Bir nechta
admin bir vaqtda ochsa ham amal **bir marta** bajariladi: `settings/automation`
hujjatidagi `lastRunAt` transaction-qulfi buni ta'minlaydi. So'rov faqat vaqti
o'tgan mashg'ulotlarni oladi (`status IN [...] AND endTime <= now`).

> Cheklov: ilova yopiq bo'lsa avtomatika ishlamaydi. Ideal yechim — Cloud
> Scheduler + Cloud Function (7-bo'limga qarang).

---

## 4.8 Ko'rinish: tema va ekran o'lchamlari

### Ikki rejim — [app_theme.dart](lib/core/theme/app_theme.dart)

`AppTheme.light` va `AppTheme.dark` bitta `_build(Brightness)` funksiyasidan
quriladi, shuning uchun ikkala rejim ham bir xil dizayn tiliga ega: radius
10/14/18/24, ramkali (soyasiz) kartalar, Outfit sarlavha + Inter matn,
bir xil tugma/input/dialog/nav uslublari.

Rejim `settings/appearance` hujjatida saqlanadi
([theme_controller.dart](lib/core/theme/theme_controller.dart)) — loyihada
lokal ma'lumotlar bazasi ishlatilmagani uchun (SharedPreferences yo'q).
Almashtirish: chap menyu pastidagi ☀️/🌙 tugmasi (telefonda — yuqori panelda).

> **Yangi kod yozganda:** rangni qo'lda yozmang.
> asosiy matn → `colorScheme.onSurface`, ikkilamchi → `Theme.of(context).hintColor`,
> chiziq → `Theme.of(context).dividerColor`. Faqat rangli fon ustidagi
> (tugma, avatar, status yorlig'i) matn uchun `Colors.white` qoladi.

### Ekran o'lchamlari

Chegara — **900px** ([AppResponsive](lib/core/utils/app_responsive.dart)):

| | Laptop (≥900) | Telefon (<900, masalan iPhone 17 Pro Max 440×956) |
|---|---|---|
| Navigatsiya | Chap `NavigationRail` (12 bo'lim) | Pastda `NavigationBar` (5 bo'lim) + Drawer (to'liq ro'yxat) |
| Sarlavha | Har bir sahifaning o'z `AppBar`i | Bitta `AppBar` — [MainLayout](lib/shared/widgets/main_layout.dart) sahifa nomini ko'rsatadi |
| "+" amali | AppBar action | `FloatingActionButton` |
| Ichki sahifa (`/sessions/new`) | — | MainLayout AppBar yashiriladi, sahifaning o'z paneli (orqaga tugmasi bilan) qoladi |
| Kontent | 24px padding | 12px padding, `SafeArea` (notch va home indicator) |

To'lov kutilayotgani menyudagi belgida (`Badge`) ikkala ko'rinishda ham
ko'rinadi.

---

## 5. Ma'lumot oqimi (providerlar) — [providers.dart](lib/shared/providers/providers.dart)

**Qoida: butun kolleksiyani stream qilmang.** Mashg'ulotlar soni yildan-yilga
o'sadi; har ochilishda hammasini o'qish — pul va tezlik yo'qotish.

| Provider | Nimani o'qiydi | Kim ishlatadi |
|---|---|---|
| `sessionsInRangeStreamProvider((from:, to:))` | Faqat sana oralig'i | Kalendar, dashboard, hisobotlar, forma |
| `studentSessionsStreamProvider(studentId)` | Bitta o'quvchi darslari (`studentIds arrayContains`) | O'quvchi kartasi |
| `teacherSessionsStreamProvider(teacherId)` | Bitta o'qituvchi darslari | O'qituvchi kartasi |
| `completedSessionTotalsProvider` | Aggregate `sum()` — hujjatlar o'qilmaydi | Dashboard (umumiy summalar) |
| `studentPaymentsTotalProvider` / `teacherPaymentsTotalProvider` | Aggregate `sum('amount')` | Dashboard |
| `studentPaymentsInRangeStreamProvider` / `teacherPaymentsInRange...` | Davr bo'yicha to'lovlar | Dashboard, hisobotlar |
| `pendingStudentPaymentsProvider` | To'lov kutayotgan yozuvlar (collection group) | To'lovlar sahifasi, menyu belgisi, bildirishnoma |
| `studentBalancesProvider` | Balans jadvali (bir martalik o'qish) | `/balances` |
| `lessonsStreamProvider`, `teachersStreamProvider`, `studentsStreamProvider`, `roomsStreamProvider`, `teacherAssignmentsStreamProvider`, `studentPackagesStreamProvider` | To'liq kolleksiya (kichik, o'sishi sekin) | Ro'yxatlar va dropdownlar |

Oraliqli va family providerlar **`autoDispose`** — kalendarda kun almashtirilganda
eski oraliqning Firestore listener'i yopiladi.

`SessionRange` — bu `({DateTime from, DateTime to})` record. Kalit sifatida
ishlatilgani uchun chegaralar **har doim kun boshiga normallashtirilishi** shart,
aks holda har `build` da yangi provider yaratiladi.

---

## 6. Xavfsizlik va indekslar

**[firestore.rules](firestore.rules)**
- `isActiveAdmin()` hozircha **faqat `isAuthenticated()`** ni tekshiradi — rol
  sharti izohga olingan (ilova bilan mos bo'lishi uchun). Ya'ni tizimga kirgan
  har qanday foydalanuvchi barcha domen kolleksiyalarini o'qiy va yoza oladi.
  Rolni qaytarsangiz, funksiyaning izohdagi tanasini tiklab, rules'ni qayta
  deploy qiling;
- `users/{uid}`: o'qish — tizimga kirganlar uchun; `role` va `isActive` ni
  klientdan o'zgartirib bo'lmaydi;
- `auditLogs`: `create` va `read` mumkin, `update`/`delete` — **hech qachon**.

- `{path=**}/sessionStudents`: **collection group** o'qish uchun alohida qoida —
  to'lov kutayotganlar ro'yxati shusiz ishlamaydi.

**[firestore.indexes.json](firestore.indexes.json)** — composite indekslar.
⚠️ To'lov ro'yxati uchun `sessionStudents` (COLLECTION_GROUP:
`paymentDue`, `paymentCollected`, `paymentDueAt`) indeksi **majburiy** —
deploy qilinmasa ro'yxat xato beradi. Qolganlari:
`sessions(teacherId, sessionDate)`, `(roomId, sessionDate)`, `(studentId, sessionDate)`,
`(studentIds array, sessionDate)`, `(status, endTime)`, `(sessionDate, status)` va h.k.
Yangi `where` + `orderBy` kombinatsiyasi qo'shsangiz shu faylga index qo'shing va
deploy qiling.

```bash
firebase deploy --only firestore:rules
firebase deploy --only firestore:indexes
```

---

## 7. Cloud Functions holati

`functions/` papkasida to'liq TypeScript backend yozilgan (`createSession`,
`completeSession`, `getDashboardReport`, ...) va [functions_service.dart](lib/shared/services/functions_service.dart)
uning Dart kliyenti. **Lekin ular hozircha deploy qilinmagan va ilova ularni
chaqirmaydi** — barcha mantiq Flutter tomonida, repository qatlamida.

Ya'ni bitta biznes qoida ikki joyda yozilgan (Dart va TS). Ularni o'zgartirganda
ikkalasini ham yangilash yoki bittasini tanlash kerak. Migratsiya rejasi: UI va
providerlarga tegmasdan, `FirestoreXxxRepository` o'rniga `FunctionsXxxRepository`
yozib, [providers.dart](lib/shared/providers/providers.dart) dagi bitta qatorni
almashtirish kifoya.

---

## 8. Testlar

```bash
flutter analyze          # 0 xato, 0 ogohlantirish bo'lishi shart
flutter test             # 28 ta test
flutter build web        # kompilyatsiya tekshiruvi
```

- [test/unit_test.dart](test/unit_test.dart) — 23 ta: hisob-kitob formulalari,
  balanslar, vaqt to'qnashuvi, snapshot printsipi, **guruhli dars narxlari**,
  formatterlar.
- [test/widget_test.dart](test/widget_test.dart) — 10 ta: asosiy sahifalar
  render bo'lishi (laptop o'lchamida), **iPhone 17 Pro Max o'lchamida** mobil
  ko'rinish (FAB, AppBar dublikati yo'qligi, overflow yo'qligi) va **ikkala
  temaning** to'g'riligi. Firebase kerak bo'lmasligi uchun
  `authControllerProvider` `AuthController.disconnected()` bilan almashtiriladi.
  `pumpPage()` yordamchisi ekran o'lchami va temani beradi.

Firestore bilan bog'liq mantiq (transaction, konflikt, avtomatika) unit test bilan
qoplanmagan — buning uchun Firebase Emulator kerak (`firebase.json` da portlar
tayyor: firestore 8080, auth 9099).

---

## 9. Ishga tushirish

```bash
flutter pub get
flutter run -d chrome        # Web
flutter run -d android       # Android
```

Firebase loyihasi: `abaacademy-e458f`, Firestore **named database: `default`**
(standart `(default)` emas!) — [app_firestore.dart](lib/core/firebase/app_firestore.dart)
va [firebase.json](firebase.json) da shunday belgilangan. Yangi muhitga
ulanayotganda shu nomni tekshiring.

Birinchi admin yaratish: [README.md](README.md) ning 5-bo'limi.

---

## 10. 2026-09-02 da bajarilgan tuzatishlar

| Muammo | Yechim |
|---|---|
| Guruhli darsda 2-, 3-... o'quvchi balansga tushmasdi | `studentPrices` maydoni + `priceForStudent()` + `StudentBalanceService` yangi API |
| Hisobotlarda guruhli dars tushumi kam ko'rsatilardi | `sessionPrice` o'rniga `totalSessionPrice` |
| Butun `sessions` kolleksiyasi doim o'qilardi | Oraliqli / o'quvchi / o'qituvchi bo'yicha oqimlar + aggregate summalar |
| Avtomatika har bir klientda takrorlanardi | `settings/automation` transaction-qulfi + `endTime <= now` filtri |
| To'lov qabul qilishda `financialApplied` qo'lda yozilardi (paketni buzardi) | `markPaymentCollected()` (audit log bilan) |
| `unitsCount` UI'da 1 ga qotib qolgandi | "Dars soatlari soni" tanlagichi (1–8) + paket yetarliligini tekshirish |
| Paket topilmasa `StateError` (crash) | Tushunarli xato xabari |
| `/sessions/edit` yo'li kompilyatsiya xatosi berardi | `SessionFormPage` tahrirlash rejimi |
| LoginPage widget testi Firebase'siz yiqilardi | `AuthController.disconnected()` |
| Login qilganda "admin roli berilmagan" deb kiritmasdi | Rol tekshiruvi o'chirildi (ilova + rules). ⚠️ Xavfsizlik pasaydi: hisobi bor har kim to'liq ruxsatga ega |
| 60 ta analyzer ogohlantirishi | `withOpacity → withValues`, `value: → initialValue:`, ishlatilmagan importlar va h.k. |

---

### 2026-09-02 (2-qism): to'lov oqimi va balanslar

| Qo'shildi | Qayerda |
|---|---|
| Dars boshlanganda har bir o'quvchi uchun to'lov "kutilmoqda" holati | `startSession()`, `completeSessionTransaction()` |
| "To'lov kutilmoqda" ro'yxati — har bir dars va undagi o'quvchilar, "Oldim" tugmasi | [student_payments_page.dart](lib/features/student_payments/presentation/student_payments_page.dart) |
| `collectStudentPayment()` — atomik: kassa yozuvi + a'zo holati + mashg'ulot yig'indisi | [firestore_session_repository.dart](lib/shared/repositories/firestore_impl/firestore_session_repository.dart) |
| Bildirishnoma: "Dars tugadi — to'lovni qabul qiling" + menyudagi belgi | [main_layout.dart](lib/shared/widgets/main_layout.dart) |
| Boshlangan dars vaqti tugashi bilan avtomatik yakunlanadi (avval +20 daqiqa edi) | [session_status_automation_service.dart](lib/core/services/session_status_automation_service.dart) |
| Yangi menyu: **Balanslar** — kim qancha to'lagan, kim qancha qarzdor | [student_balances_page.dart](lib/features/students/presentation/student_balances_page.dart) |
| Yangi qoida va indeks (collection group) | [firestore.rules](firestore.rules), [firestore.indexes.json](firestore.indexes.json) |

### 2026-09-02 (3-qism): dizayn, ikki rejim va mobil moslashuv

| Qo'shildi | Qayerda |
|---|---|
| **Yorug' + qorong'i tema** (bitta dizayn tizimidan) va rejim almashtirgich | [app_theme.dart](lib/core/theme/app_theme.dart), [theme_controller.dart](lib/core/theme/theme_controller.dart), [main.dart](lib/main.dart) |
| ~90 ta qattiq yozilgan rang tema qiymatlariga o'tkazildi | barcha `features/` sahifalari |
| Telefon uchun `NavigationBar` (5 bo'lim, to'lov belgisi bilan), dinamik sarlavha, `SafeArea` | [main_layout.dart](lib/shared/widgets/main_layout.dart) |
| Telefonda ikkilangan AppBar olib tashlandi, "+" amallari FAB'ga ko'chdi | lessons, students, teachers, rooms, packages, assignments, teacher-payments |
| Dashboard: bosiladigan balans kartalari, tor ekranda ustma-ust joylashuv | [dashboard_page.dart](lib/features/dashboard/presentation/dashboard_page.dart) |
| Kalendarda vaqt ustuni chapda qotirildi | [sessions_page.dart](lib/features/sessions/presentation/sessions_page.dart) |
| iPhone o'lchami va ikkala tema uchun widget testlar | [widget_test.dart](test/widget_test.dart) |

---

## 11. Keyingi ishlar (bajarilmagan)

1. **Avtomatikani Cloud Function'ga ko'chirish** — hozir faqat ilova ochiq bo'lganda ishlaydi.
2. **Eski guruhli darslar migratsiyasi** — `sessionStudents` dan `studentPrices` ni to'ldirish.
3. **To'lovlar sahifalari** (`/student-payments`, `/teacher-payments`) hali butun
   kolleksiyani o'qiydi — sahifalash (pagination) yoki sana filtri qo'shish kerak.
4. **Firebase Emulator testlari** — transaction va konflikt mantig'i uchun.
5. **Dart va TypeScript mantig'i dublikati** — bittasini tanlash (7-bo'lim).
