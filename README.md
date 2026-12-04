# ABA Academy - Flutter + Direct Cloud Firestore Admin Boshqaruv Tizimi

Ushbu loyiha o‘quv markazi uchun darslar, pedagoglar, o‘quvchilar, mashg‘ulotlar va moliyaviy hisoblashlarni boshqarish uchun yaratilgan to‘liq Flutter Admin ilovasi hisoblanadi.

> [!IMPORTANT]
> **Arxitektura Hususiyatlari**:
> - **Lokal Ma’lumotlar Bazasi YO‘Q**: SQLite, Hive, Isar va SharedPreferences ishlatilmagan.
> - **Direct Firestore Repositories**: Biznes ma’lumotlari to‘g‘ridan-to‘g‘ri Cloud Firestore’da saqlanadi va boshqariladi.
> - **Offline Persistence O‘chirilgan**: `FirebaseFirestore.instance.settings = const Settings(persistenceEnabled: false);`. Internet aloqasi uzilganda barcha amallar taqiqlanadi hamda *"Internet bilan aloqa mavjud emas. Qayta urinib ko‘ring."* xabari chiqariladi.
> - **Cloud Functions Tayyorgarligi**: Biznes mantiqlari alohida `LessonCalculationService`, `SessionCalculationService`, `SessionCompletionService` kabi servis qatlamida joylashgan. Kelajakda Cloud Functions yoqilganda faqat Repository-larni almashtirish kifoya.
> - **Firestore Transactions**: Session-larni COMPLETED va CANCELLED qilish amallari Firestore `runTransaction` orqali xavfsiz va idempotent holatda bajariladi.

---

## 🚀 Qadam-ba-qadam Firebase Sozlash va Ishga Tushirish Yo‘riqnomasi

### 1. Firebase Project Yaratish
1. [Firebase Console](https://console.firebase.google.com) sahifasiga kiring va yangi loyiha (masalan: `aba-academy-prod`) yarating.

### 2. Authentication Sozlash
1. Firebase Console ➔ **Authentication** ➔ **Get Started**.
2. **Email/Password** kirish usulini yoqing va saqlang.

### 3. Cloud Firestore Yaratish
1. Firebase Console ➔ **Firestore Database** ➔ **Create Database**.
2. Ishga tushirish rejimini tanlang va yaqin mintaqani (masalan `europe-west3` yoki `asia-east1`) belgilang.

### 4. FlutterFire CLI Orqali Sozlash
1. Terminalda Firebase va FlutterFire CLI-ni o‘rnating hamda login qiling:
```bash
npm install -g firebase-tools
dart pub global activate flutterfire_cli
firebase login
```
2. Loyiha papkasida `flutterfire configure` buyrug‘ini yuriting va yaratgan Firebase loyihangizni tanlang. Buyruq avtomatik tarzda `lib/firebase_options.dart` faylini yaratadi.

### 5. Birinchi Admin Foydalanuvchini Yaratish
1. Firebase Console ➔ **Authentication** ➔ **Add User**:
   - Email: `admin@abaacademy.uz`
   - Parol: `AdminSecurePassword123!`
2. Foydalanuvchining **UID** qiymatini nusxalab oling.
3. Firebase Console ➔ **Firestore Database** ➔ `users` collection:
   - Document ID: `<nusxalangan_uid>`
   - Maydonlar:
     - `uid`: (string) `<nusxalangan_uid>`
     - `fullName`: (string) `Super Admin`
     - `email`: (string) `admin@abaacademy.uz`
     - `role`: (string) `ADMIN`
     - `isActive`: (boolean) `true`
     - `createdAt`: (timestamp) `FieldValue.serverTimestamp()`
     - `updatedAt`: (timestamp) `FieldValue.serverTimestamp()`

### 6. Security Rules Deploy Qilish
Terminalda Firebase CLI orqali qoidalarni yuklang:
```bash
firebase deploy --only firestore:rules
```

### 7. Firestore Indexes Deploy Qilish
Compound query indekslarini yuklang:
```bash
firebase deploy --only firestore:indexes
```

---

## 💻 Ilovani Ishga Tushirish

### Web Platformada:
```bash
flutter run -d chrome
```

### Android Platformada:
```bash
flutter run -d android
```

---

## 🧪 Testlarni Ishga Tushirish

18 ta unit hamda widget testlarini tekshirish uchun:
```bash
flutter test
```
