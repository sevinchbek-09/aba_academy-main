import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../core/services/dashboard_report_service.dart';
import '../../../core/utils/formatters.dart';
import '../../../shared/providers/providers.dart';

class DashboardPage extends ConsumerWidget {
  const DashboardPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final todayRange = (from: today, to: today.add(const Duration(days: 1)));

    // Kunlik ko'rsatkichlar uchun faqat bugungi hujjatlar o'qiladi.
    final sessionsAsync = ref.watch(sessionsInRangeStreamProvider(todayRange));
    final studentPaymentsAsync =
        ref.watch(studentPaymentsInRangeStreamProvider(todayRange));

    // Butun tarix bo'yicha summalar - aggregate query orqali
    // (kolleksiyalar to'liq o'qilmaydi).
    final completedTotalsAsync = ref.watch(completedSessionTotalsProvider);
    final allStudentPaymentsSum =
        ref.watch(studentPaymentsTotalProvider).asData?.value ?? 0;
    final allTeacherPaymentsSum =
        ref.watch(teacherPaymentsTotalProvider).asData?.value ?? 0;

    final sessions = sessionsAsync.asData?.value ?? [];
    final studentPayments = studentPaymentsAsync.asData?.value ?? [];

    final totalIncome = allStudentPaymentsSum;
    final todayIncomeAmount =
        DashboardReportService.calculateTotalIncome(studentPayments);
    final todayExpectedAmount =
        DashboardReportService.calculateTodayExpectedIncome(sessions);

    // Today's stats
    final todaySessions = sessions.where((s) {
      return s.sessionDate.year == now.year &&
          s.sessionDate.month == now.month &&
          s.sessionDate.day == now.day;
    }).toList();

    final todayCompleted =
        todaySessions.where((s) => s.status == 'COMPLETED').toList();
    final todayIncome =
        todayCompleted.fold<int>(0, (total, s) => total + s.totalSessionPrice);
    final todayTeacherShare =
        todayCompleted.fold<int>(0, (sum, s) => sum + s.teacherAmount);
    final todayCenterShare =
        todayCompleted.fold<int>(0, (sum, s) => sum + s.centerAmount);

    // Balances (butun tarix bo'yicha aggregate summalar)
    final totalStudentPaymentsSum = allStudentPaymentsSum;
    final totalCompletedSessionsCost =
        completedTotalsAsync.asData?.value.totalPrice ?? 0;
    final totalStudentBalanceSum =
        totalStudentPaymentsSum - totalCompletedSessionsCost;

    final totalTeacherEarned =
        completedTotalsAsync.asData?.value.teacherAmount ?? 0;
    final totalTeacherPaidOut = allTeacherPaymentsSum;
    final totalTeacherOutstanding = totalTeacherEarned - totalTeacherPaidOut;

    final isReportLoading = sessionsAsync.isLoading || studentPaymentsAsync.isLoading;
    final hasReportError = sessionsAsync.hasError || studentPaymentsAsync.hasError;

    // Telefonda MainLayout o'z AppBar'ini ko'rsatadi — ikkitasi kerak emas.
    final isMobile = MediaQuery.of(context).size.width < 900;

