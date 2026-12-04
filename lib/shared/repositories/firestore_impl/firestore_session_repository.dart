import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../core/services/session_calculation_service.dart';
import '../../../core/utils/app_logger.dart';
import '../../models/session.dart';
import '../../models/session_student.dart';
import '../audit_log_repository.dart';
import '../session_repository.dart';

class FirestoreSessionRepository implements SessionRepository {
  final FirebaseFirestore _firestore;
  final AuditLogRepository _auditLogRepository;

  FirestoreSessionRepository(this._firestore, this._auditLogRepository);

  CollectionReference<Map<String, dynamic>> get _sessions =>
      _firestore.collection('sessions');

  // ---------------------------------------------------------------------------
  // O'qish
  // ---------------------------------------------------------------------------

  @override
  Stream<List<SessionModel>> getSessionsStream() {
    AppLogger.logAction('FIRESTORE', 'Listening to sessions stream');
    return _sessions.snapshots().map((snap) {
      AppLogger.logAction(
          'FIRESTORE', 'Sessions stream updated with ${snap.docs.length} docs');
      return snap.docs
          .map((doc) => SessionModel.fromFirestore(doc.data(), doc.id))
          .toList();
    }).handleError((error, stackTrace) {
      AppLogger.logError(
          'FIRESTORE', 'Error in sessions stream', error, stackTrace);
    });
  }

  @override
  Stream<List<SessionModel>> getSessionsInRangeStream(
      DateTime from, DateTime to) {
    AppLogger.logAction('FIRESTORE',
        'Listening to sessions between ${from.toIso8601String()} and ${to.toIso8601String()}');
    return _sessions
        .where('sessionDate', isGreaterThanOrEqualTo: Timestamp.fromDate(from))
        .where('sessionDate', isLessThan: Timestamp.fromDate(to))
        .snapshots()
        .map((snap) => snap.docs
            .map((doc) => SessionModel.fromFirestore(doc.data(), doc.id))
            .toList())
        .handleError((error, stackTrace) {
      AppLogger.logError(
          'FIRESTORE', 'Error in ranged sessions stream', error, stackTrace);
    });
  }

  @override
  Stream<List<SessionModel>> getSessionsForStudentStream(String studentId) {
    return _sessions
        .where('studentIds', arrayContains: studentId)
        .snapshots()
        .map((snap) => snap.docs
            .map((doc) => SessionModel.fromFirestore(doc.data(), doc.id))
            .toList())
        .handleError((error, stackTrace) {
      AppLogger.logError(
          'FIRESTORE', 'Error in student sessions stream', error, stackTrace);
    });
  }

  @override
  Stream<List<SessionModel>> getSessionsForTeacherStream(String teacherId) {
    return _sessions
        .where('teacherId', isEqualTo: teacherId)
        .snapshots()
        .map((snap) => snap.docs
            .map((doc) => SessionModel.fromFirestore(doc.data(), doc.id))
            .toList())
        .handleError((error, stackTrace) {
      AppLogger.logError(
          'FIRESTORE', 'Error in teacher sessions stream', error, stackTrace);
    });
  }

  @override
  Future<SessionTotals> getCompletedTotals() async {
    try {
      final snap = await _sessions
          .where('status', isEqualTo: SessionStatus.completed)
          .aggregate(
            sum('totalSessionPrice'),
            sum('teacherAmount'),
            sum('centerAmount'),
          )
          .get();

      return SessionTotals(
        totalPrice: (snap.getSum('totalSessionPrice') ?? 0).toInt(),
        teacherAmount: (snap.getSum('teacherAmount') ?? 0).toInt(),
        centerAmount: (snap.getSum('centerAmount') ?? 0).toInt(),
      );
    } catch (e, stack) {
      AppLogger.logError('FIRESTORE',
          'Failed to aggregate completed session totals', e, stack);
      rethrow;
    }
  }

  @override
  Future<List<SessionModel>> getSessions() async {
    try {
      final snap = await _sessions.get();
      AppLogger.logSuccess('FIRESTORE', 'Fetched ${snap.docs.length} sessions');
      return snap.docs
          .map((doc) => SessionModel.fromFirestore(doc.data(), doc.id))
          .toList();
    } catch (e, stack) {
      AppLogger.logError('FIRESTORE', 'Failed to fetch sessions', e, stack);
      rethrow;
    }
  }

  @override
  Future<List<SessionModel>> getCompletedSessions() async {
    try {
      final snap = await _sessions
          .where('status', isEqualTo: SessionStatus.completed)
          .get();
      AppLogger.logSuccess(
          'FIRESTORE', 'Fetched ${snap.docs.length} completed sessions');
      return snap.docs
          .map((doc) => SessionModel.fromFirestore(doc.data(), doc.id))
          .toList();
    } catch (e, stack) {
      AppLogger.logError(
          'FIRESTORE', 'Failed to fetch completed sessions', e, stack);
      rethrow;
    }
  }

  @override
  Stream<List<SessionStudent>> getPendingPaymentsStream() {
    return _firestore
        .collectionGroup('sessionStudents')
        .where('paymentDue', isEqualTo: true)
        .where('paymentCollected', isEqualTo: false)
        .orderBy('paymentDueAt', descending: true)
        .snapshots()
        .map((snap) => snap.docs
            .map((doc) => SessionStudent.fromFirestore(doc.data(), doc.id))
            .toList())
        .handleError((error, stackTrace) {
      AppLogger.logError(
          'FIRESTORE', 'Error in pending payments stream', error, stackTrace);
    });
  }

