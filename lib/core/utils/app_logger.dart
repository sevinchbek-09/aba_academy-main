import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class AppLogger {
  static void logAction(String tag, String message, [dynamic data]) {
    final payloadStr = data != null ? ' | data: $data' : '';
    debugPrint('🔵 [ACTION] [$tag] $message$payloadStr');
  }

  static void logSuccess(String tag, String message, [dynamic data]) {
    final payloadStr = data != null ? ' | data: $data' : '';
    debugPrint('🟢 [SUCCESS] [$tag] $message$payloadStr');
  }

  static void logWarning(String tag, String message,
      [dynamic data, StackTrace? stackTrace]) {
    final payloadStr = data != null ? ' | data: $data' : '';
    debugPrint('🟠 [WARNING] [$tag] $message$payloadStr');
    if (stackTrace != null) {
      debugPrint('🔻 [STACKTRACE] $stackTrace');
    }
  }

  static void logError(String tag, String message,
      [dynamic error, StackTrace? stackTrace]) {
    final errStr = error != null ? ' | ERROR: $error' : '';
    debugPrint('🔴 [ERROR] [$tag] $message$errStr');
    if (stackTrace != null) {
      debugPrint('🔻 [STACKTRACE] $stackTrace');
    }
  }
}

class AppProviderObserver extends ProviderObserver {
  @override
  void didUpdateProvider(
    ProviderBase<Object?> provider,
    Object? previousValue,
    Object? newValue,
    ProviderContainer container,
  ) {
    final name = provider.name ?? provider.runtimeType.toString();
    AppLogger.logAction('RIVERPOD', 'Provider Updated: $name');
  }

  @override
  void providerDidFail(
    ProviderBase<Object?> provider,
    Object error,
    StackTrace stackTrace,
    ProviderContainer container,
  ) {
    final name = provider.name ?? provider.runtimeType.toString();
    AppLogger.logError('RIVERPOD', 'Provider Failed: $name', error, stackTrace);
  }
}
