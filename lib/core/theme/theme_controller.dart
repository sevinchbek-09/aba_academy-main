import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../utils/app_logger.dart';

/// Ko'rinish rejimini (yorug'/qorong'i) o'qish va saqlash.
///
/// Loyihada lokal ma'lumotlar bazasi ishlatilmaydi (SharedPreferences ham),
/// shuning uchun tanlov Firestore'dagi `settings/appearance` hujjatida
/// saqlanadi va barcha qurilmalarda bir xil bo'ladi.
class ThemeController {
  final FirebaseFirestore _firestore;

  ThemeController(this._firestore);

  DocumentReference<Map<String, dynamic>> get _doc =>
      _firestore.collection('settings').doc('appearance');

  static ThemeMode parseMode(String? value) {
    switch (value) {
      case 'light':
        return ThemeMode.light;
      case 'system':
        return ThemeMode.system;
      case 'dark':
        return ThemeMode.dark;
      default:
        return ThemeMode.dark; // sukut bo'yicha qorong'i
    }
  }

  Stream<ThemeMode> watchMode() {
    return _doc
        .snapshots()
        .map((doc) => parseMode(doc.data()?['themeMode'] as String?))
        .handleError((Object error, StackTrace stack) {
      AppLogger.logWarning('THEME', 'Ko‘rinish sozlamasini o‘qib bo‘lmadi: $error');
    });
  }

  Future<void> setMode(ThemeMode mode) async {
    try {
      await _doc.set({'themeMode': mode.name}, SetOptions(merge: true));
      AppLogger.logSuccess('THEME', 'Ko‘rinish rejimi: ${mode.name}');
    } catch (e, stack) {
      AppLogger.logError('THEME', 'Rejimni saqlab bo‘lmadi', e, stack);
      rethrow;
    }
  }
}
