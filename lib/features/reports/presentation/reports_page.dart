import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/utils/formatters.dart';
import '../../../shared/models/session.dart';
import '../../../shared/models/session_student.dart';
import '../../../shared/models/student_payment.dart';
import '../../../shared/providers/providers.dart';
import 'package:intl/intl.dart';

class ReportsPage extends ConsumerStatefulWidget {
  const ReportsPage({super.key});

  @override
  ConsumerState<ReportsPage> createState() => _ReportsPageState();
}

class _ReportsPageState extends ConsumerState<ReportsPage> {
  String _selectedTab = 'DAILY'; // DAILY, WEEKLY, MONTHLY

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final range = _periodRange(now);

    // Faqat tanlangan davr o'qiladi - butun kolleksiya emas.
    final sessionsAsync = ref.watch(sessionsInRangeStreamProvider(range));
    final studentPaymentsAsync =
        ref.watch(studentPaymentsInRangeStreamProvider(range));
    final teacherPaymentsAsync =
        ref.watch(teacherPaymentsInRangeStreamProvider(range));

    final allSessions = sessionsAsync.asData?.value ?? [];
    final studentPayments = studentPaymentsAsync.asData?.value ?? [];
    final teacherPayments = teacherPaymentsAsync.asData?.value ?? [];

    // Filter ALL sessions for the period (exclude cancelled, rescheduled, missed)
    final periodSessions = allSessions.where((s) {
      if (s.status == 'CANCELLED' || s.status == 'RESCHEDULED') return false;
      return _isInPeriod(s.sessionDate, now);
    }).toList();

    // Today's sessions (for daily breakdown)
    final todaySessions = allSessions.where((s) {
      if (s.status == 'CANCELLED' || s.status == 'RESCHEDULED') return false;
      return s.sessionDate.year == today.year &&
          s.sessionDate.month == today.month &&
          s.sessionDate.day == today.day;
    }).toList();

    // Use todaySessions for DAILY tab, periodSessions for others
    final targetSessions = _selectedTab == 'DAILY' ? todaySessions : periodSessions;

    // --- Key Metrics ---
    // Exclude MISSED from active sessions (only PLANNED, IN_PROGRESS, COMPLETED)
    final activeSessions = targetSessions.where((s) => s.status == 'PLANNED' || s.status == 'IN_PROGRESS' || s.status == 'COMPLETED').toList();
    final totalLessons = activeSessions.length;
    final completedLessons = activeSessions.where((s) => s.status == 'COMPLETED').toList();
    final inProgressLessons = activeSessions.where((s) => s.status == 'IN_PROGRESS').toList();
    final plannedLessons = activeSessions.where((s) => s.status == 'PLANNED').toList();

    // Financial
    // Guruhli darsda `totalSessionPrice` barcha a'zolar summasini beradi.
    final totalExpectedIncome = targetSessions.fold<int>(0, (total, s) => total + s.totalSessionPrice);
    final completedIncome = completedLessons.fold<int>(0, (total, s) => total + s.totalSessionPrice);
    final teacherShare = completedLessons.fold<int>(0, (total, s) => total + s.teacherAmount);
    final centerShare = completedLessons.fold<int>(0, (total, s) => total + s.centerAmount);

    // To'lov qabul qilingan darslar (`paymentCollected` - pul olingani;
    // `financialApplied` esa paketdan soat yechilganini bildiradi).
    final paidSessions = targetSessions.where((s) => s.paymentCollected).toList();
    final unpaidSessions = targetSessions.where((s) => !s.paymentCollected && (s.status == 'COMPLETED' || s.status == 'IN_PROGRESS')).toList();
    final paidAmount = paidSessions.fold<int>(0, (total, s) => total + s.collectedAmount);

    // Student payments in period
    final filteredStudentPayments = studentPayments.where((p) => _isInPeriod(p.paymentDate, now)).toList();
    final totalStudentPaymentsSum = filteredStudentPayments.fold<int>(0, (total, p) => total + p.amount);

    // Teacher payments in period
    final filteredTeacherPayments = teacherPayments.where((p) => _isInPeriod(p.paymentDate, now)).toList();
    final totalTeacherPaidOutSum = filteredTeacherPayments.fold<int>(0, (total, p) => total + p.amount);

    final isMobile = MediaQuery.of(context).size.width < 900;

