import 'package:cloud_firestore/cloud_firestore.dart';

class SessionModel {
  final String id;
  final String studentLessonPackageId;
  final String lessonId;
  final String teacherLessonAssignmentId;
  final String teacherId;
  final String studentId;
  final String lessonNameSnapshot;
  final String teacherNameSnapshot;
  final String studentNameSnapshot;
  final DateTime sessionDate;
  final DateTime startTime;
  final DateTime endTime;
  final int unitsCount;
  final String status;
  final int unitDurationMinutesSnapshot;
  final int pricePerUnitSnapshot;
  final int sessionDurationMinutes;
  final int sessionPrice;
  final int teacherPercentageSnapshot;
  final int teacherAmount;
  final int centerAmount;

  /// Paketdan dars soatlari yechib olinganini bildiradi
  /// (`completeSessionTransaction` o'rnatadi, bekor qilinganda qaytariladi).
  ///
  /// DIQQAT: bu to'lov qabul qilinganini BILDIRMAYDI — buning uchun
  /// [paymentCollected] ishlatiladi.
  final bool financialApplied;

  /// O'quvchidan shu mashg'ulot uchun pul qabul qilinganini bildiradi.
  final bool paymentCollected;

  /// Qabul qilingan summa (so'm).
  final int collectedAmount;

  final String note;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final DateTime? completedAt;
  final DateTime? cancelledAt;
  final String cancellationReason;

  // New Trace fields for Rescheduling and Automation
  final DateTime? startedAt;
  final String? startedBy;
  final String? completedBy;
  final DateTime? rescheduledAt;
  final String? rescheduledBy;
  final String? rescheduleReason;
  final String? rescheduledFromSessionId;
  final String? rescheduledToSessionId;
  final DateTime? statusChangedAt;
  final String? statusChangedBy;

  // Room and Group Session fields
  final String roomId;
  final String roomNameSnapshot;
  final List<String> studentIds;
  final int studentCount;
  final int totalSessionPrice;

  /// Har bir o'quvchi shu mashg'ulot uchun to'lashi kerak bo'lgan summa
  /// (`studentId` -> narx). Guruhli darsda har bir a'zo o'z paketi narxi
  /// bo'yicha hisoblanadi, shuning uchun hujjat darajasidagi bitta
  /// `sessionPrice` yetarli emas.
  final Map<String, int> studentPrices;

  SessionModel({
    required this.id,
    required this.studentLessonPackageId,
    required this.lessonId,
    required this.teacherLessonAssignmentId,
    required this.teacherId,
    required this.studentId,
    required this.lessonNameSnapshot,
    required this.teacherNameSnapshot,
    required this.studentNameSnapshot,
    required this.sessionDate,
    required this.startTime,
    required this.endTime,
    required this.unitsCount,
    required this.status,
    required this.unitDurationMinutesSnapshot,
    required this.pricePerUnitSnapshot,
    required this.sessionDurationMinutes,
    required this.sessionPrice,
    required this.teacherPercentageSnapshot,
    required this.teacherAmount,
    required this.centerAmount,
    required this.financialApplied,
    this.paymentCollected = false,
    this.collectedAmount = 0,
    required this.note,
    this.createdAt,
    this.updatedAt,
    this.completedAt,
    this.cancelledAt,
    required this.cancellationReason,
    this.startedAt,
    this.startedBy,
    this.completedBy,
    this.rescheduledAt,
    this.rescheduledBy,
    this.rescheduleReason,
    this.rescheduledFromSessionId,
    this.rescheduledToSessionId,
    this.statusChangedAt,
    this.statusChangedBy,
    this.roomId = '',
    this.roomNameSnapshot = '',
    this.studentIds = const [],
    this.studentCount = 1,
    this.totalSessionPrice = 0,
    this.studentPrices = const {},
  });