  @override
  Future<List<SessionStudent>> getSessionStudents(String sessionId) async {
    try {
      final snap =
          await _sessions.doc(sessionId).collection('sessionStudents').get();
      return snap.docs
          .map((doc) => SessionStudent.fromFirestore(doc.data(), doc.id))
          .toList();
    } catch (e, stack) {
      AppLogger.logError(
          'FIRESTORE', 'Failed to get session students', e, stack);
      rethrow;
    }
  }

  // ---------------------------------------------------------------------------
  // Yaratish / tahrirlash
  // ---------------------------------------------------------------------------

  @override
  Future<void> createSession({
    required SessionModel session,
    required List<SessionStudent> sessionStudents,
    required String adminUid,
  }) async {
    if (sessionStudents.isEmpty) {
      throw Exception('Kamida bitta o‘quvchi tanlanishi kerak.');
    }

    AppLogger.logAction('FIRESTORE',
        'Creating session (${sessionStudents.length} students) for teacher ${session.teacherNameSnapshot}');

    try {
      final assignmentId = await _resolveAssignmentId(
          lessonId: session.lessonId, teacherId: session.teacherId);

      await _assertNoConflicts(
        teacherId: session.teacherId,
        studentIds: sessionStudents.map((s) => s.studentId).toList(),
        roomId: session.roomId,
        start: session.startTime,
        end: session.endTime,
      );

      final docRef = _sessions.doc();
      final data = _buildSessionData(
        sessionId: docRef.id,
        session: session,
        sessionStudents: sessionStudents,
        assignmentId: assignmentId,
        adminUid: adminUid,
      );

      // Asosiy hujjat + sessionStudents bitta batch'da — yarim yozuv bo'lmaydi.
      final batch = _firestore.batch();
      batch.set(docRef, {
        ...data,
        'status': SessionStatus.planned,
        'financialApplied': false,
        'paymentCollected': false,
        'collectedAmount': 0,
        'cancellationReason': '',
        'createdAt': FieldValue.serverTimestamp(),
        'createdBy': adminUid,
      });
      _writeSessionStudents(batch, docRef, sessionStudents, session);

      await batch.commit();
      AppLogger.logSuccess('FIRESTORE', 'Session created: ${docRef.id}');

      await _auditLogRepository.logAction(
        adminId: adminUid,
        action: sessionStudents.length > 1
            ? 'CREATE_GROUP_SESSION'
            : 'CREATE_SESSION',
        collectionName: 'sessions',
        documentId: docRef.id,
        newData: data,
        reason: sessionStudents.length > 1
            ? 'Guruhli mashg‘ulot yaratildi: ${session.lessonNameSnapshot} (${sessionStudents.length} o‘quvchi)'
            : 'Yangi mashg‘ulot yaratildi: ${session.lessonNameSnapshot}',
      );
    } catch (e, stack) {
      AppLogger.logError('FIRESTORE', 'Failed to create session', e, stack);
      rethrow;
    }
  }

  @override
  Future<void> updateSession({
    required String sessionId,
    required SessionModel session,
    required List<SessionStudent> sessionStudents,
    required String adminUid,
  }) async {
    if (sessionStudents.isEmpty) {
      throw Exception('Kamida bitta o‘quvchi tanlanishi kerak.');
    }

    AppLogger.logAction('FIRESTORE', 'Updating session $sessionId');

    try {
      final docRef = _sessions.doc(sessionId);
      final existing = await docRef.get();
      if (!existing.exists) {
        throw Exception('Mashg‘ulot topilmadi.');
      }

      final oldData = existing.data()!;
      final currentStatus = oldData['status'] as String? ?? '';
      if (!SessionStatus.editable.contains(currentStatus)) {
        throw Exception(
            'Faqat rejalashtirilgan (PLANNED) mashg‘ulotni tahrirlash mumkin.');
      }

      final assignmentId = await _resolveAssignmentId(
          lessonId: session.lessonId, teacherId: session.teacherId);

      await _assertNoConflicts(
        teacherId: session.teacherId,
        studentIds: sessionStudents.map((s) => s.studentId).toList(),
        roomId: session.roomId,
        start: session.startTime,
        end: session.endTime,
        excludeSessionId: sessionId,
      );

      final data = _buildSessionData(
        sessionId: sessionId,
        session: session,
        sessionStudents: sessionStudents,
        assignmentId: assignmentId,
        adminUid: adminUid,
      );

      // Eski sessionStudents hujjatlarini almashtiramiz.
      final oldStudents =
          await docRef.collection('sessionStudents').get();

      final batch = _firestore.batch();
      batch.update(docRef, data);
      for (final doc in oldStudents.docs) {
        batch.delete(doc.reference);
      }
      _writeSessionStudents(batch, docRef, sessionStudents, session);

      await batch.commit();
      AppLogger.logSuccess('FIRESTORE', 'Session updated: $sessionId');

      await _auditLogRepository.logAction(
        adminId: adminUid,
        action: 'UPDATE_SESSION',
        collectionName: 'sessions',
        documentId: sessionId,
        oldData: oldData,
        newData: data,
        reason: 'Mashg‘ulot tahrirlandi: ${session.lessonNameSnapshot}',
      );
    } catch (e, stack) {
      AppLogger.logError(
          'FIRESTORE', 'Failed to update session $sessionId', e, stack);
      rethrow;
    }
  }

