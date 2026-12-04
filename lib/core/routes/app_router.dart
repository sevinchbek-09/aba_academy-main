import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../shared/models/lesson.dart';
import '../../shared/models/session.dart';
import '../../shared/models/student.dart';
import '../../shared/models/teacher.dart';
import '../../shared/providers/providers.dart';
import '../../shared/widgets/main_layout.dart';
import '../auth/auth_controller.dart';

import '../../features/auth/presentation/splash_page.dart';
import '../../features/auth/presentation/login_page.dart';
import '../../features/dashboard/presentation/dashboard_page.dart';
import '../../features/lessons/presentation/lessons_page.dart';
import '../../features/lessons/presentation/lesson_form_page.dart';
import '../../features/teachers/presentation/teachers_page.dart';
import '../../features/teachers/presentation/teacher_details_page.dart';
import '../../features/students/presentation/students_page.dart';
import '../../features/students/presentation/student_details_page.dart';
import '../../features/students/presentation/student_balances_page.dart';
import '../../features/teacher_assignments/presentation/teacher_assignment_page.dart';
import '../../features/student_packages/presentation/student_package_page.dart';
import '../../features/sessions/presentation/sessions_page.dart';
import '../../features/sessions/presentation/session_form_page.dart';
import '../../features/rooms/presentation/rooms_page.dart';
import '../../features/student_payments/presentation/student_payments_page.dart';
import '../../features/teacher_payments/presentation/teacher_payments_page.dart';
import '../../features/reports/presentation/reports_page.dart';

final GlobalKey<NavigatorState> rootNavigatorKey =
    GlobalKey<NavigatorState>(debugLabel: 'root');
final GlobalKey<NavigatorState> shellNavigatorKey =
    GlobalKey<NavigatorState>(debugLabel: 'shell');

/// Auth holatiga qarab yo'naltirishni boshqaradi.
///
/// - `loading`  → `/splash` (admin hujjati tekshirilmoqda)
/// - `unauthenticated` / `notAdmin` → `/login`
/// - `admin`    → himoyalangan sahifalar; `/login` va `/splash` dan `/dashboard` ga
String? _guardRedirect(AuthStatus status, String location) {
  const publicRoutes = {'/login', '/splash'};

  switch (status) {
    case AuthStatus.loading:
      return location == '/splash' ? null : '/splash';
    case AuthStatus.unauthenticated:
    case AuthStatus.notAdmin:
      return location == '/login' ? null : '/login';
    case AuthStatus.admin:
      return publicRoutes.contains(location) ? '/dashboard' : null;
  }
}

final routerProvider = Provider<GoRouter>((ref) {
  // `read` — router faqat bir marta quriladi, qayta yo'naltirish
  // `refreshListenable` orqali amalga oshadi.
  final authController = ref.read(authControllerProvider);

  return GoRouter(
    navigatorKey: rootNavigatorKey,
    initialLocation: '/splash',
    refreshListenable: authController,
    redirect: (context, state) =>
        _guardRedirect(authController.status, state.matchedLocation),
    routes: [
      GoRoute(
        path: '/splash',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const SplashPage(),
      ),
      GoRoute(
        path: '/login',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const LoginPage(),
      ),
      ShellRoute(
        navigatorKey: shellNavigatorKey,
        builder: (context, state, child) => MainLayout(
          location: state.matchedLocation,
          child: child,
        ),
        routes: [
          GoRoute(
            path: '/dashboard',
            builder: (context, state) => const DashboardPage(),
          ),
          GoRoute(
            path: '/lessons',
            builder: (context, state) => const LessonsPage(),
            routes: [
              GoRoute(
                path: 'new',
                builder: (context, state) => const LessonFormPage(),
              ),
              GoRoute(
                path: 'edit',
                builder: (context, state) {
                  final lesson = state.extra as Lesson?;
                  return LessonFormPage(lesson: lesson);
                },
              ),
            ],
          ),
          GoRoute(
            path: '/teachers',
            builder: (context, state) => const TeachersPage(),
            routes: [
              GoRoute(
                path: 'details',
                builder: (context, state) {
                  final teacher = state.extra as Teacher;
                  return TeacherDetailsPage(teacher: teacher);
                },
              ),
            ],
          ),
          GoRoute(
            path: '/students',
            builder: (context, state) => const StudentsPage(),
            routes: [
              GoRoute(
                path: 'details',
                builder: (context, state) {
                  final student = state.extra as Student;
                  return StudentDetailsPage(student: student);
                },
              ),
            ],
          ),
          GoRoute(
            path: '/assignments',
            builder: (context, state) => const TeacherLessonAssignmentPage(),
          ),
          GoRoute(
            path: '/packages',
            builder: (context, state) => const StudentLessonPackagePage(),
          ),
          GoRoute(
            path: '/rooms',
            builder: (context, state) => const RoomsPage(),
          ),
          GoRoute(
            path: '/sessions',
            builder: (context, state) => const SessionsPage(),
            routes: [
              GoRoute(
                path: 'new',
                builder: (context, state) {
                  final extra = state.extra as Map<String, dynamic>?;
                  final initialDate = extra?['date'] as DateTime?;
                  final initialTime = extra?['startTime'] as TimeOfDay?;
                  return SessionFormPage(
                    initialDate: initialDate,
                    initialTime: initialTime,
                  );
                },
              ),
              GoRoute(
                path: 'edit',
                builder: (context, state) {
                  final session = state.extra as SessionModel?;
                  return SessionFormPage(session: session);
                },
              ),
            ],
          ),
          GoRoute(
            path: '/student-payments',
            builder: (context, state) => const StudentPaymentsPage(),
          ),
          GoRoute(
            path: '/balances',
            builder: (context, state) => const StudentBalancesPage(),
          ),
          GoRoute(
            path: '/teacher-payments',
            builder: (context, state) => const TeacherPaymentsPage(),
          ),
          GoRoute(
            path: '/reports',
            builder: (context, state) => const ReportsPage(),
          ),
        ],
      ),
    ],
  );
});
