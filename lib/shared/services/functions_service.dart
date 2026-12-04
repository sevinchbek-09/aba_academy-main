import 'package:cloud_functions/cloud_functions.dart';
import '../../core/utils/app_logger.dart';

class FunctionsService {
  final FirebaseFunctions _functions = FirebaseFunctions.instance;

  Future<dynamic> call(String name, [Map<String, dynamic>? parameters]) async {
    AppLogger.logAction('FUNCTIONS', 'Calling function: $name', parameters);
    try {
      final callable = _functions.httpsCallable(name);
      final response = await callable.call(parameters);
      AppLogger.logSuccess(
          'FUNCTIONS', 'Function $name returned success', response.data);
      return response.data;
    } on FirebaseFunctionsException catch (e, stack) {
      AppLogger.logError(
          'FUNCTIONS',
          'FirebaseFunctionsException in $name [${e.code}]: ${e.message}',
          e.details,
          stack);
      throw Exception(e.message ?? 'Noma’lum backend xatosi yuz berdi.');
    } catch (e, stack) {
      AppLogger.logError(
          'FUNCTIONS', 'Unhandled error calling $name', e, stack);
      throw Exception('Server bilan bog‘lanishda xatolik: $e');
    }
  }

  // Auth & Claims
  Future<dynamic> createFirstAdmin(
          String email, String password, String fullName) =>
      call('createFirstAdmin',
          {'email': email, 'password': password, 'fullName': fullName});

  // Lessons
  Future<dynamic> createLesson({
    required String name,
    String description = '',
    int unitDurationMinutes = 50,
    required int totalUnits,
    required int pricePerUnit,
    int defaultTeacherPercentage = 50,
  }) =>
      call('createLesson', {
        'name': name,
        'description': description,
        'unitDurationMinutes': unitDurationMinutes,
        'totalUnits': totalUnits,
        'pricePerUnit': pricePerUnit,
        'defaultTeacherPercentage': defaultTeacherPercentage,
      });

  Future<dynamic> updateLesson({
    required String id,
    String? name,
    String? description,
    int? unitDurationMinutes,
    int? totalUnits,
    int? pricePerUnit,
    int? defaultTeacherPercentage,
  }) =>
      call('updateLesson', {
        'id': id,
        if (name != null) 'name': name,
        if (description != null) 'description': description,
        if (unitDurationMinutes != null)
          'unitDurationMinutes': unitDurationMinutes,
        if (totalUnits != null) 'totalUnits': totalUnits,
        if (pricePerUnit != null) 'pricePerUnit': pricePerUnit,
        if (defaultTeacherPercentage != null)
          'defaultTeacherPercentage': defaultTeacherPercentage,
      });

  Future<dynamic> changeLessonStatus(String id, bool isActive) =>
      call('changeLessonStatus', {'id': id, 'isActive': isActive});

  // Teachers
  Future<dynamic> createTeacher({
    required String fullName,
    String phone = '',
    String specialization = '',
    String note = '',
  }) =>
      call('createTeacher', {
        'fullName': fullName,
        'phone': phone,
        'specialization': specialization,
        'note': note,
      });

  Future<dynamic> updateTeacher({
    required String id,
    String? fullName,
    String? phone,
    String? specialization,
    String? note,
  }) =>
      call('updateTeacher', {
        'id': id,
        if (fullName != null) 'fullName': fullName,
        if (phone != null) 'phone': phone,
        if (specialization != null) 'specialization': specialization,
        if (note != null) 'note': note,
      });

  Future<dynamic> changeTeacherStatus(String id, bool isActive) =>
      call('changeTeacherStatus', {'id': id, 'isActive': isActive});

  // Students
  Future<dynamic> createStudent({
    required String fullName,
    String birthDate = '',
    String phone = '',
    String parentName = '',
    String parentPhone = '',
    String address = '',
    String note = '',
  }) =>
      call('createStudent', {
        'fullName': fullName,
        'birthDate': birthDate,
        'phone': phone,
        'parentName': parentName,
        'parentPhone': parentPhone,
        'address': address,
        'note': note,
      });