  /// Mashg'ulot hujjati uchun umumiy maydonlar (yaratish va tahrirlash uchun).
  ///
  /// Moliyaviy qiymatlar `sessionStudents` dan qayta hisoblanadi — UI'dan
  /// kelgan qiymatlarga ishonilmaydi.
  Map<String, dynamic> _buildSessionData({
    required String sessionId,
    required SessionModel session,
    required List<SessionStudent> sessionStudents,
    required String assignmentId,
    required String adminUid,
  }) {
    var totalSessionPrice = 0;
    var totalTeacherAmount = 0;
    var totalCenterAmount = 0;

    for (final ss in sessionStudents) {
      totalSessionPrice += ss.sessionPrice;
      final split = SessionCalculationService.calculateFinancialSplit(
        ss.sessionPrice,
        session.teacherPercentageSnapshot,
      );
      totalTeacherAmount += split['teacherAmount']!;
      totalCenterAmount += split['centerAmount']!;
    }

    final studentNames =
        sessionStudents.map((ss) => ss.studentNameSnapshot).toList();
    final displayStudentName = studentNames.length == 1
        ? studentNames.first
        : '${studentNames.first} +${studentNames.length - 1}';

    return {
      'id': sessionId,
      'studentLessonPackageId': sessionStudents.first.studentLessonPackageId,
      'lessonId': session.lessonId,
      'teacherLessonAssignmentId': assignmentId,
      'teacherId': session.teacherId,
      'studentId': sessionStudents.first.studentId,
      'lessonNameSnapshot': session.lessonNameSnapshot,
      'teacherNameSnapshot': session.teacherNameSnapshot,
      'studentNameSnapshot': displayStudentName,
      'sessionDate': Timestamp.fromDate(_dayStart(session.sessionDate)),
      'startDateTime': Timestamp.fromDate(session.startTime),
      'endDateTime': Timestamp.fromDate(session.endTime),
      'startTime': Timestamp.fromDate(session.startTime),
      'endTime': Timestamp.fromDate(session.endTime),
      'unitsCount': session.unitsCount,
      'unitDurationMinutesSnapshot': session.unitDurationMinutesSnapshot,
      'pricePerUnitSnapshot': sessionStudents.first.pricePerUnitSnapshot,
      'sessionDurationMinutes': session.sessionDurationMinutes,
      'sessionPrice': sessionStudents.first.sessionPrice,
      'teacherPercentageSnapshot': session.teacherPercentageSnapshot,
      'teacherAmount': totalTeacherAmount,
      'centerAmount': totalCenterAmount,
      'note': session.note.trim(),
      'roomId': session.roomId,
      'roomNameSnapshot': session.roomNameSnapshot,
      'studentIds': sessionStudents.map((ss) => ss.studentId).toList(),
      'studentCount': sessionStudents.length,
      'totalSessionPrice': totalSessionPrice,
      // Har bir o'quvchining o'z narxi - balans hisobi shu maydonga tayanadi.
      'studentPrices': {
        for (final ss in sessionStudents) ss.studentId: ss.sessionPrice,
      },
      'updatedAt': FieldValue.serverTimestamp(),
      'updatedBy': adminUid,
    };
  }

  void _writeSessionStudents(
    WriteBatch batch,
    DocumentReference<Map<String, dynamic>> sessionRef,
    List<SessionStudent> sessionStudents,
    SessionModel session,
  ) {
    for (final ss in sessionStudents) {
      final ssRef = sessionRef.collection('sessionStudents').doc();
      batch.set(ssRef, {
        'id': ssRef.id,
        'sessionId': sessionRef.id,
        'studentId': ss.studentId,
        'studentNameSnapshot': ss.studentNameSnapshot,
        'studentLessonPackageId': ss.studentLessonPackageId,
        'unitsCount': ss.unitsCount,
        'pricePerUnitSnapshot': ss.pricePerUnitSnapshot,
        'sessionPrice': ss.sessionPrice,
        'financialApplied': false,
        // To'lov holati: dars boshlanganda `paymentDue` true bo'ladi.
        'paymentDue': false,
        'paymentCollected': false,
        'collectedAmount': 0,
        // To'lov ro'yxatida mashg'ulotni qayta o'qimaslik uchun nusxa maydonlar.
        'lessonNameSnapshot': session.lessonNameSnapshot,
        'teacherNameSnapshot': session.teacherNameSnapshot,
        'sessionStartTime': Timestamp.fromDate(session.startTime),
        'createdAt': FieldValue.serverTimestamp(),
      });
    }
  }

  Future<String> _resolveAssignmentId({
    required String lessonId,
    required String teacherId,
  }) async {
    final assignSnap = await _firestore
        .collection('teacherLessonAssignments')
        .where('lessonId', isEqualTo: lessonId)
        .where('teacherId', isEqualTo: teacherId)
        .where('isActive', isEqualTo: true)
        .limit(1)
        .get();

    if (assignSnap.docs.isEmpty) {
      throw Exception('O‘qituvchi ushbu darsga biriktirilmagan.');
    }
    return assignSnap.docs.first.id;
  }

  // ---------------------------------------------------------------------------
  // Status o'zgarishlari
  // ---------------------------------------------------------------------------