    return Scaffold(
      appBar: isMobile ? null : AppBar(title: const Text('Moliyaviy va Analitik Hisobotlar')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Tab selector
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  ChoiceChip(
                    label: const Text('Bugun'),
                    selected: _selectedTab == 'DAILY',
                    onSelected: (_) => setState(() => _selectedTab = 'DAILY'),
                  ),
                  const SizedBox(width: 8),
                  ChoiceChip(
                    label: const Text('Haftalik'),
                    selected: _selectedTab == 'WEEKLY',
                    onSelected: (_) => setState(() => _selectedTab = 'WEEKLY'),
                  ),
                  const SizedBox(width: 8),
                  ChoiceChip(
                    label: const Text('Oylik'),
                    selected: _selectedTab == 'MONTHLY',
                    onSelected: (_) => setState(() => _selectedTab = 'MONTHLY'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // --- 1. Darslar Holati ---
            _buildSectionTitle(context, 'Darslar Holati', _periodLabel()),
            const SizedBox(height: 8),
            _buildStatsGrid([
              _StatItem('Jami darslar', '$totalLessons ta', Icons.calendar_today, Theme.of(context).colorScheme.onSurface, onTap: () => _showSessionsBottomSheet(context, 'Jami darslar', activeSessions)),
              _StatItem('Yakunlangan', '${completedLessons.length} ta', Icons.check_circle, Colors.greenAccent, onTap: () => _showSessionsBottomSheet(context, 'Yakunlangan darslar', completedLessons)),
              _StatItem('Jarayonda', '${inProgressLessons.length} ta', Icons.play_circle_fill, Colors.amber, onTap: () => _showSessionsBottomSheet(context, 'Jarayondagi darslar', inProgressLessons)),
              _StatItem('Rejalashtirilgan', '${plannedLessons.length} ta', Icons.schedule, Colors.blueAccent, onTap: () => _showSessionsBottomSheet(context, 'Rejalashtirilgan darslar', plannedLessons)),
            ]),
            const SizedBox(height: 16),

            // Detailed status breakdown
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Batafsil Status', style: Theme.of(context).textTheme.titleSmall),
                    const SizedBox(height: 8),
                    _buildStatusRow('Yakunlangan (tugagan)', completedLessons.length, Colors.green),
                    _buildStatusRow('Jarayonda (boshlangan)', inProgressLessons.length, Colors.amber),
                    _buildStatusRow('Rejalashtirilgan (boshlanmagan)', plannedLessons.length, Colors.blue),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),

            // --- 2. Moliyaviy Hisobot ---
            _buildSectionTitle(context, 'Moliyaviy Hisobot', _periodLabel()),
            const SizedBox(height: 8),
            _buildStatsGrid([
              _StatItem('Kutilgan daromad', AppFormatters.formatMoney(totalExpectedIncome), Icons.trending_up, Colors.blueAccent),
              _StatItem('Yakunlangan daromad', AppFormatters.formatMoney(completedIncome), Icons.check_circle, Colors.greenAccent),
              _StatItem('Markaz ulushi', AppFormatters.formatMoney(centerShare), Icons.business, Colors.purpleAccent),
              _StatItem('O\'qituvchi ulushi', AppFormatters.formatMoney(teacherShare), Icons.person, Colors.orangeAccent),
            ]),
            const SizedBox(height: 16),

            // --- 3. To'lov Holati ---
            _buildSectionTitle(context, 'To\'lov Holati', _periodLabel()),
            const SizedBox(height: 8),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  children: [
                    _buildPaymentRow('Pul olingan darslar', '${paidSessions.length} ta', Colors.green),
                    _buildPaymentRow('Pul olinmagan darslar', '${unpaidSessions.length} ta', Colors.red),
                    const Divider(),
                    _buildPaymentRow('Olingan summa', AppFormatters.formatMoney(paidAmount), Colors.greenAccent),
                    _buildPaymentRow('Olinmagan summa', AppFormatters.formatMoney(completedIncome - paidAmount > 0 ? completedIncome - paidAmount : 0), Colors.redAccent),
                    const Divider(),
                    _buildPaymentRow('O\'quvchilardan tushgan to\'lov', AppFormatters.formatMoney(totalStudentPaymentsSum), Colors.cyan),
                    _buildPaymentRow('O\'qituvchilarga to\'langan', AppFormatters.formatMoney(totalTeacherPaidOutSum), Colors.amber),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),

            // --- 4. Kunlik darslar ro'yxati ---
            _buildSectionTitle(context, 'Kunlik darslar ro\'yxati', '${activeSessions.length} ta'),
            const SizedBox(height: 8),
            ...activeSessions.map((s) => _buildDailySessionCard(context, s, ref)),

            const SizedBox(height: 80), // Bottom padding for nav bar
          ],
        ),
      ),
    );
  }

  /// Tanlangan tab uchun Firestore'dan o'qiladigan sana oralig'i.
  ///
  /// Chegaralar kun boshiga normallashtiriladi - shu sababli `build`
  /// har safar chaqirilganda ham bir xil provider kaliti hosil bo'ladi.
  SessionRange _periodRange(DateTime now) {
    final today = DateTime(now.year, now.month, now.day);
    final tomorrow = today.add(const Duration(days: 1));

    if (_selectedTab == 'DAILY') {
      return (from: today, to: tomorrow);
    }
    if (_selectedTab == 'WEEKLY') {
      return (from: today.subtract(const Duration(days: 7)), to: tomorrow);
    }
    return (
      from: DateTime(now.year, now.month, 1),
      to: DateTime(now.year, now.month + 1, 1),
    );
  }

  bool _isInPeriod(DateTime date, DateTime now) {
    if (_selectedTab == 'DAILY') {
      return date.year == now.year && date.month == now.month && date.day == now.day;
    } else if (_selectedTab == 'WEEKLY') {
      final diff = now.difference(date).inDays;
      return diff >= 0 && diff <= 7;
    } else {
      return date.year == now.year && date.month == now.month;
    }
  }

  String _periodLabel() {
    if (_selectedTab == 'DAILY') return 'Bugun';
    if (_selectedTab == 'WEEKLY') return 'Oxirgi 7 kun';
    return 'Shu oy';
  }

  Widget _buildSectionTitle(BuildContext context, String title, String subtitle) {
    return Row(
      children: [
        Text(title, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
        const SizedBox(width: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
          decoration: BoxDecoration(
            color: Colors.blueAccent.withValues(alpha: 0.2),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(subtitle, style: const TextStyle(fontSize: 12, color: Colors.blueAccent)),
        ),
      ],
    );
  }

  Widget _buildStatsGrid(List<_StatItem> items) {
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 8,
      crossAxisSpacing: 8,
      childAspectRatio: 2.2,
      children: items.map((item) {
        return Card(
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: item.onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Row(
                    children: [
                      Icon(item.icon, size: 16, color: item.color),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(item.label, style: TextStyle(fontSize: 11, color: Theme.of(context).hintColor), overflow: TextOverflow.ellipsis),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(item.value, style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: item.color)),
                ],
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildStatusRow(String label, int count, Color color) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Container(width: 10, height: 10, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
          const SizedBox(width: 8),
          Expanded(child: Text(label, style: const TextStyle(fontSize: 13))),
          Text('$count ta', style: TextStyle(fontWeight: FontWeight.bold, color: color)),
        ],
      ),
    );
  }

  Widget _buildPaymentRow(String label, String value, Color color) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(child: Text(label, style: const TextStyle(fontSize: 13))),
          Text(value, style: TextStyle(fontWeight: FontWeight.bold, color: color)),
        ],
      ),
    );
  }

  Widget _buildDailySessionCard(BuildContext context, SessionModel s, WidgetRef ref) {
    Color statusColor;
    String statusLabel;
    switch (s.status) {
      case 'COMPLETED':
        statusColor = Colors.green;
        statusLabel = 'Tugagan';
        break;
      case 'IN_PROGRESS':
        statusColor = Colors.amber;
        statusLabel = 'Jarayonda';
        break;
      default:
        statusColor = Colors.blueAccent;
        statusLabel = 'Rejalashtirilgan';
    }

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Top row: lesson name + status
            Row(
              children: [
                Container(
                  width: 8, height: 8,
                  decoration: BoxDecoration(color: statusColor, shape: BoxShape.circle),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '${s.lessonNameSnapshot} — ${s.studentNameSnapshot}',
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(statusLabel, style: TextStyle(fontSize: 11, color: statusColor, fontWeight: FontWeight.bold)),
                ),
              ],
            ),
            const SizedBox(height: 8),
            // Info row
            Row(
              children: [
                Icon(Icons.access_time, size: 14, color: Theme.of(context).hintColor),
                const SizedBox(width: 4),
                Text('${AppFormatters.formatTime(s.startTime)} - ${AppFormatters.formatTime(s.endTime)}', style: TextStyle(fontSize: 12, color: Theme.of(context).hintColor)),
                const SizedBox(width: 12),
                Icon(Icons.person, size: 14, color: Theme.of(context).hintColor),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(s.teacherNameSnapshot, style: TextStyle(fontSize: 12, color: Theme.of(context).hintColor), overflow: TextOverflow.ellipsis),
                ),
              ],
            ),
            const SizedBox(height: 8),
            // Payment row
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  AppFormatters.formatMoney(s.sessionPrice),
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                ),
                if (s.financialApplied)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.green.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.check_circle, color: Colors.green, size: 14),
                        SizedBox(width: 4),
                        Text('To\'langan', style: TextStyle(color: Colors.green, fontSize: 12, fontWeight: FontWeight.bold)),
                      ],
                    ),
                  )
                else if (s.status == 'COMPLETED' || s.status == 'IN_PROGRESS')
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.orange,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                      textStyle: const TextStyle(fontSize: 12),
                    ),
                    icon: const Icon(Icons.payment, size: 16),
                    label: const Text('Pul olish'),
                    onPressed: () => _showCollectPaymentDialog(s, ref),
                  )
                else
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.grey.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text('Kutilmoqda', style: TextStyle(color: Theme.of(context).hintColor, fontSize: 12)),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _showCollectPaymentDialog(SessionModel session, WidgetRef ref) {
    final amountController =
        TextEditingController(text: session.totalSessionPrice.toString());
    String paymentMethod = 'CASH';
    bool isFullyPaid = true;
    bool isSaving = false;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (stateContext, setDialogState) {
            return AlertDialog(
              title: const Text('Pul olish', style: TextStyle(fontSize: 16)),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('${session.lessonNameSnapshot} — ${session.studentNameSnapshot}', style: const TextStyle(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 4),
                  Text('Dars narxi: ${AppFormatters.formatMoney(session.sessionPrice)}', style: const TextStyle(fontSize: 13)),
                  const SizedBox(height: 16),
                  TextField(
                    controller: amountController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Summa',
                      suffixText: 'so\'m',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: paymentMethod,
                    decoration: const InputDecoration(
                      labelText: 'To\'lov usuli',
                      border: OutlineInputBorder(),
                    ),
                    items: const [
                      DropdownMenuItem(value: 'CASH', child: Text('Naqd')),
                      DropdownMenuItem(value: 'CARD', child: Text('Karta')),
                      DropdownMenuItem(value: 'TRANSFER', child: Text('O\'tkazma')),
                    ],
                    onChanged: (val) => setDialogState(() => paymentMethod = val ?? 'CASH'),
                  ),
                  const SizedBox(height: 16),
                  CheckboxListTile(
                    title: const Text('To\'lov yakunlandi (yopish)', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
                    subtitle: const Text('Dars to\'lig\'icha to\'langanini bildiradi', style: TextStyle(fontSize: 11)),
                    value: isFullyPaid,
                    onChanged: (val) => setDialogState(() => isFullyPaid = val ?? true),
                    controlAffinity: ListTileControlAffinity.leading,
                    contentPadding: EdgeInsets.zero,
                    dense: true,
                  ),
                ],
              ),
              actions: [
                if (!isSaving)
                  TextButton(
                    onPressed: () => Navigator.pop(dialogContext),
                    child: const Text('Bekor qilish'),
                  ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
                  onPressed: isSaving ? null : () async {
                    final amount = int.tryParse(amountController.text.trim()) ?? 0;
                    if (amount <= 0) return;

                    setDialogState(() => isSaving = true);

                    // `await` dan keyin `context` ishlatilmasligi uchun.
                    final messenger = ScaffoldMessenger.of(context);
                    final navigator = Navigator.of(dialogContext);

                    try {
                      final adminUser = ref.read(firebaseAuthProvider).currentUser;
                      final adminUid = adminUser?.uid ?? 'system_admin';

                      final payment = StudentPayment(
                        id: '',
                        studentId: session.studentId,
                        studentName: session.studentNameSnapshot,
                        amount: amount,
                        paymentMethod: paymentMethod,
                        paymentDate: DateTime.now(),
                        note: 'Dars: ${session.lessonNameSnapshot} (${AppFormatters.formatTime(session.startTime)})',
                      );

                      await ref.read(paymentRepositoryProvider).addStudentPayment(payment, adminUid).timeout(const Duration(seconds: 5));

                      if (isFullyPaid) {
                        // DIQQAT: `financialApplied` - paketdan soat yechilgani.
                        // To'lov uchun alohida `paymentCollected` maydoni bor,
                        // uni repository orqali belgilaymiz (audit log bilan).
                        await ref
                            .read(sessionRepositoryProvider)
                            .markPaymentCollected(
                              sessionId: session.id,
                              amount: amount,
                              adminUid: adminUid,
                            )
                            .timeout(const Duration(seconds: 5));
                      }

                      navigator.pop(); // Close only after success
                      messenger.showSnackBar(
                        SnackBar(content: Text('${AppFormatters.formatMoney(amount)} muvaffaqiyatli qabul qilindi!'), backgroundColor: Colors.green),
                      );
                    } catch (e) {
                      setDialogState(() => isSaving = false);
                      messenger.showSnackBar(
                        SnackBar(content: Text('Xatolik (yoki internet yo\'q): $e'), backgroundColor: Colors.red),
                      );
                    }
                  },
                  child: isSaving 
                      ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                      : const Text('Qabul qilish'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _showSessionsBottomSheet(BuildContext context, String title, List<SessionModel> sessions) {
    if (sessions.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Ushbu holatda darslar yo\'q.')));
      return;
    }
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).cardColor,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(16))),
      builder: (context) {
        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.6,
          maxChildSize: 0.9,
          builder: (context, scrollController) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                      IconButton(
                        icon: const Icon(Icons.close),
                        onPressed: () => Navigator.pop(context),
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(),
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1),
                Expanded(
                  child: ListView.separated(
                    controller: scrollController,
                    itemCount: sessions.length,
                    separatorBuilder: (_, __) => const Divider(height: 1),
                    itemBuilder: (context, index) {
                      final s = sessions[index];
                      return ListTile(
                        leading: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: Colors.blueAccent.withValues(alpha: 0.2),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.class_, color: Colors.blueAccent, size: 20),
                        ),
                        title: Text('${s.lessonNameSnapshot} — ${s.studentNameSnapshot}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                        subtitle: Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text(
                            'Vaqti: ${AppFormatters.formatTime(s.startTime)} - ${AppFormatters.formatTime(s.endTime)}\nO\'qituvchi: ${s.teacherNameSnapshot}',
                            style: const TextStyle(fontSize: 12),
                          ),
                        ),
                        isThreeLine: true,
                        trailing: const Icon(Icons.chevron_right, size: 20),
                        onTap: () {
                          Navigator.pop(context);
                          _showSessionDetails(this.context, s, ref);
                        },
                      );
                    },
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _showSessionDetails(BuildContext context, SessionModel session, WidgetRef ref) {
    final sessionRepo = ref.read(sessionRepositoryProvider);
    final studentsFuture = sessionRepo.getSessionStudents(session.id);
    final dateStr = DateFormat('dd.MM.yyyy').format(session.sessionDate);
    final startStr = DateFormat('HH:mm').format(session.startTime);
    final endStr = DateFormat('HH:mm').format(session.endTime);

    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text(session.lessonNameSnapshot, style: const TextStyle(fontWeight: FontWeight.bold)),
          content: SingleChildScrollView(
            child: ListBody(
              children: [
                if (session.roomNameSnapshot.isNotEmpty)
                  _detailRow('Xona', session.roomNameSnapshot),
                FutureBuilder<List<SessionStudent>>(
                  future: studentsFuture,
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Padding(
                        padding: EdgeInsets.symmetric(vertical: 4),
                        child: Text('O\'quvchilar: Yuklanmoqda...', style: TextStyle()),
                      );
                    }
                    final list = snapshot.data ?? [];
                    if (list.length > 1) {
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('O‘quvchilar:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                            const SizedBox(height: 4),
                            ...list.map((ss) => Padding(
                                  padding: const EdgeInsets.only(left: 12, bottom: 3),
                                  child: Text('• ${ss.studentNameSnapshot}', style: const TextStyle()),
                                )),
                          ],
                        ),
                      );
                    } else if (list.length == 1) {
                      return _detailRow('O‘quvchi', list.first.studentNameSnapshot);
                    } else {
                      return _detailRow('O‘quvchi', session.studentNameSnapshot);
                    }
                  },
                ),
                _detailRow('O‘qituvchi', session.teacherNameSnapshot),
                _detailRow('Sana', dateStr),
                _detailRow('Vaqt', '$startStr – $endStr'),
                _detailRow('Davomiylik', '${session.sessionDurationMinutes} daqiqa (${session.unitsCount} soat)'),
                _detailRow('Umumiy Narxi', AppFormatters.formatMoney(session.totalSessionPrice)),
                _detailRow('Status', session.status),
                if (session.note.isNotEmpty) _detailRow('Izoh', session.note),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Yopish'),
            ),
          ],
        );
      },
    );
  }

  Widget _detailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: RichText(
        text: TextSpan(
          style: const TextStyle(fontSize: 14),
          children: [
            TextSpan(text: '$label: ', style: const TextStyle(fontWeight: FontWeight.bold)),
            TextSpan(text: value),
          ],
        ),
      ),
    );
  }
}

class _StatItem {
  final String label;
  final String value;
  final IconData icon;
  final Color color;
  final VoidCallback? onTap;
  const _StatItem(this.label, this.value, this.icon, this.color, {this.onTap});
}
