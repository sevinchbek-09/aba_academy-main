import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/utils/app_logger.dart';
import '../../../shared/providers/providers.dart';

class LoginPage extends ConsumerStatefulWidget {
  const LoginPage({super.key});

  @override
  ConsumerState<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends ConsumerState<LoginPage> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _isLoading = false;
  String? _errorMessage;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _handleLogin() async {
    if (!_formKey.currentState!.validate()) return;

    ref.read(authControllerProvider).clearMessage();
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    final connectivity = ref.read(connectivityServiceProvider);
    final hasInternet = await connectivity.hasInternetConnection();

    if (!hasInternet) {
      AppLogger.logWarning('AUTH', 'Login aborted: No internet connection');
      setState(() {
        _errorMessage =
            'Internet bilan aloqa mavjud emas. Qayta urinib ko‘ring.';
        _isLoading = false;
      });
      return;
    }

    final email = _emailController.text.trim();
    final password = _passwordController.text;
    AppLogger.logAction('AUTH', 'Initiating login for $email');

    try {
      final auth = ref.read(firebaseAuthProvider);

      final userCred = await auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );

      if (userCred.user == null) {
        throw Exception('Kirishda xatolik yuz berdi');
      }

      // Navigatsiya `AuthController` + router guard orqali avtomatik bo'ladi:
      // admin hujjati tasdiqlangandan keyingina `/dashboard` ochiladi.
      AppLogger.logSuccess(
          'AUTH', 'Authentication successful, admin hujjati tekshirilmoqda');
    } on FirebaseAuthException catch (e, stack) {
      AppLogger.logError('AUTH', 'FirebaseAuth error during login', e, stack);
      String uzMessage;
      switch (e.code) {
        case 'invalid-credential':
        case 'wrong-password':
        case 'user-not-found':
          uzMessage = 'Email yoki parol noto‘g‘ri';
          break;
        case 'user-disabled':
          uzMessage = 'Ushbu foydalanuvchi bloklangan';
          break;
        case 'too-many-requests':
          uzMessage = 'Juda ko‘p urinish. Keyinroq qayta urinib ko‘ring';
          break;
        case 'network-request-failed':
          uzMessage = 'Internet bilan bog‘lanishda xatolik';
          break;
        default:
          uzMessage = 'Kirishda xatolik yuz berdi';
      }
      setState(() {
        _errorMessage = uzMessage;
      });
    } catch (e, stack) {
      AppLogger.logError('AUTH', 'Login process failed', e, stack);
      setState(() {
        _errorMessage = e
            .toString()
            .replaceAll('Exception: ', '')
            .replaceAll(RegExp(r'\[.*?\]'), '');
      });
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    // AuthController "admin emassiz" kabi xabarlarni shu yerda ko'rsatadi.
    final authMessage = ref.watch(authControllerProvider).message;
    final displayedError = _errorMessage ?? authMessage;

    return Scaffold(
      body: Center(
        child: SingleChildScrollView(
          child: Container(
            constraints: const BoxConstraints(maxWidth: 420),
            padding: const EdgeInsets.all(32),
            child: Card(
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(24)),
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Form(
                  key: _formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: const Color(0xFF4F46E5).withValues(alpha: 0.1),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.school,
                            size: 48, color: Color(0xFF4F46E5)),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'ABA Academy',
                        style: Theme.of(context)
                            .textTheme
                            .displayLarge
                            ?.copyWith(fontSize: 28),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Admin Paneli Login',
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                      const SizedBox(height: 32),
                      if (displayedError != null)
                        Container(
                          padding: const EdgeInsets.all(12),
                          margin: const EdgeInsets.only(bottom: 16),
                          decoration: BoxDecoration(
                            color: Colors.red.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: Colors.redAccent),
                          ),
                          child: Text(
                            displayedError,
                            style: const TextStyle(
                                color: Colors.redAccent, fontSize: 13),
                          ),
                        ),
                      TextFormField(
                        controller: _emailController,
                        keyboardType: TextInputType.emailAddress,
                        decoration: const InputDecoration(
                          labelText: 'Email',
                          prefixIcon: Icon(Icons.email_outlined),
                        ),
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Email kiritilishi shart';
                          }
                          final emailRegExp =
                              RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$');
                          if (!emailRegExp.hasMatch(value.trim())) {
                            return 'Email formati noto‘g‘ri';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _passwordController,
                        obscureText: true,
                        decoration: const InputDecoration(
                          labelText: 'Parol',
                          prefixIcon: Icon(Icons.lock_outline),
                        ),
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'Parol kiritilishi shart';
                          }
                          if (value.length < 6) {
                            return 'Parol kamida 6 ta belgidan iborat bo‘lishi kerak';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 24),
                      SizedBox(
                        width: double.infinity,
                        height: 50,
                        child: ElevatedButton(
                          onPressed: _isLoading ? null : _handleLogin,
                          child: _isLoading
                              ? const SizedBox(
                                  width: 24,
                                  height: 24,
                                  child: CircularProgressIndicator(
                                      color: Colors.white, strokeWidth: 2),
                                )
                              : const Text('Kirish'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