  @override
  Future<void> completeSessionTransaction(
      String sessionId, String adminUid) async {
    AppLogger.logAction(
        'FIRESTORE', 'Completing session transaction for $sessionId');
    final sessionRef = _sessions.doc(sessionId);

    try {
      // Transaction ichida query bajarib bo'lmaydi — sub-collection
      // ro'yxatini oldindan o'qib olamiz.
      final ssSnap = await sessionRef.collection('sessionStudents').get();
      final studentRefs = ssSnap.docs
          .map((d) => (
                ref: d.reference,
                data: d.data(),
              ))
          .toList();

      final String? errorMsg =
          await _firestore.runTransaction((transaction) async {
        final sessionDoc = await transaction.get(sessionRef);
        if (!sessionDoc.exists) {
          return 'Mashg‘ulot topilmadi.';
        }

        final sessionData = sessionDoc.data()!;
        final status = sessionData['status'];

        // Idempotent: allaqachon yakunlangan bo'lsa hech narsa qilmaymiz.
        if (status == SessionStatus.completed &&
            sessionData['financialApplied'] == true) {
          return null;
        }
        if (status == SessionStatus.cancelled) {
          return 'Bekor qilingan mashg‘ulotni yakunlab bo‘lmaydi.';
        }
        if (status == SessionStatus.rescheduled) {
          return 'Ko‘chirilgan mashg‘ulotni yakunlab bo‘lmaydi.';
        }

        if (studentRefs.isNotEmpty) {
          // 1-faza: barcha paketlarni o'qish (Firestore transaction talabi).
          final updates = <({
            DocumentReference<Map<String, dynamic>> pkgRef,
            Map<String, dynamic> pkgData,
            DocumentReference<Map<String, dynamic>> ssRef,
            int unitsCount,
          })>[];

          for (final item in studentRefs) {
            final pkgId = (item.data['studentLessonPackageId'] ?? '') as String;
            final unitsCount = (item.data['unitsCount'] ?? 1) as int;
            final studentName = item.data['studentNameSnapshot'] ?? '';

            if (pkgId.isEmpty) {
              return 'Ushbu mashg‘ulotga dars paketi biriktirilmagan: $studentName.';
            }

            final pkgRef =
                _firestore.collection('studentLessonPackages').doc(pkgId);
            final pkgDoc = await transaction.get(pkgRef);
            if (!pkgDoc.exists) {
              return 'Dars paketi topilmadi: $studentName.';
            }

            final pkgData = pkgDoc.data()!;
            final remainingUnits = (pkgData['remainingUnits'] ?? 0) as int;
            if (remainingUnits < unitsCount) {
              return '$studentName paketida yetarli dars soati qolmagan ($remainingUnits < $unitsCount).';
            }

            updates.add((
              pkgRef: pkgRef,
              pkgData: pkgData,
              ssRef: item.ref,
              unitsCount: unitsCount,
            ));
          }

          // 2-faza: yozish.
          for (final u in updates) {
            _applyPackageUsage(
              transaction: transaction,
              pkgRef: u.pkgRef,
              pkgData: u.pkgData,
              unitsCount: u.unitsCount,
              adminUid: adminUid,
            );
            transaction.update(u.ssRef, {
              'financialApplied': true,
              // Dars yakunlandi — pul olinishi kerak (boshlash bosilmagan
              // bo'lsa ham to'lovlar ro'yxatiga tushadi).
              'paymentDue': true,
              'paymentDueAt': FieldValue.serverTimestamp(),
            });
          }
        } else {
          // Eski (sub-collection'siz) mashg'ulotlar uchun.
          final packageId = sessionData['studentLessonPackageId'] as String?;
          if (packageId == null || packageId.isEmpty) {
            return 'Ushbu mashg‘ulotga dars paketi biriktirilmagan.';
          }

          final pkgRef =
              _firestore.collection('studentLessonPackages').doc(packageId);
          final pkgDoc = await transaction.get(pkgRef);
          if (!pkgDoc.exists) {
            return 'Dars paketi topilmadi.';
          }

          final pkgData = pkgDoc.data()!;
          final unitsCount = (sessionData['unitsCount'] ?? 1) as int;
          final remainingUnits = (pkgData['remainingUnits'] ?? 0) as int;
          if (remainingUnits < unitsCount) {
            return 'Paketda yetarli dars soati qolmagan.';
          }

          _applyPackageUsage(
            transaction: transaction,
            pkgRef: pkgRef,
            pkgData: pkgData,
            unitsCount: unitsCount,
            adminUid: adminUid,
          );
        }

        transaction.update(sessionRef, {
          'status': SessionStatus.completed,
          'financialApplied': true,
          'completedAt': FieldValue.serverTimestamp(),
          'completedBy': adminUid,
          'statusChangedAt': FieldValue.serverTimestamp(),
          'statusChangedBy': adminUid,
          'updatedAt': FieldValue.serverTimestamp(),
          'updatedBy': adminUid,
        });

        return null;
      });

      if (errorMsg != null) {
        throw Exception(errorMsg);
      }

      AppLogger.logSuccess(
          'FIRESTORE', 'Session completed successfully: $sessionId');

      await _auditLogRepository.logAction(
        adminId: adminUid,
        action: 'COMPLETE_SESSION',
        collectionName: 'sessions',
        documentId: sessionId,
        newData: {'status': SessionStatus.completed, 'financialApplied': true},
        reason: 'Mashg‘ulot yakunlandi (COMPLETED)',
      );
    } catch (e, stack) {
      AppLogger.logError('FIRESTORE',
          'Failed completeSessionTransaction for $sessionId', e, stack);
      rethrow;
    }
  }

  void _applyPackageUsage({
    required Transaction transaction,
    required DocumentReference<Map<String, dynamic>> pkgRef,
    required Map<String, dynamic> pkgData,
    required int unitsCount,
    required String adminUid,
  }) {
    final newUsedUnits = ((pkgData['usedUnits'] ?? 0) as int) + unitsCount;
    final newRemainingUnits =
        ((pkgData['remainingUnits'] ?? 0) as int) - unitsCount;

    transaction.update(pkgRef, {
      'usedUnits': newUsedUnits,
      'remainingUnits': newRemainingUnits,
      'status': newRemainingUnits <= 0 ? 'COMPLETED' : pkgData['status'],
      'updatedAt': FieldValue.serverTimestamp(),
      'updatedBy': adminUid,
    });
  }

