import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/utils/formatters.dart';
import '../../../shared/models/teacher.dart';
import '../../../shared/models/teacher_payment.dart';
import '../../../shared/providers/providers.dart';

class TeacherPaymentsPage extends ConsumerStatefulWidget {
  const TeacherPaymentsPage({super.key});

  @override
  ConsumerState<TeacherPaymentsPage> createState() =>
      _TeacherPaymentsPageState();
}

class _TeacherPaymentsPageState extends ConsumerState<TeacherPaymentsPage> {
  Teacher? _selectedTeacher;
  final _amountController = TextEditingController();
  final _noteController = TextEditingController();
  String _paymentMethod = 'CASH';
  bool _isLoading = false;

  void _submitPayment() async {
    if (_selectedTeacher == null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('O‘qituvchini tanlang!')));
      return;
    }
    final amount = int.tryParse(_amountController.text) ?? 0;
    if (amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Musbat to‘lov summasini kiriting!')));
      return;
    }

    setState(() => _isLoading = true);
    try {
      await ref.read(connectivityServiceProvider).assertConnected();
      final adminUser = ref.read(firebaseAuthProvider).currentUser;
      final adminUid = adminUser?.uid ?? 'system_admin';

      final payment = TeacherPayment(
        id: '',
        teacherId: _selectedTeacher!.id,
        teacherName: _selectedTeacher!.fullName,
        amount: amount,
        paymentMethod: _paymentMethod,
        paymentDate: DateTime.now(),
        note: _noteController.text.trim(),
      );

      await ref
          .read(paymentRepositoryProvider)
          .addTeacherPayment(payment, adminUid);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('O‘qituvchiga ish haqi muvaffaqiyatli berildi!')));
        _amountController.clear();
        _noteController.clear();
        setState(() => _selectedTeacher = null);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text(e.toString().replaceAll('Exception: ', ''))));
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final teachersAsync = ref.watch(teachersStreamProvider);
    final paymentsAsync = ref.watch(teacherPaymentsStreamProvider);

    // Telefonda sarlavhani MainLayout ko'rsatadi.
    final isMobile = MediaQuery.of(context).size.width < 900;

    return Scaffold(
      appBar: isMobile ? null : AppBar(title: const Text('O‘qituvchiga Ish Haqi Berish')),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Yangi Ish Haqi To‘lash',
                        style: Theme.of(context).textTheme.titleLarge),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: teachersAsync.when(
                            data: (teachers) {
                              final activeTeachers =
                                  teachers.where((t) => t.isActive).toList();
                              return DropdownButtonFormField<Teacher>(
                                initialValue: _selectedTeacher,
                                decoration: const InputDecoration(
                                    labelText: 'O‘qituvchini Tanlang *'),
                                items: activeTeachers
                                    .map((t) => DropdownMenuItem(
                                        value: t, child: Text(t.fullName)))
                                    .toList(),
                                onChanged: (val) =>
                                    setState(() => _selectedTeacher = val),
                              );
                            },
                            loading: () => const CircularProgressIndicator(),
                            error: (_, __) => const Text('Xatolik'),
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: TextField(
                            controller: _amountController,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                                labelText: 'To‘lanadigan Summa (so‘m) *',
                                suffixText: 'so‘m'),
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            initialValue: _paymentMethod,
                            decoration:
                                const InputDecoration(labelText: 'To‘lov Turi'),
                            items: const [
                              DropdownMenuItem(
                                  value: 'CASH', child: Text('Naqd pul')),
                              DropdownMenuItem(
                                  value: 'CARD', child: Text('Plastik karta')),
                              DropdownMenuItem(
                                  value: 'TRANSFER',
                                  child: Text('Bank o‘tkazmasi')),
                            ],
                            onChanged: (val) =>
                                setState(() => _paymentMethod = val ?? 'CASH'),
                          ),
                        ),
                        const SizedBox(width: 16),
                        ElevatedButton(
                          onPressed: _isLoading ? null : _submitPayment,
                          child: _isLoading
                              ? const CircularProgressIndicator(
                                  color: Colors.white)
                              : const Text('To‘lovni Berish'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 32),
            Text('Berilgan Ish Haqlari Tarixi',
                style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 16),
            Expanded(
              child: paymentsAsync.when(
                data: (payments) {
                  if (payments.isEmpty) {
                    return const Center(
                        child: Text('To‘lovlar tarixi mavjud emas.'));
                  }

                  return ListView.builder(
                    itemCount: payments.length,
                    itemBuilder: (context, index) {
                      final p = payments[index];
                      return Card(
                        margin: const EdgeInsets.only(bottom: 8),
                        child: ListTile(
                          leading: const CircleAvatar(
                            backgroundColor: Colors.indigoAccent,
                            child:
                                Icon(Icons.arrow_upward, color: Colors.white),
                          ),
                          title: Text(p.teacherName,
                              style:
                                  const TextStyle(fontWeight: FontWeight.bold)),
                          subtitle: Text(
                              'Turi: ${p.paymentMethod} | Sana: ${AppFormatters.formatDate(p.paymentDate)}'),
                          trailing: Text(AppFormatters.formatMoney(p.amount),
                              style: const TextStyle(
                                  color: Colors.cyan,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16)),
                        ),
                      );
                    },
                  );
                },
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (err, _) => Center(child: Text('Xatolik: $err')),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
