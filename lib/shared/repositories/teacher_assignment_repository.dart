import '../models/teacher_assignment.dart';

abstract class TeacherAssignmentRepository {
  Stream<List<TeacherAssignment>> getAssignmentsStream();
  Future<List<TeacherAssignment>> getAssignments();
  Future<void> assignTeacher(TeacherAssignment assignment, String adminUid);
  Future<void> updateAssignment(
      String id, int teacherPercentage, String adminUid);
  Future<void> deactivateAssignment(String id, String adminUid);
}
