import '../models/student.dart';

abstract class StudentRepository {
  Stream<List<Student>> getStudentsStream();
  Future<List<Student>> getStudents();
  Future<void> createStudent(Student student, String adminUid);
  Future<void> updateStudent(Student student, String adminUid);
  Future<void> changeStudentStatus(
      String studentId, bool isActive, String adminUid);
}