  factory SessionModel.fromFirestore(Map<String, dynamic> map, String id) {
    final studentId = map['studentId'] ?? '';
    final rawStudentIds = map['studentIds'];
    final List<String> studentIds;
    if (rawStudentIds is List && rawStudentIds.isNotEmpty) {
      studentIds = rawStudentIds.cast<String>();
    } else if (studentId.isNotEmpty) {
      studentIds = [studentId];
    } else {
      studentIds = [];
    }

    final rawPrices = map['studentPrices'];
    final Map<String, int> studentPrices = rawPrices is Map
        ? rawPrices.map((key, value) =>
            MapEntry(key.toString(), (value as num?)?.toInt() ?? 0))
        : const <String, int>{};

    return SessionModel(
      id: id,
      studentLessonPackageId: map['studentLessonPackageId'] ?? '',
      lessonId: map['lessonId'] ?? '',
      teacherLessonAssignmentId: map['teacherLessonAssignmentId'] ?? '',
      teacherId: map['teacherId'] ?? '',
      studentId: studentId,
      lessonNameSnapshot: map['lessonNameSnapshot'] ?? '',
      teacherNameSnapshot: map['teacherNameSnapshot'] ?? '',
      studentNameSnapshot: map['studentNameSnapshot'] ?? '',
      sessionDate: map['sessionDate'] is Timestamp
          ? (map['sessionDate'] as Timestamp).toDate()
          : DateTime.now(),
      startTime: map['startTime'] is Timestamp
          ? (map['startTime'] as Timestamp).toDate()
          : map['startDateTime'] is Timestamp
              ? (map['startDateTime'] as Timestamp).toDate()
              : DateTime.now(),
      endTime: map['endTime'] is Timestamp
          ? (map['endTime'] as Timestamp).toDate()
          : map['endDateTime'] is Timestamp
              ? (map['endDateTime'] as Timestamp).toDate()
              : DateTime.now(),
      unitsCount: map['unitsCount'] ?? 1,
      status: map['status'] ?? 'PLANNED',
      unitDurationMinutesSnapshot: map['unitDurationMinutesSnapshot'] ?? 50,
      pricePerUnitSnapshot: map['pricePerUnitSnapshot'] ?? 0,
      sessionDurationMinutes: map['sessionDurationMinutes'] ?? 50,
      sessionPrice: map['sessionPrice'] ?? 0,
      teacherPercentageSnapshot: map['teacherPercentageSnapshot'] ?? 50,
      teacherAmount: map['teacherAmount'] ?? 0,
      centerAmount: map['centerAmount'] ?? 0,
      financialApplied: map['financialApplied'] ?? false,
      paymentCollected: map['paymentCollected'] ?? false,
      collectedAmount: map['collectedAmount'] ?? 0,
      note: map['note'] ?? '',
      createdAt: map['createdAt'] is Timestamp
          ? (map['createdAt'] as Timestamp).toDate()
          : null,
      updatedAt: map['updatedAt'] is Timestamp
          ? (map['updatedAt'] as Timestamp).toDate()
          : null,
      completedAt: map['completedAt'] is Timestamp
          ? (map['completedAt'] as Timestamp).toDate()
          : null,
      cancelledAt: map['cancelledAt'] is Timestamp
          ? (map['cancelledAt'] as Timestamp).toDate()
          : null,
      cancellationReason: map['cancellationReason'] ?? '',
      startedAt: map['startedAt'] is Timestamp
          ? (map['startedAt'] as Timestamp).toDate()
          : null,
      startedBy: map['startedBy'],
      completedBy: map['completedBy'],
      rescheduledAt: map['rescheduledAt'] is Timestamp
          ? (map['rescheduledAt'] as Timestamp).toDate()
          : null,
      rescheduledBy: map['rescheduledBy'],
      rescheduleReason: map['rescheduleReason'],
      rescheduledFromSessionId: map['rescheduledFromSessionId'],
      rescheduledToSessionId: map['rescheduledToSessionId'],
      statusChangedAt: map['statusChangedAt'] is Timestamp
          ? (map['statusChangedAt'] as Timestamp).toDate()
          : null,
      statusChangedBy: map['statusChangedBy'],
      roomId: map['roomId'] ?? '',
      roomNameSnapshot: map['roomNameSnapshot'] ?? '',
      studentIds: studentIds,
      studentCount: map['studentCount'] ?? 1,
      totalSessionPrice: map['totalSessionPrice'] ?? (map['sessionPrice'] ?? 0),
      studentPrices: studentPrices,
    );
  }

  bool get isGroupSession => studentIds.length > 1;

  /// Shu mashg'ulotda berilgan o'quvchi qatnashadimi (guruhli darsni ham
  /// qamrab oladi). `studentIds` bo'sh bo'lsa eski `studentId` maydoniga
  /// tayanadi.
  bool includesStudent(String id) =>
      studentIds.isEmpty ? studentId == id : studentIds.contains(id);

  /// [studentId] shu mashg'ulot uchun to'lashi kerak bo'lgan summa.
  ///
  /// Yangi hujjatlarda `studentPrices` mavjud. Eski hujjatlarda esa:
  /// yakka darsda - `sessionPrice`, guruhli darsda - `totalSessionPrice`
  /// a'zolar soniga teng bo'lingan taxminiy ulush.
  int priceForStudent(String id) {
    if (!includesStudent(id)) return 0;
    final exact = studentPrices[id];
    if (exact != null) return exact;
    if (studentIds.length <= 1) return sessionPrice;
    if (totalSessionPrice > 0) return totalSessionPrice ~/ studentIds.length;
    return sessionPrice;
  }
}