  Future<dynamic> updateStudent({
    required String id,
    String? fullName,
    String? birthDate,
    String? phone,
    String? parentName,
    String? parentPhone,
    String? address,
    String? note,
  }) =>
      call('updateStudent', {
        'id': id,
        if (fullName != null) 'fullName': fullName,
        if (birthDate != null) 'birthDate': birthDate,
        if (phone != null) 'phone': phone,
        if (parentName != null) 'parentName': parentName,
        if (parentPhone != null) 'parentPhone': parentPhone,
        if (address != null) 'address': address,
        if (note != null) 'note': note,
      });

  Future<dynamic> changeStudentStatus(String id, bool isActive) =>
      call('changeStudentStatus', {'id': id, 'isActive': isActive});

  // Assignments & Packages
  Future<dynamic> assignTeacherToLesson({
    required String lessonId,
    required String teacherId,
    int? teacherPercentage,
  }) =>
      call('assignTeacherToLesson', {
        'lessonId': lessonId,
        'teacherId': teacherId,
        if (teacherPercentage != null) 'teacherPercentage': teacherPercentage,
      });

  Future<dynamic> updateTeacherLessonAssignment(
          String id, int teacherPercentage) =>
      call('updateTeacherLessonAssignment',
          {'id': id, 'teacherPercentage': teacherPercentage});

  Future<dynamic> deactivateTeacherLessonAssignment(String id) =>
      call('deactivateTeacherLessonAssignment', {'id': id});

  Future<dynamic> assignLessonPackageToStudent({
    required String studentId,
    required String lessonId,
  }) =>
      call('assignLessonPackageToStudent',
          {'studentId': studentId, 'lessonId': lessonId});

  Future<dynamic> cancelStudentLessonPackage(String id, [String reason = '']) =>
      call('cancelStudentLessonPackage', {'id': id, 'reason': reason});

  // Sessions
  Future<dynamic> createSession({
    required String studentLessonPackageId,
    required String teacherId,
    required String startTime,
    int unitsCount = 1,
    String note = '',
  }) =>
      call('createSession', {
        'studentLessonPackageId': studentLessonPackageId,
        'teacherId': teacherId,
        'startTime': startTime,
        'unitsCount': unitsCount,
        'note': note,
      });

  Future<dynamic> completeSession(String id) =>
      call('completeSession', {'id': id});

  Future<dynamic> cancelSession(String id, [String reason = '']) =>
      call('cancelSession', {'id': id, 'reason': reason});

  Future<dynamic> changeSessionStatus(String id, String status) =>
      call('changeSessionStatus', {'id': id, 'status': status});

  // Payments
  Future<dynamic> addStudentPayment({
    required String studentId,
    required int amount,
    String paymentMethod = 'CASH',
    String? paymentDate,
    String note = '',
  }) =>
      call('addStudentPayment', {
        'studentId': studentId,
        'amount': amount,
        'paymentMethod': paymentMethod,
        if (paymentDate != null) 'paymentDate': paymentDate,
        'note': note,
      });

  Future<dynamic> addTeacherPayment({
    required String teacherId,
    required int amount,
    String paymentMethod = 'CASH',
    String? paymentDate,
    String note = '',
  }) =>
      call('addTeacherPayment', {
        'teacherId': teacherId,
        'amount': amount,
        'paymentMethod': paymentMethod,
        if (paymentDate != null) 'paymentDate': paymentDate,
        'note': note,
      });

  // Reports
  Future<dynamic> getDashboardReport() => call('getDashboardReport');
  Future<dynamic> getStudentReport(String studentId) =>
      call('getStudentReport', {'studentId': studentId});
  Future<dynamic> getTeacherReport(String teacherId) =>
      call('getTeacherReport', {'teacherId': teacherId});
  Future<dynamic> getDailyReport([String? date]) =>
      call('getDailyReport', {if (date != null) 'date': date});
  Future<dynamic> getMonthlyReport(int year, int month) =>
      call('getMonthlyReport', {'year': year, 'month': month});
}
