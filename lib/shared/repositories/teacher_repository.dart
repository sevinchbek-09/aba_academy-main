import '../models/teacher.dart';

abstract class TeacherRepository {
  Stream<List<Teacher>> getTeachersStream();
  Future<List<Teacher>> getTeachers();
  Future<void> createTeacher(Teacher teacher, String adminUid);
  Future<void> updateTeacher(Teacher teacher, String adminUid);
  Future<void> changeTeacherStatus(
      String teacherId, bool isActive, String adminUid);
}
