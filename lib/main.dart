import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import 'core/firebase/app_firestore.dart';
import 'core/utils/app_logger.dart';
import 'firebase_options.dart';
import 'core/routes/app_router.dart';
import 'core/theme/app_theme.dart';
import 'shared/providers/providers.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  AppLogger.logAction('SYSTEM', 'App launch sequence started');

  // Initialize Firebase with production options
  //new
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    AppLogger.logSuccess('FIREBASE',
        'Firebase initialized successfully (project: abaacademy-e458f)');
  } catch (e, stack) {
    AppLogger.logError('FIREBASE', 'Firebase initialisation error', e, stack);
  }

  // Configure Firestore for Web and Named Database
  try {
    final firestore = AppFirestore.instance;
    if (kIsWeb) {
      firestore.settings = const Settings(
        persistenceEnabled: false,
        webExperimentalForceLongPolling: true,
      );
      AppLogger.logSuccess('FIRESTORE',
          'Web settings applied: persistenceEnabled=false, forceLongPolling=true');
    }
  } catch (e, stack) {
    AppLogger.logError('FIRESTORE', 'Failed to apply Web settings', e, stack);
  }

  // Ensure Firestore network is enabled
  final firestore = AppFirestore.instance;
  try {
    await firestore.enableNetwork();
    AppLogger.logSuccess(
      'FIRESTORE',
      'Configured project=${firestore.app.options.projectId}, '
          'databaseId=${firestore.databaseId}',
    );
  } catch (e, stack) {
    AppLogger.logError('FIRESTORE', 'enableNetwork() failed', e, stack);
  }

  runApp(
    ProviderScope(
      observers: [AppProviderObserver()],
      child: const AbaAcademyApp(),
    ),
  );
}

class AbaAcademyApp extends ConsumerWidget {
  const AbaAcademyApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(routerProvider);

    // Keep the status automation service alive
    ref.watch(sessionStatusAutomationServiceProvider);

    // Ko'rinish rejimi Firestore'da saqlanadi; o'qib bo'lmasa — qorong'i.
    final themeMode =
        ref.watch(themeModeProvider).asData?.value ?? ThemeMode.dark;

    return MaterialApp.router(
      title: 'ABA Academy - Boshqaruv Tizimi',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: themeMode,
      routerConfig: router,
    );
  }
}
