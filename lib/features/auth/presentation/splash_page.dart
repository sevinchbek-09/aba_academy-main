import 'package:flutter/material.dart';

/// Auth holati aniqlanguncha ko'rsatiladigan yuklanish ekrani.
///
/// Yo'naltirish `app_router.dart` dagi guard (`_guardRedirect`) orqali
/// avtomatik amalga oshadi — bu sahifa navigatsiya qilmaydi.
class SplashPage extends StatelessWidget {
  const SplashPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: const Color(0xFF4F46E5).withValues(alpha: 0.15),
                shape: BoxShape.circle,
              ),
              child:
                  const Icon(Icons.school, size: 64, color: Color(0xFF4F46E5)),
            ),
            const SizedBox(height: 24),
            Text(
              'ABA Academy',
              style: Theme.of(context)
                  .textTheme
                  .displayMedium
                  ?.copyWith(fontSize: 28),
            ),
            const SizedBox(height: 8),
            Text(
              'Admin Boshqaruv Tizimi',
              style: TextStyle(color: Theme.of(context).hintColor),
            ),
            const SizedBox(height: 32),
            const CircularProgressIndicator(color: Color(0xFF4F46E5)),
          ],
        ),
      ),
    );
  }
}
