import '../models/student_package.dart';

abstract class StudentPackageRepository {
  Stream<List<StudentPackage>> getPackagesStream();
  Future<List<StudentPackage>> getPackages();
  Future<void> createPackage(StudentPackage package, String adminUid);
  Future<void> cancelPackage(String packageId, String reason, String adminUid);
}