  @override
  Future<void> cancelCompletedSessionTransaction(
      String sessionId, String reason, String adminUid) async {
    AppLogger.logAction('FIRESTORE',
        'Cancelling session $sessionId. Reason: ${reason.trim()}');
    final sessionRef = _sessions.doc(sessionId);

    try {
      final ssSnap = await sessionRef.collection('sessionStudents').get();
      final studentRefs = ssSnap.docs
          .map((d) => (ref: d.reference, data: d.data()))
          .toList();

      await _firestore.runTransaction((transaction) async {
        final sessionDoc = await transaction.get(sessionRef);
        if (!sessionDoc.exists) {
          throw Exception('Mashg‘ulot topilmadi.');
        }

        final sessionData = sessionDoc.data()!;

        // Allaqachon bekor qilingan bo'lsa — qayta qaytarish yo'q (idempotent).
        if (sessionData['status'] == SessionStatus.cancelled) {
          return;
        }

        final wasApplied = sessionData['financialApplied'] == true;

        if (wasApplied) {
          if (studentRefs.isNotEmpty) {
            final restores = <({
              DocumentReference<Map<String, dynamic>> pkgRef,
              Map<String, dynamic> pkgData,
              DocumentReference<Map<String, dynamic>> ssRef,
              int unitsCount,
            })>[];

            for (final item in studentRefs) {
              final pkgId = (item.data['studentLessonPackageId'] ?? '') as String;
              final unitsCount = (item.data['unitsCount'] ?? 1) as int;
              if (pkgId.isEmpty) continue;

              final pkgRef =
                  _firestore.collection('studentLessonPackages').doc(pkgId);
              final pkgDoc = await transaction.get(pkgRef);
              if (!pkgDoc.exists) continue;

              restores.add((
                pkgRef: pkgRef,
                pkgData: pkgDoc.data()!,
                ssRef: item.ref,
                unitsCount: unitsCount,
              ));
            }

            for (final r in restores) {
              _restorePackageUsage(
                transaction: transaction,
                pkgRef: r.pkgRef,
                pkgData: r.pkgData,
                unitsCount: r.unitsCount,
                adminUid: adminUid,
              );
            }
            for (final item in studentRefs) {
              transaction.update(item.ref, {
                'financialApplied': false,
                // Bekor qilingan dars uchun pul kutilmaydi (allaqachon
                // olingan to'lov `paymentCollected` da qoladi).
                'paymentDue': false,
              });
            }
          } else {
            final packageId = sessionData['studentLessonPackageId'] as String?;
            if (packageId != null && packageId.isNotEmpty) {
              final pkgRef =
                  _firestore.collection('studentLessonPackages').doc(packageId);
              final pkgDoc = await transaction.get(pkgRef);
              if (pkgDoc.exists) {
                _restorePackageUsage(
                  transaction: transaction,
                  pkgRef: pkgRef,
                  pkgData: pkgDoc.data()!,
                  unitsCount: (sessionData['unitsCount'] ?? 1) as int,
                  adminUid: adminUid,
                );
              }
            }
          }
        }

        transaction.update(sessionRef, {
          'status': SessionStatus.cancelled,
          'financialApplied': false,
          'cancelledAt': FieldValue.serverTimestamp(),
          'cancellationReason': reason.trim(),
          'statusChangedAt': FieldValue.serverTimestamp(),
          'statusChangedBy': adminUid,
          'updatedAt': FieldValue.serverTimestamp(),
          'updatedBy': adminUid,
        });
      });

      AppLogger.logSuccess('FIRESTORE', 'Session cancelled: $sessionId');

      await _auditLogRepository.logAction(
        adminId: adminUid,
        action: 'CANCEL_SESSION',
        collectionName: 'sessions',
        documentId: sessionId,
        newData: {
          'status': SessionStatus.cancelled,
          'financialApplied': false,
          'reason': reason.trim(),
        },
        reason: 'Mashg‘ulot bekor qilindi. Sabab: ${reason.trim()}',
      );
    } catch (e, stack) {
      AppLogger.logError('FIRESTORE',
          'Failed cancelCompletedSessionTransaction for $sessionId', e, stack);
      rethrow;
    }
  }

  void _restorePackageUsage({
    required Transaction transaction,
    required DocumentReference<Map<String, dynamic>> pkgRef,
    required Map<String, dynamic> pkgData,
    required int unitsCount,
    required String adminUid,
  }) {
    final restoredUsedUnits =
        (((pkgData['usedUnits'] ?? 0) as int) - unitsCount).clamp(0, 1 << 30);
    final restoredRemainingUnits =
        ((pkgData['remainingUnits'] ?? 0) as int) + unitsCount;

    transaction.update(pkgRef, {
      'usedUnits': restoredUsedUnits,
      'remainingUnits': restoredRemainingUnits,
      'status': 'ACTIVE',
      'updatedAt': FieldValue.serverTimestamp(),
      'updatedBy': adminUid,
    });
  }