    return Scaffold(
      appBar: isMobile
          ? null
          : AppBar(title: const Text('Dashboard - Boshqaruv Paneli')),
      body: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
            isMobile ? 12 : 24, isMobile ? 12 : 20, isMobile ? 12 : 24, 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Moliyaviy Ko‘rsatkichlar',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 16),
            LayoutBuilder(
              builder: (context, constraints) {
                final width = constraints.maxWidth;
                final crossAxisCount = width > 1100 ? 3 : (width > 650 ? 2 : 1);
                return GridView.count(
                  crossAxisCount: crossAxisCount,
                  crossAxisSpacing: 16,
                  mainAxisSpacing: 12,
                  childAspectRatio: crossAxisCount == 1 ? 3.8 : 2.5,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  children: [
                    _buildClickableStatCard(
                      context,
                      'Kirgan Jami Pul',
                      AppFormatters.formatMoney(totalIncome),
                      Icons.monetization_on,
                      Colors.teal,
                      () => context.push('/student-payments'),
                      isLoading: isReportLoading,
                      hasError: hasReportError,
                    ),
                    _buildClickableStatCard(
                      context,
                      'Bugun Tushgan Pul',
                      AppFormatters.formatMoney(todayIncomeAmount),
                      Icons.calendar_today,
                      Colors.green,
                      () => context.push('/student-payments'),
                      isLoading: isReportLoading,
                      hasError: hasReportError,
                    ),
                    _buildClickableStatCard(
                      context,
                      'Bugun Tushishi Kerak Bo‘lgan Pul',
                      AppFormatters.formatMoney(todayExpectedAmount),
                      Icons.hourglass_empty,
                      Colors.indigo,
                      () => context.push('/sessions'),
                      isLoading: isReportLoading,
                      hasError: hasReportError,
                    ),
                  ],
                );
              },
            ),
            const SizedBox(height: 32),
            Text(
              'Bugungi Ko‘rsatkichlar (${DateFormat('dd.MM.yyyy').format(now)})',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 16),
            LayoutBuilder(
              builder: (context, constraints) {
                final width = constraints.maxWidth;
                final crossAxisCount = width > 1100 ? 4 : (width > 650 ? 2 : 1);
                return GridView.count(
                  crossAxisCount: crossAxisCount,
                  crossAxisSpacing: 16,
                  mainAxisSpacing: 12,
                  childAspectRatio: crossAxisCount == 1 ? 3.8 : 2.2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  children: [
                    _buildStatCard(
                        context,
                        'Bugungi Mashg‘ulotlar',
                        '${todaySessions.length} ta (Yakunlandi: ${todayCompleted.length})',
                        Icons.event_note,
                        Colors.blue),
                    _buildStatCard(
                        context,
                        'Bugungi Jami Tushum',
                        AppFormatters.formatMoney(todayIncome),
                        Icons.payments,
                        Colors.green),
                    _buildStatCard(
                        context,
                        'Bugungi O‘qituvchilar Ulushi',
                        AppFormatters.formatMoney(todayTeacherShare),
                        Icons.badge,
                        Colors.orange),
                    _buildStatCard(
                        context,
                        'Bugungi Markaz Ulushi',
                        AppFormatters.formatMoney(todayCenterShare),
                        Icons.account_balance,
                        Colors.purple),
                  ],
                );
              },
            ),
            const SizedBox(height: 32),
            Text('Umumiy Balans & Qoldiqlar',
                style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 16),
            LayoutBuilder(
              builder: (context, constraints) {
                final studentCard = _buildBalanceCard(
                  context,
                  'Jami O‘quvchilar Balansi',
                  AppFormatters.formatMoney(totalStudentBalanceSum),
                  Icons.savings_outlined,
                  const Color(0xFF10B981),
                  () => context.push('/balances'),
                );
                final teacherCard = _buildBalanceCard(
                  context,
                  'O‘qituvchilarga Qoldiq',
                  AppFormatters.formatMoney(totalTeacherOutstanding),
                  Icons.account_balance_wallet_outlined,
                  const Color(0xFFF59E0B),
                  () => context.push('/teacher-payments'),
                );

                // Tor ekranda ustma-ust, kengda yonma-yon.
                if (constraints.maxWidth < 650) {
                  return Column(
                    children: [
                      studentCard,
                      const SizedBox(height: 12),
                      teacherCard,
                    ],
                  );
                }
                return Row(
                  children: [
                    Expanded(child: studentCard),
                    const SizedBox(width: 16),
                    Expanded(child: teacherCard),
                  ],
                );
              },
            ),
            const SizedBox(height: 32),
            Text('Bugungi Mashg‘ulotlar Jadvali',
                style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 16),
            if (todaySessions.isEmpty)
              const Card(
                child: Padding(
                    padding: EdgeInsets.all(24),
                    child: Text(
                        'Bugungi kunga rejalashtirilgan mashg‘ulotlar mavjud emas.')),
              )
            else
              ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: todaySessions.length,
                itemBuilder: (context, index) {
                  final s = todaySessions[index];
                  return Card(
                    margin: const EdgeInsets.only(bottom: 8),
                    child: ListTile(
                      title: Text(
                          '${s.lessonNameSnapshot} (${s.studentNameSnapshot})',
                          style: const TextStyle(fontWeight: FontWeight.bold)),
                      subtitle: Text(
                          'Pedagog: ${s.teacherNameSnapshot} | Vaqti: ${DateFormat('HH:mm').format(s.startTime)} - ${DateFormat('HH:mm').format(s.endTime)}'),
                      trailing: Chip(
                        label: Text(s.status,
                            style: const TextStyle(
                                color: Colors.white, fontSize: 12)),
                        backgroundColor: s.status == 'COMPLETED'
                            ? Colors.green
                            : (s.status == 'CANCELLED'
                                ? Colors.red
                                : Colors.indigo),
                      ),
                    ),
                  );
                },
              ),
          ],
        ),
      ),
    );
  }

  /// Umumiy balans kartasi — bosilganda tegishli sahifaga o'tadi.
  Widget _buildBalanceCard(
    BuildContext context,
    String title,
    String value,
    IconData icon,
    Color color,
    VoidCallback onTap,
  ) {
    return Card(
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(icon, color: color, size: 24),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title,
                        style: TextStyle(
                            fontSize: 12,
                            color: Theme.of(context).hintColor)),
                    const SizedBox(height: 4),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(value,
                          style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                              color: color)),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right, color: Theme.of(context).hintColor),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildClickableStatCard(
    BuildContext context,
    String title,
    String value,
    IconData icon,
    Color color,
    VoidCallback onTap, {
    bool isLoading = false,
    bool hasError = false,
  }) {
    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(12)),
                child: Icon(icon, color: color, size: 28),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(title,
                        style:
                            TextStyle(fontSize: 13, color: Theme.of(context).hintColor)),
                    const SizedBox(height: 4),
                    if (isLoading)
                      const SizedBox(
                        height: 16,
                        width: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    else if (hasError)
                      const Text(
                        'Xatolik',
                        style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Colors.redAccent),
                      )
                    else
                      Text(value,
                          style: const TextStyle(
                              fontSize: 18, fontWeight: FontWeight.bold)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatCard(BuildContext context, String title, String value,
      IconData icon, Color color) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(12)),
              child: Icon(icon, color: color, size: 28),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(title,
                      style:
                          TextStyle(fontSize: 13, color: Theme.of(context).hintColor)),
                  const SizedBox(height: 4),
                  Text(value,
                      style: const TextStyle(
                          fontSize: 18, fontWeight: FontWeight.bold)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
