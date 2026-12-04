import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/services/student_balance_service.dart';
import '../../../core/utils/formatters.dart';
import '../../../shared/models/student.dart';
import '../../../shared/providers/providers.dart';

class StudentDetailsPage extends ConsumerWidget {
  final Student student;

  const StudentDetailsPage({super.key, required this.student});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final packagesAsync = ref.watch(studentPackagesStreamProvider);
    // Faqat shu o'quvchining darslari (guruhli darslar ham kiradi).
    final sessionsAsync = ref.watch(studentSessionsStreamProvider(student.id));
    final paymentsAsync = ref.watch(studentPaymentsStreamProvider);

    final studentPackages = (packagesAsync.asData?.value ?? [])
        .where((p) => p.studentId == student.id)
        .toList();

    final studentSessions = sessionsAsync.asData?.value ?? [];

    final studentPaymentsList = (paymentsAsync.asData?.value ?? [])
        .where((p) => p.studentId == student.id)
        .toList();

    final totalPaid =
        studentPaymentsList.fold<int>(0, (sum, p) => sum + p.amount);
    final completedSessionsCost =
        StudentBalanceService.calculateCompletedSessionsCost(
      studentId: student.id,
      sessions: studentSessions,
    );

    final balance = StudentBalanceService.calculateStudentBalance(
      studentId: student.id,
      payments: studentPaymentsList,
      sessions: studentSessions,
    );

    return Scaffold(
      appBar: AppBar(title: Text('O‘quvchi: ${student.fullName}')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(student.fullName,
                        style: Theme.of(context).textTheme.titleLarge),
                    const SizedBox(height: 8),
                    Text(
                        'Tug‘ilgan sana: ${student.birthDate.isNotEmpty ? student.birthDate : "-"}'),
                    Text(
                        'Ota-onasi: ${student.parentName} (${student.parentPhone})'),
                    Text(
                        'Manzil: ${student.address.isNotEmpty ? student.address : "-"}'),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Moliyaviy Xulosa & Balans',
                        style: Theme.of(context).textTheme.titleLarge),
                    const Divider(),
                    ListTile(
                        title: const Text('Jami To‘langan Summa'),
                        trailing: Text(AppFormatters.formatMoney(totalPaid),
                            style: const TextStyle(
                                color: Colors.greenAccent,
                                fontWeight: FontWeight.bold))),
                    ListTile(
                        title: const Text('O‘tilgan darslar qiymati'),
                        trailing: Text(
                            AppFormatters.formatMoney(completedSessionsCost),
                            style: const TextStyle(
                                color: Colors.amberAccent,
                                fontWeight: FontWeight.bold))),
                    ListTile(
                        title: const Text('Joriy Balans'),
                        trailing: Text(AppFormatters.formatMoney(balance),
                            style: const TextStyle(
                                color: Colors.purpleAccent,
                                fontWeight: FontWeight.bold,
                                fontSize: 18))),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            Text('Dars Paketlari',
                style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 8),
            if (studentPackages.isEmpty)
              const Card(
                  child: Padding(
                      padding: EdgeInsets.all(16),
                      child: Text('Dars paketlari biriktirilmagan.')))
            else
              Card(
                child: ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: studentPackages.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (context, index) {
                    final pkg = studentPackages[index];
                    return ListTile(
                      title: Text(pkg.lessonNameSnapshot,
                          style: const TextStyle(fontWeight: FontWeight.bold)),
                      subtitle: Text(
                          'Jami: ${pkg.totalUnitsSnapshot} soat | Ishlatilgan: ${pkg.usedUnits} soat | Qolgan: ${pkg.remainingUnits} soat'),
                      trailing: Chip(
                        label: Text(pkg.status,
                            style: const TextStyle(
                                fontSize: 12, fontWeight: FontWeight.bold)),
                        backgroundColor: pkg.status == 'ACTIVE'
                            ? Colors.blue.withValues(alpha: 0.2)
                            : Colors.grey.withValues(alpha: 0.2),
                      ),
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }
}