  @override
  Future<void> changeSessionStatus(
      String sessionId, String status, String adminUid) async {
    if (!SessionStatus.all.contains(status)) {
      throw Exception('Noma’lum status: $status');
    }

    AppLogger.logAction(
        'FIRESTORE', 'Changing session $sessionId status to $status');

    if (status == SessionStatus.completed) {
      return completeSessionTransaction(sessionId, adminUid);
    }
    if (status == SessionStatus.cancelled) {
      return cancelCompletedSessionTransaction(
          sessionId, 'Admin statusni o‘zgartirdi', adminUid);
    }

    try {
      await _sessions.doc(sessionId).update({
        'status': status,
        'statusChangedAt': FieldValue.serverTimestamp(),
        'statusChangedBy': adminUid,
        'updatedAt': FieldValue.serverTimestamp(),
        'updatedBy': adminUid,
      });

      await _auditLogRepository.logAction(
        adminId: adminUid,
        action: 'CHANGE_STATUS',
        collectionName: 'sessions',
        documentId: sessionId,
        newData: {'status': status},
        reason: 'Mashg‘ulot statusi o‘zgartirildi: $status',
      );
    } catch (e, stack) {
      AppLogger.logError('FIRESTORE',
          'Failed changeSessionStatus for $sessionId to $status', e, stack);
      rethrow;
    }
  }

  @override
  Future<void> startSession(String sessionId, String adminUid) async {
    AppLogger.logAction('FIRESTORE', 'Starting session $sessionId');
    final sessionRef = _sessions.doc(sessionId);

    try {
      // Transaction ichida query bajarib bo'lmaydi — a'zolar ro'yxatini
      // oldindan o'qib olamiz.
      final ssSnap = await sessionRef.collection('sessionStudents').get();

      await _firestore.runTransaction((transaction) async {
        final doc = await transaction.get(sessionRef);
        if (!doc.exists) {
          throw Exception('Mashg‘ulot topilmadi.');
        }
        final status = doc.data()?['status'] ?? '';
        if (status == SessionStatus.inProgress) return; // idempotent
        if (status != SessionStatus.planned) {
          throw Exception(
              'Faqat rejalashtirilgan (PLANNED) darsni boshlash mumkin.');
        }

        transaction.update(sessionRef, {
          'status': SessionStatus.inProgress,
          'startedAt': FieldValue.serverTimestamp(),
          'startedBy': adminUid,
          'statusChangedAt': FieldValue.serverTimestamp(),
          'statusChangedBy': adminUid,
          'updatedAt': FieldValue.serverTimestamp(),
          'updatedBy': adminUid,
        });

        // Dars boshlandi — har bir o'quvchi uchun to'lov "kutilmoqda"
        // holatiga o'tadi va to'lovlar ro'yxatida ko'rinadi.
        for (final ssDoc in ssSnap.docs) {
          if (ssDoc.data()['paymentCollected'] == true) continue;
          transaction.update(ssDoc.reference, {
            'paymentDue': true,
            'paymentDueAt': FieldValue.serverTimestamp(),
          });
        }
      });

      await _auditLogRepository.logAction(
        adminId: adminUid,
        action: 'START_SESSION',
        collectionName: 'sessions',
        documentId: sessionId,
        newData: {'status': SessionStatus.inProgress},
        reason: 'Mashg‘ulot boshlandi (IN_PROGRESS)',
      );
    } catch (e, stack) {
      AppLogger.logError(
          'FIRESTORE', 'Failed to start session $sessionId', e, stack);
      rethrow;
    }
  }

  @override
  Future<void> markPaymentCollected({
    required String sessionId,
    required int amount,
    required String adminUid,
  }) async {
    if (amount <= 0) {
      throw Exception('To‘lov summasi musbat bo‘lishi kerak.');
    }

    try {
      await _sessions.doc(sessionId).update({
        'paymentCollected': true,
        'collectedAmount': amount,
        'paymentCollectedAt': FieldValue.serverTimestamp(),
        'paymentCollectedBy': adminUid,
        'updatedAt': FieldValue.serverTimestamp(),
        'updatedBy': adminUid,
      });

      await _auditLogRepository.logAction(
        adminId: adminUid,
        action: 'COLLECT_SESSION_PAYMENT',
        collectionName: 'sessions',
        documentId: sessionId,
        newData: {'paymentCollected': true, 'collectedAmount': amount},
        reason: 'Mashg‘ulot uchun $amount so‘m qabul qilindi',
      );
    } catch (e, stack) {
      AppLogger.logError('FIRESTORE',
          'Failed markPaymentCollected for $sessionId', e, stack);
      rethrow;
    }
  }

