import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:aba_academy/core/auth/auth_controller.dart';
import 'package:aba_academy/core/theme/app_theme.dart';
import 'package:aba_academy/shared/providers/providers.dart';
import 'package:aba_academy/features/auth/presentation/login_page.dart';
import 'package:aba_academy/features/lessons/presentation/lesson_form_page.dart';
import 'package:aba_academy/features/sessions/presentation/session_form_page.dart';
import 'package:aba_academy/features/teacher_assignments/presentation/teacher_assignment_page.dart';
import 'package:aba_academy/features/student_packages/presentation/student_package_page.dart';

/// Laptop (keng) ekran — sahifalar o'z AppBar'ini ko'rsatadi.
const Size desktopSize = Size(1440, 900);

/// iPhone 17 Pro Max (mantiqiy o'lcham) — mobil ko'rinish.
const Size iPhoneSize = Size(440, 956);

Future<void> pumpPage(
  WidgetTester tester,
  Widget page, {
  Size size = desktopSize,
  ThemeData? theme,
  List<Override> overrides = const [],
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    ProviderScope(
      overrides: overrides,
      child: MaterialApp(
        theme: theme ?? AppTheme.dark,
        home: page,
      ),
    ),
  );
}

void main() {
  group('ABA Academy Widget Rendering Tests', () {
    testWidgets('1. LoginPage renders form fields and button',
        (WidgetTester tester) async {
      await pumpPage(
        tester,
        const LoginPage(),
        overrides: [
          // Testda Firebase initsializatsiya qilinmaydi.
          authControllerProvider
              .overrideWith((ref) => AuthController.disconnected()),
        ],
      );

      expect(find.text('ABA Academy'), findsOneWidget);
      expect(find.text('Admin Paneli Login'), findsOneWidget);
      expect(find.byType(TextFormField), findsNWidgets(2));
      expect(find.widgetWithText(ElevatedButton, 'Kirish'), findsOneWidget);
    });

    testWidgets('2. LessonFormPage renders input fields and preview card',
        (WidgetTester tester) async {
      await pumpPage(tester, const LessonFormPage());

      expect(find.text('Yangi Dars Qo‘shish'), findsOneWidget);
      expect(find.text('LessonCalculationService Preview:'), findsOneWidget);
      expect(find.widgetWithText(ElevatedButton, 'Saqlash'), findsOneWidget);
    });

    testWidgets('3. SessionFormPage renders step-by-step selection fields',
        (WidgetTester tester) async {
      await pumpPage(tester, const SessionFormPage());

      expect(find.text('Yangi Mashg‘ulot Yaratish'), findsOneWidget);
      expect(find.widgetWithText(ElevatedButton, 'Mashg‘ulotni Saqlash'),
          findsOneWidget);
    });

    testWidgets('4. TeacherLessonAssignmentPage renders assignment layout',
        (WidgetTester tester) async {
      await pumpPage(tester, const TeacherLessonAssignmentPage());

      expect(find.text('O‘qituvchini Darsga Biriktirish'), findsOneWidget);
      expect(find.text('Mavjud Biriktirishlar Ro‘yxati'), findsOneWidget);
    });

    testWidgets('5. StudentLessonPackagePage renders package layout',
        (WidgetTester tester) async {
      await pumpPage(tester, const StudentLessonPackagePage());

      expect(find.text('O‘quvchiga Dars Paketini Biriktirish'), findsOneWidget);
      expect(find.text('Biriktirilgan Paketlar Ro‘yxati'), findsOneWidget);
    });
  });

  group('Mobil (iPhone 17 Pro Max) ko‘rinish', () {
    testWidgets('6. Paketlar sahifasi telefonda AppBar o‘rniga FAB ko‘rsatadi',
        (WidgetTester tester) async {
      await pumpPage(tester, const StudentLessonPackagePage(),
          size: iPhoneSize);

      // Telefonda sarlavhani MainLayout ko'rsatadi.
      expect(find.text('O‘quvchiga Dars Paketini Biriktirish'), findsNothing);
      expect(find.byType(FloatingActionButton), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('7. Biriktirishlar sahifasi telefonda sig‘ishi',
        (WidgetTester tester) async {
      await pumpPage(tester, const TeacherLessonAssignmentPage(),
          size: iPhoneSize);

      expect(find.byType(FloatingActionButton), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('8. Dars formasi telefonda ochilishi',
        (WidgetTester tester) async {
      await pumpPage(tester, const LessonFormPage(), size: iPhoneSize);

      // Forma sahifasi o'z AppBar'ini (orqaga tugmasi bilan) saqlab qoladi.
      expect(find.text('Yangi Dars Qo‘shish'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('Ikki xil rejim (yorug‘ / qorong‘i)', () {
    testWidgets('9. Yorug‘ rejimda ham xatosiz chizilishi',
        (WidgetTester tester) async {
      await pumpPage(tester, const LessonFormPage(), theme: AppTheme.light);

      expect(find.text('Yangi Dars Qo‘shish'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('10. Ikkala temada matn rangi fonga mos bo‘lishi', (_) async {
      // Yorug'da matn to'q, qorong'ida och bo'lishi shart.
      final light = AppTheme.light;
      final dark = AppTheme.dark;

      expect(light.brightness, Brightness.light);
      expect(dark.brightness, Brightness.dark);
      expect(light.colorScheme.onSurface.computeLuminance(),
          lessThan(light.colorScheme.surface.computeLuminance()));
      expect(dark.colorScheme.onSurface.computeLuminance(),
          greaterThan(dark.colorScheme.surface.computeLuminance()));
      // Ikkilamchi matn ham fondan ajralib turishi kerak.
      expect(light.hintColor, isNot(equals(light.colorScheme.surface)));
      expect(dark.hintColor, isNot(equals(dark.colorScheme.surface)));
    });
  });
}
