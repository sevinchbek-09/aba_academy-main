import '../models/lesson.dart';

abstract class LessonRepository {
  Stream<List<Lesson>> getLessonsStream();
  Future<List<Lesson>> getLessons();
  Future<void> createLesson(Lesson lesson, String adminUid);
  Future<void> updateLesson(Lesson lesson, String adminUid);
  Future<void> changeLessonStatus(
      String lessonId, bool isActive, String adminUid);
}