  @override
  Future<void> collectStudentPayment({
    required String sessionId,
    required String sessionStudentId,
    required int amount,
    required String paymentMethod,
    required String adminUid,
    String note = '',
  }) async {
    if (amount <= 0) {
      throw Exception('To‘lov summasi musbat bo‘lishi kerak.');
    }

    AppLogger.logAction('FIRESTORE',
        'Collecting $amount from sessionStudent $sessionStudentId (session $sessionId)');

    final sessionRef = _sessions.doc(sessionId);
    final ssRef = sessionRef.collection('sessionStudents').doc(sessionStudentId);
    final paymentRef = _firestore.collection('studentPayments').doc();

    try {
      // Transaction ichida query bo'lmaydi — boshqa a'zolarni oldindan o'qiymiz
      // (mashg'ulot to'liq to'langanini aniqlash uchun).
      final othersSnap = await sessionRef.collection('sessionStudents').get();

      final collected = await _firestore.runTransaction<bool>((transaction) async {
        final ssDoc = await transaction.get(ssRef);
        if (!ssDoc.exists) {
          throw Exception('O‘quvchi yozuvi topilmadi.');
        }

        final ssData = ssDoc.data()!;
        // Idempotent: pul allaqachon olingan bo'lsa qayta yozmaymiz.
        if (ssData['paymentCollected'] == true) return false;

        final sessionDoc = await transaction.get(sessionRef);
        if (!sessionDoc.exists) {
          throw Exception('Mashg‘ulot topilmadi.');
        }
        final sessionData = sessionDoc.data()!;

        final studentId = (ssData['studentId'] ?? '') as String;
        final studentName = (ssData['studentNameSnapshot'] ?? '') as String;
        final lessonName = (sessionData['lessonNameSnapshot'] ?? '') as String;

        // 1. Kassa yozuvi — o'quvchi balansi shu yozuvlardan hisoblanadi.
        transaction.set(paymentRef, {
          'id': paymentRef.id,
          'studentId': studentId,
          'studentName': studentName,
          'amount': amount,
          'paymentMethod': paymentMethod,
          'paymentDate': Timestamp.fromDate(DateTime.now()),
          'note': note.trim().isEmpty
              ? 'Dars uchun to‘lov: $lessonName'
              : note.trim(),
          'sessionId': sessionId,
          'createdAt': FieldValue.serverTimestamp(),
          'createdBy': adminUid,
        });

        // 2. A'zoning to'lov holati.
        transaction.update(ssRef, {
          'paymentDue': true,
          'paymentCollected': true,
          'collectedAmount': amount,
          'paymentCollectedAt': FieldValue.serverTimestamp(),
          'paymentCollectedBy': adminUid,
          'studentPaymentId': paymentRef.id,
        });

        // 3. Mashg'ulotning umumiy to'lov holati.
        final allOthersPaid = othersSnap.docs
            .where((d) => d.id != sessionStudentId)
            .every((d) => d.data()['paymentCollected'] == true);

        transaction.update(sessionRef, {
          'collectedAmount':
              ((sessionData['collectedAmount'] ?? 0) as int) + amount,
          'paymentCollected': allOthersPaid,
          'updatedAt': FieldValue.serverTimestamp(),
          'updatedBy': adminUid,
        });

        return true;
      });

      if (!collected) {
        AppLogger.logWarning('FIRESTORE',
            'Payment for sessionStudent $sessionStudentId was already collected');
        return;
      }

      AppLogger.logSuccess(
          'FIRESTORE', 'Payment collected: ${paymentRef.id} ($amount)');

      await _auditLogRepository.logAction(
        adminId: adminUid,
        action: 'COLLECT_SESSION_PAYMENT',
        collectionName: 'sessions',
        documentId: sessionId,
        newData: {
          'sessionStudentId': sessionStudentId,
          'studentPaymentId': paymentRef.id,
          'amount': amount,
          'paymentMethod': paymentMethod,
        },
        reason: 'Mashg‘ulot uchun $amount so‘m qabul qilindi',
      );
    } catch (e, stack) {
      AppLogger.logError('FIRESTORE',
          'Failed collectStudentPayment for $sessionStudentId', e, stack);
      rethrow;
    }
  }

  // ---------------------------------------------------------------------------
  // Ko'chirish
  // ---------------------------------------------------------------------------

  @override
  Future<void> rescheduleSession({
    required String oldSessionId,
    required DateTime newStartTime,
    required DateTime newEndTime,
    required DateTime newSessionDate,
    required String reason,
    required String adminUid,
  }) async {
    AppLogger.logAction('FIRESTORE', 'Rescheduling session $oldSessionId');
    final oldSessionRef = _sessions.doc(oldSessionId);
    final newSessionRef = _sessions.doc();

    try {
      final oldDoc = await oldSessionRef.get();
      if (!oldDoc.exists) {
        throw Exception('Eski mashg‘ulot topilmadi.');
      }

      final oldData = oldDoc.data()!;
      final oldStatus = oldData['status'] as String? ?? '';
      if (!SessionStatus.reschedulable.contains(oldStatus)) {
        throw Exception(
            'Faqat PLANNED, IN_PROGRESS yoki MISSED holatidagi darslarni ko‘chirish mumkin.');
      }

      final studentIds = _extractStudentIds(oldData);

      // Konflikt tekshiruvi transaction'dan tashqarida — Firestore klient SDK
      // transaction ichida query bajarishga ruxsat bermaydi.
      await _assertNoConflicts(
        teacherId: (oldData['teacherId'] ?? '') as String,
        studentIds: studentIds,
        roomId: (oldData['roomId'] ?? '') as String,
        start: newStartTime,
        end: newEndTime,
        excludeSessionId: oldSessionId,
      );

      final oldStudents =
          await oldSessionRef.collection('sessionStudents').get();

      await _firestore.runTransaction((transaction) async {
        final freshOldDoc = await transaction.get(oldSessionRef);
        final freshStatus = freshOldDoc.data()?['status'] as String? ?? '';
        if (!SessionStatus.reschedulable.contains(freshStatus)) {
          throw Exception(
              'Mashg‘ulot holati o‘zgarib ketgan, ko‘chirib bo‘lmaydi.');
        }

        final newSessionData = Map<String, dynamic>.from(freshOldDoc.data()!)
          ..['id'] = newSessionRef.id
          ..['status'] = SessionStatus.planned
          ..['sessionDate'] = Timestamp.fromDate(_dayStart(newSessionDate))
          ..['startDateTime'] = Timestamp.fromDate(newStartTime)
          ..['endDateTime'] = Timestamp.fromDate(newEndTime)
          ..['startTime'] = Timestamp.fromDate(newStartTime)
          ..['endTime'] = Timestamp.fromDate(newEndTime)
          ..['financialApplied'] = false
          ..['paymentCollected'] = false
          ..['collectedAmount'] = 0
          ..['createdAt'] = FieldValue.serverTimestamp()
          ..['updatedAt'] = FieldValue.serverTimestamp()
          ..['createdBy'] = adminUid
          ..['updatedBy'] = adminUid
          ..['rescheduledFromSessionId'] = oldSessionId;

        for (final key in const [
          'startedAt',
          'startedBy',
          'completedAt',
          'completedBy',
          'cancelledAt',
          'cancellationReason',
          'rescheduledToSessionId',
          'rescheduledAt',
          'rescheduledBy',
          'rescheduleReason',
          'paymentCollectedAt',
          'paymentCollectedBy',
        ]) {
          newSessionData.remove(key);
        }

        transaction.set(newSessionRef, newSessionData);

        // Sub-collection nusxasi ham shu transaction ichida.
        for (final ssDoc in oldStudents.docs) {
          final newSsRef = newSessionRef.collection('sessionStudents').doc();
          transaction.set(newSsRef, {
            ...ssDoc.data(),
            'id': newSsRef.id,
            'sessionId': newSessionRef.id,
            'financialApplied': false,
            // Yangi dars — to'lov holati noldan boshlanadi.
            'paymentDue': false,
            'paymentDueAt': null,
            'paymentCollected': false,
            'collectedAmount': 0,
            'paymentCollectedAt': null,
            'paymentCollectedBy': null,
            'studentPaymentId': null,
            'sessionStartTime': Timestamp.fromDate(newStartTime),
            'createdAt': FieldValue.serverTimestamp(),
          });
        }

        transaction.update(oldSessionRef, {
          'status': SessionStatus.rescheduled,
          'rescheduledToSessionId': newSessionRef.id,
          'rescheduledAt': FieldValue.serverTimestamp(),
          'rescheduledBy': adminUid,
          'rescheduleReason': reason.trim(),
          'statusChangedAt': FieldValue.serverTimestamp(),
          'statusChangedBy': adminUid,
          'updatedAt': FieldValue.serverTimestamp(),
          'updatedBy': adminUid,
        });
      });

      AppLogger.logSuccess('FIRESTORE',
          'Session $oldSessionId rescheduled to ${newSessionRef.id}');

      await _auditLogRepository.logAction(
        adminId: adminUid,
        action: 'RESCHEDULE_SESSION',
        collectionName: 'sessions',
        documentId: oldSessionId,
        newData: {
          'status': SessionStatus.rescheduled,
          'rescheduledToSessionId': newSessionRef.id,
        },
        reason: 'Mashg‘ulot ko‘chirildi. Sabab: ${reason.trim()}',
      );
    } catch (e, stack) {
      AppLogger.logError('FIRESTORE', 'Failed rescheduleSession', e, stack);
      rethrow;
    }
  }

