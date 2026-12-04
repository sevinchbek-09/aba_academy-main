import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../shared/models/session.dart';
import '../../shared/repositories/session_repository.dart';
import '../../core/utils/app_logger.dart';

class SessionStatusAutomationService {
  final FirebaseFirestore _firestore;
  final SessionRepository _sessionRepository;
  Timer? _timer;

  SessionStatusAutomationService(this._firestore, this._sessionRepository);

  /// Bir necha admin bir vaqtda ochib turganda tekshiruv takrorlanmasligi
  /// uchun umumiy "qulf" hujjati.
  static const _lockPath = 'settings/automation';
  static const _minInterval = Duration(seconds: 55);

  void startPeriodicCheck(String adminUid) {
    _timer?.cancel();
    AppLogger.logAction('AUTOMATION', 'Starting periodic status automation checks for admin $adminUid');
    // Run immediately, then run every 60 seconds
    runCheck(adminUid);
    _timer = Timer.periodic(const Duration(minutes: 1), (timer) {
      runCheck(adminUid);
    });
  }

  void stopPeriodicCheck() {
    AppLogger.logAction('AUTOMATION', 'Stopping periodic status automation checks');
    _timer?.cancel();
    _timer = null;
  }

  /// Statuslarni avtomatik yangilaydi.
  ///
  /// - `IN_PROGRESS` + (endTime + 20 daq) o'tgan  -> `COMPLETED`
  /// - `PLANNED` + endTime o'tgan                 -> `MISSED`
  ///
  /// Faqat vaqti o'tgan mashg'ulotlar so'raladi va bir daqiqada bitta
  /// klientgina bajaradi (umumiy qulf).
  Future<void> runCheck(String adminUid) async {
    try {
      final now = DateTime.now();

      if (!await _tryAcquireRunSlot(now, adminUid)) {
        return;
      }

      AppLogger.logAction(
          'AUTOMATION', 'Running automatic session status check');

      // Faqat tugash vaqti o'tgan mashg'ulotlar - butun kolleksiya emas.
      final querySnap = await _firestore
          .collection('sessions')
          .where('status', whereIn: ['PLANNED', 'IN_PROGRESS'])
          .where('endTime', isLessThanOrEqualTo: Timestamp.fromDate(now))
          .get();

      for (final doc in querySnap.docs) {
        final session = SessionModel.fromFirestore(doc.data(), doc.id);

        if (session.status == 'IN_PROGRESS') {
          // Vaqti tugadi — admin "yakunlash" ni bosmagan bo'lsa ham
          // avtomatik yakunlanadi va to'lov kutilayotganlar ro'yxatiga tushadi.
          AppLogger.logAction('AUTOMATION',
              'Auto-completing session ${session.id} (end time reached)');
          await _sessionRepository.completeSessionTransaction(
              session.id, adminUid);
        } else if (session.status == 'PLANNED' && now.isAfter(session.endTime)) {
          AppLogger.logAction(
              'AUTOMATION', 'Auto-marking session ${session.id} as MISSED');
          await _sessionRepository.changeSessionStatus(
              session.id, 'MISSED', adminUid);
        }
      }
    } catch (e, stack) {
      AppLogger.logError(
          'AUTOMATION', 'Error in automatic status check', e, stack);
    }
  }

  /// Oxirgi tekshiruvdan [_minInterval] o'tgan bo'lsa `true` qaytaradi va
  /// qulfni egallaydi. Aks holda `false` - boshqa klient allaqachon bajargan.
  Future<bool> _tryAcquireRunSlot(DateTime now, String adminUid) async {
    final lockRef = _firestore.doc(_lockPath);
    try {
      return await _firestore.runTransaction<bool>((transaction) async {
        final doc = await transaction.get(lockRef);
        final lastRunAt = doc.data()?['lastRunAt'];
        if (lastRunAt is Timestamp &&
            now.difference(lastRunAt.toDate()) < _minInterval) {
          return false;
        }

        transaction.set(
          lockRef,
          {
            'lastRunAt': Timestamp.fromDate(now),
            'lastRunBy': adminUid,
          },
          SetOptions(merge: true),
        );
        return true;
      });
    } catch (e, stack) {
      // Qulfni olishda xatolik bo'lsa tekshiruvni o'tkazib yuboramiz -
      // keyingi urinishda qayta bajariladi.
      AppLogger.logError(
          'AUTOMATION', 'Failed to acquire automation lock', e, stack);
      return false;
    }
  }
}
