import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../../shared/models/admin_user.dart';
import '../utils/app_logger.dart';

/// Ilovaning kirish (authentication + authorization) holati.
enum AuthStatus {
  /// Firebase Auth holati yoki `users/{uid}` hujjati hali tekshirilmoqda.
  loading,

  /// Foydalanuvchi tizimga kirmagan.
  unauthenticated,

  /// Hozircha ishlatilmaydi — ADMIN roli tekshiruvi o'chirilgan (2026-09-02).
  notAdmin,

  /// Foydalanuvchi tizimga kirgan — ilovaga to'liq ruxsat.
  admin,
}

/// Firebase Auth holatini kuzatadi va `users/{uid}` profilini o'qiydi.
///
/// GoRouter `refreshListenable` sifatida ishlatiladi: holat o'zgarganda
/// router avtomatik qayta yo'naltiradi.
///
/// DIQQAT: `role == "ADMIN"` tekshiruvi O'CHIRILGAN. Firebase Auth'da hisobi
/// bor har qanday foydalanuvchi ilovaga kira oladi; `users/{uid}` hujjati
/// faqat ism/profil uchun o'qiladi va majburiy emas. Qaytarish yo'li
/// [_onAuthStateChanged] ichidagi izohda ko'rsatilgan.
class AuthController extends ChangeNotifier {
  /// Testlarda Firebase'siz ishlatilganda `null` bo'ladi.
  final FirebaseAuth? _auth;
  final FirebaseFirestore? _firestore;

  StreamSubscription<User?>? _authSub;

  /// Ketma-ket kelgan auth event'lari natijalari aralashib ketmasligi uchun.
  int _resolveToken = 0;

  AuthStatus _status = AuthStatus.loading;
  AdminUser? _adminUser;
  String? _message;

  AuthController(FirebaseAuth auth, FirebaseFirestore firestore)
      : _auth = auth,
        _firestore = firestore {
    _authSub = auth.authStateChanges().listen(_onAuthStateChanged);
  }

  /// Firebase'ga ulanmaydigan kontroller - widget testlari uchun.
  AuthController.disconnected({
    AuthStatus status = AuthStatus.unauthenticated,
    String? message,
  })  : _auth = null,
        _firestore = null {
    _status = status;
    _message = message;
  }

  AuthStatus get status => _status;
  AdminUser? get adminUser => _adminUser;

  /// Login sahifasida ko'rsatiladigan bir martalik xabar (masalan "siz admin emassiz").
  String? get message => _message;

  String get adminUid => _adminUser?.uid ?? _auth?.currentUser?.uid ?? '';

  void clearMessage() {
    if (_message == null) return;
    _message = null;
    notifyListeners();
  }

  Future<void> _onAuthStateChanged(User? user) async {
    final firestore = _firestore;
    if (firestore == null) return;

    final token = ++_resolveToken;

    if (user == null) {
      _adminUser = null;
      _setStatus(AuthStatus.unauthenticated);
      return;
    }

    _setStatus(AuthStatus.loading);

    try {
      final doc = await firestore.collection('users').doc(user.uid).get();

      // Bu natija eskirgan bo'lsa (yangi auth event kelgan bo'lsa) — tashlab yuboramiz.
      if (token != _resolveToken) return;

      // Profil hujjati bo'lsa — ism va rolni ko'rsatish uchun saqlaymiz.
      // Bo'lmasa ham kirishga to'sqinlik qilmaymiz.
      //
      // ROL TEKSHIRUVINI QAYTARISH KERAK BO'LSA shu yerga qo'shing:
      //   final admin = doc.exists
      //       ? AdminUser.fromFirestore(doc.data()!, user.uid)
      //       : null;
      //   if (admin == null || !admin.isAdminValid) {
      //     _adminUser = null;
      //     _message = 'Hisobingiz faol admin emas.';
      //     _status = AuthStatus.notAdmin;
      //     notifyListeners();
      //     await _auth?.signOut();
      //     return;
      //   }
      _adminUser =
          doc.exists ? AdminUser.fromFirestore(doc.data()!, user.uid) : null;

      _setStatus(AuthStatus.admin);
      AppLogger.logSuccess(
          'AUTH', 'Foydalanuvchi kirdi: ${_adminUser?.fullName ?? user.email}');
    } catch (e, stack) {
      if (token != _resolveToken) return;
      // Profilni o'qib bo'lmasa ham ilovaga kiritamiz.
      AppLogger.logError(
          'AUTH', 'users/${user.uid} profilini o‘qib bo‘lmadi', e, stack);
      _adminUser = null;
      _setStatus(AuthStatus.admin);
    }
  }

  Future<void> signOut() async {
    _message = null;
    await _auth?.signOut();
  }

  /// Admin hujjati o'zgargan bo'lsa qayta tekshirish uchun.
  Future<void> reload() => _onAuthStateChanged(_auth?.currentUser);

  void _setStatus(AuthStatus status) {
    if (_status == status) return;
    _status = status;
    notifyListeners();
  }

  @override
  void dispose() {
    _authSub?.cancel();
    super.dispose();
  }
}