  // ---------------------------------------------------------------------------
  // Konflikt tekshiruvi
  // ---------------------------------------------------------------------------

  /// O'qituvchi / xona / o'quvchilar bo'yicha vaqt to'qnashuvini tekshiradi.
  ///
  /// So'rovlar faqat mashg'ulot kuni bilan cheklanadi — butun `sessions`
  /// kolleksiyasi o'qilmaydi.
  Future<void> _assertNoConflicts({
    required String teacherId,
    required List<String> studentIds,
    required String roomId,
    required DateTime start,
    required DateTime end,
    String? excludeSessionId,
  }) async {
    final dayStart = Timestamp.fromDate(_dayStart(start));
    final dayEnd =
        Timestamp.fromDate(_dayStart(start).add(const Duration(days: 1)));

    Query<Map<String, dynamic>> dayQuery() => _sessions
        .where('sessionDate', isGreaterThanOrEqualTo: dayStart)
        .where('sessionDate', isLessThan: dayEnd);

    bool conflicts(SessionModel s) {
      if (s.id == excludeSessionId) return false;
      if (!SessionStatus.occupying.contains(s.status)) return false;
      return SessionCalculationService.checkTimeOverlap(
        startA: start,
        endA: end,
        startB: s.startTime,
        endB: s.endTime,
      );
    }

    Future<void> check(
      Query<Map<String, dynamic>> query,
      String errorMessage,
    ) async {
      final snap = await query.get();
      for (final doc in snap.docs) {
        final session = SessionModel.fromFirestore(doc.data(), doc.id);
        if (conflicts(session)) {
          throw Exception(errorMessage);
        }
      }
    }

    if (teacherId.isNotEmpty) {
      await check(
        dayQuery().where('teacherId', isEqualTo: teacherId),
        'O‘qituvchi ushbu vaqtda band.',
      );
    }

    if (roomId.isNotEmpty) {
      await check(
        dayQuery().where('roomId', isEqualTo: roomId),
        'Bu xona tanlangan vaqtda band.',
      );
    }

    for (final studentId in studentIds) {
      if (studentId.isEmpty) continue;

      await check(
        dayQuery().where('studentIds', arrayContains: studentId),
        'O‘quvchi ushbu vaqtda band.',
      );

      // Eski hujjatlarda `studentIds` massivi bo'lmasligi mumkin.
      final legacySnap =
          await dayQuery().where('studentId', isEqualTo: studentId).get();
      for (final doc in legacySnap.docs) {
        final data = doc.data();
        final ids = data['studentIds'];
        if (ids is List && ids.contains(studentId)) continue; // yuqorida tekshirildi
        if (conflicts(SessionModel.fromFirestore(data, doc.id))) {
          throw Exception('O‘quvchi ushbu vaqtda band.');
        }
      }
    }
  }

  List<String> _extractStudentIds(Map<String, dynamic> data) {
    final raw = data['studentIds'];
    if (raw is List && raw.isNotEmpty) return raw.cast<String>();
    final single = (data['studentId'] ?? '') as String;
    return single.isEmpty ? const [] : [single];
  }

  DateTime _dayStart(DateTime date) =>
      DateTime(date.year, date.month, date.day);
}
