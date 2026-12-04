import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/services/teacher_balance_service.dart';
import '../../../core/utils/formatters.dart';
import '../../../shared/models/teacher.dart';
import '../../../shared/providers/providers.dart';

class TeacherDetailsPage extends ConsumerWidget {
  final Teacher teacher;

  const TeacherDetailsPage({super.key, required this.teacher});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final assignmentsAsync = ref.watch(teacherAssignmentsStreamProvider);
    // Faqat shu o'qituvchining darslari.
    final sessionsAsync = ref.watch(teacherSessionsStreamProvider(teacher.id));
    final paymentsAsync = ref.watch(teacherPaymentsStreamProvider);

    final teacherSessions = (sessionsAsync.asData?.value ?? [])
        .where((s) => s.status == 'COMPLETED')
        .toList();

    final teacherPaymentsList = (paymentsAsync.asData?.value ?? [])
        .where((p) => p.teacherId == teacher.id)
        .toList();

    final totalEarned =
        teacherSessions.fold<int>(0, (sum, s) => sum + s.teacherAmount);
    final totalPaidOut =
        teacherPaymentsList.fold<int>(0, (sum, p) => sum + p.amount);
    final balance = TeacherBalanceService.calculateTeacherBalance(
      completedSessions: teacherSessions,
      payments: teacherPaymentsList,
    );

    final assignedLessons = (assignmentsAsync.asData?.value ?? [])
        .where((a) => a.teacherId == teacher.id && a.isActive)
        .toList();

    return Scaffold(
      appBar: AppBar(title: Text('O‘qituvchi: ${teacher.fullName}')),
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
                    Text(teacher.fullName,
                        style: Theme.of(context).textTheme.titleLarge),
                    const SizedBox(height: 8),
                    Text(
                        'Telefon: ${teacher.phone.isNotEmpty ? teacher.phone : "-"}'),
                    Text(
                        'Mutaxassislik: ${teacher.specialization.isNotEmpty ? teacher.specialization : "-"}'),
                    if (teacher.note.isNotEmpty) Text('Izoh: ${teacher.note}'),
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
                    Text('Moliyaviy Xulosa',
                        style: Theme.of(context).textTheme.titleLarge),
                    const Divider(),
                    ListTile(
                        title: const Text('O‘tilgan darslar soni'),
                        trailing: Text('${teacherSessions.length} ta',
                            style:
                                const TextStyle(fontWeight: FontWeight.bold))),
                    ListTile(
                        title: const Text('Ishlab topgan jami summa'),
                        trailing: Text(AppFormatters.formatMoney(totalEarned),
                            style: const TextStyle(
                                color: Colors.greenAccent,
                                fontWeight: FontWeight.bold))),
                    ListTile(
                        title: const Text('Berilgan jami summa'),
                        trailing: Text(AppFormatters.formatMoney(totalPaidOut),
                            style: const TextStyle(
                                color: Colors.cyan,
                                fontWeight: FontWeight.bold))),
                    ListTile(
                        title: const Text('Berilishi kerak bo‘lgan qoldiq'),
                        trailing: Text(AppFormatters.formatMoney(balance),
                            style: const TextStyle(
                                color: Colors.amberAccent,
                                fontWeight: FontWeight.bold,
                                fontSize: 18))),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            Text('Biriktirilgan Darslar',
                style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 8),
            if (assignedLessons.isEmpty)
              const Card(
                  child: Padding(
                      padding: EdgeInsets.all(16),
                      child: Text('Biriktirilgan darslar mavjud emas.')))
            else
              Card(
                child: ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: assignedLessons.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (context, index) {
                    final assign = assignedLessons[index];
                    return ListTile(
                      title: Text(assign.lessonName,
                          style: const TextStyle(fontWeight: FontWeight.bold)),
                      trailing: Text('Foiz: ${assign.teacherPercentage}%',
                          style: const TextStyle(
                              color: Colors.indigoAccent,
                              fontWeight: FontWeight.bold)),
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
