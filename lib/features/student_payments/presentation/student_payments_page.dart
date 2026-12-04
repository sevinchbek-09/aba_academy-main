import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../core/utils/formatters.dart';
import '../../../shared/models/session_student.dart';
import '../../../shared/models/student.dart';
import '../../../shared/models/student_payment.dart';
import '../../../shared/providers/providers.dart';

class StudentPaymentsPage extends ConsumerStatefulWidget {
  const StudentPaymentsPage({super.key});

  @override
  ConsumerState<StudentPaymentsPage> createState() =>
      _StudentPaymentsPageState();
}

class _StudentPaymentsPageState extends ConsumerState<StudentPaymentsPage> {
  Student? _selectedStudent;
  final _amountController = TextEditingController();
  final _noteController = TextEditingController();
  String _paymentMethod = 'CASH';
  bool _isLoading = false;
  bool _showManualForm = false;

  @override
  void dispose() {
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  void _submitPayment() async {
    if (_selectedStudent == null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('O‘quvchini tanlang!')));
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

      final payment = StudentPayment(
        id: '',
        studentId: _selectedStudent!.id,
        studentName: _selectedStudent!.fullName,
        amount: amount,
        paymentMethod: _paymentMethod,
        paymentDate: DateTime.now(),
        note: _noteController.text.trim(),
      );

      await ref
          .read(paymentRepositoryProvider)
          .addStudentPayment(payment, adminUid);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('To‘lov muvaffaqiyatli qabul qilindi!')));
        _amountController.clear();
        _noteController.clear();
        setState(() => _selectedStudent = null);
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

  /// "Oldim" — mashg'ulot uchun bitta o'quvchidan pul qabul qilish.
  Future<void> _collectFromSession(SessionStudent item) async {
    final amountController =
        TextEditingController(text: item.outstandingAmount.toString());
    String method = 'CASH';
    bool isSaving = false;

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (dialogContext, setDialogState) {
            return AlertDialog(
              title: const Text('To‘lovni qabul qilish'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(item.studentNameSnapshot,
                      style: const TextStyle(
                          fontWeight: FontWeight.bold, fontSize: 16)),
                  const SizedBox(height: 4),
                  Text(
                    '${item.lessonNameSnapshot} · '
                    '${item.sessionStartTime != null ? DateFormat('d MMM, HH:mm').format(item.sessionStartTime!) : "-"}',
                    style: TextStyle(fontSize: 12, color: Theme.of(context).hintColor),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: amountController,
                    keyboardType: TextInputType.number,
                    autofocus: true,
                    decoration: const InputDecoration(
                      labelText: 'Summa',
                      suffixText: 'so‘m',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: method,
                    decoration: const InputDecoration(
                      labelText: 'To‘lov usuli',
                      border: OutlineInputBorder(),
                    ),
                    items: const [
                      DropdownMenuItem(value: 'CASH', child: Text('Naqd pul')),
                      DropdownMenuItem(
                          value: 'CARD', child: Text('Plastik karta')),
                      DropdownMenuItem(
                          value: 'TRANSFER', child: Text('Bank o‘tkazmasi')),
                    ],
                    onChanged: (val) =>
                        setDialogState(() => method = val ?? 'CASH'),
                  ),
                ],
              ),
              actions: [
                if (!isSaving)
                  TextButton(
                    onPressed: () => Navigator.pop(dialogContext),
                    child: const Text('Bekor qilish'),
                  ),
                ElevatedButton.icon(
                  style:
                      ElevatedButton.styleFrom(backgroundColor: Colors.green),
                  icon: isSaving
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                              color: Colors.white, strokeWidth: 2))
                      : const Icon(Icons.check),
                  label: const Text('Oldim'),
                  onPressed: isSaving
                      ? null
                      : () async {
                          final amount =
                              int.tryParse(amountController.text.trim()) ?? 0;
                          if (amount <= 0) return;

                          setDialogState(() => isSaving = true);
                          final messenger = ScaffoldMessenger.of(context);
                          final navigator = Navigator.of(dialogContext);

                          try {
                            await ref
                                .read(connectivityServiceProvider)
                                .assertConnected();
                            final adminUid = ref
                                    .read(firebaseAuthProvider)
                                    .currentUser
                                    ?.uid ??
                                'system_admin';

                            await ref
                                .read(sessionRepositoryProvider)
                                .collectStudentPayment(
                                  sessionId: item.sessionId,
                                  sessionStudentId: item.id,
                                  amount: amount,
                                  paymentMethod: method,
                                  adminUid: adminUid,
                                );

                            navigator.pop();
                            messenger.showSnackBar(SnackBar(
                              content: Text(
                                  '${item.studentNameSnapshot}: ${AppFormatters.formatMoney(amount)} qabul qilindi'),
                              backgroundColor: Colors.green,
                            ));
                          } catch (e) {
                            setDialogState(() => isSaving = false);
                            messenger.showSnackBar(SnackBar(
                              content: Text(
                                  e.toString().replaceAll('Exception: ', '')),
                              backgroundColor: Colors.red,
                            ));
                          }
                        },
                ),
              ],
            );
          },
        );
      },
    );

    amountController.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final pendingAsync = ref.watch(pendingStudentPaymentsProvider);
    final paymentsAsync = ref.watch(studentPaymentsStreamProvider);
    final isMobile = MediaQuery.of(context).size.width < 900;

    return Scaffold(
      appBar: isMobile
          ? null
          : AppBar(title: const Text('O‘quvchi To‘lovlarini Qabul Qilish')),
      body: Padding(
        padding: EdgeInsets.all(isMobile ? 12 : 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildPendingSection(pendingAsync),
            const SizedBox(height: 16),
            _buildManualForm(),
            const SizedBox(height: 24),
            Text('Kiritilgan To‘lovlar Tarixi',
                style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            Expanded(
              child: paymentsAsync.when(
                data: (payments) {
                  if (payments.isEmpty) {
                    return const Center(child: Text('To‘lovlar mavjud emas.'));
                  }
                  final sorted = [...payments]
                    ..sort((a, b) => b.paymentDate.compareTo(a.paymentDate));

                  return ListView.builder(
                    itemCount: sorted.length,
                    itemBuilder: (context, index) {
                      final p = sorted[index];
                      return Card(
                        margin: const EdgeInsets.only(bottom: 8),
                        child: ListTile(
                          leading: const CircleAvatar(
                            backgroundColor: Color(0xFF10B981),
                            child:
                                Icon(Icons.arrow_downward, color: Colors.white),
                          ),
                          title: Text(p.studentName,
                              style:
                                  const TextStyle(fontWeight: FontWeight.bold)),
                          subtitle: Text(
                              'Turi: ${p.paymentMethod} | Sana: ${AppFormatters.formatDate(p.paymentDate)}'),
                          trailing: Text(AppFormatters.formatMoney(p.amount),
                              style: const TextStyle(
                                  color: Color(0xFF10B981),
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

  /// To'lov kutayotgan darslar — mashg'ulot bo'yicha guruhlangan.
  Widget _buildPendingSection(AsyncValue<List<SessionStudent>> pendingAsync) {
    final pending = pendingAsync.asData?.value ?? const <SessionStudent>[];

    // Mashg'ulot bo'yicha guruhlaymiz.
    final grouped = <String, List<SessionStudent>>{};
    for (final item in pending) {
      grouped.putIfAbsent(item.sessionId, () => []).add(item);
    }
    final groups = grouped.values.toList()
      ..sort((a, b) {
        final aTime = a.first.sessionStartTime ?? DateTime(2000);
        final bTime = b.first.sessionStartTime ?? DateTime(2000);
        return bTime.compareTo(aTime);
      });

    final totalDue =
        pending.fold<int>(0, (total, e) => total + e.outstandingAmount);

    return Card(
      color: pending.isEmpty ? null : Colors.orange.withValues(alpha: 0.08),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  pending.isEmpty
                      ? Icons.check_circle_outline
                      : Icons.notifications_active,
                  color: pending.isEmpty ? Colors.green : Colors.orangeAccent,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    pending.isEmpty
                        ? 'To‘lov kutayotgan dars yo‘q'
                        : 'To‘lov kutilmoqda: ${pending.length} o‘quvchi',
                    style: const TextStyle(
                        fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                ),
                if (pending.isNotEmpty)
                  Text(
                    AppFormatters.formatMoney(totalDue),
                    style: const TextStyle(
                        color: Colors.orangeAccent,
                        fontWeight: FontWeight.bold,
                        fontSize: 16),
                  ),
              ],
            ),
            if (pendingAsync.hasError)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  'Ro‘yxatni o‘qib bo‘lmadi: ${pendingAsync.error}',
                  style: const TextStyle(color: Colors.redAccent, fontSize: 12),
                ),
              ),
            if (groups.isNotEmpty) ...[
              const Divider(height: 20),
              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 280),
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: groups.length,
                  separatorBuilder: (_, __) => const Divider(height: 16),
                  itemBuilder: (context, index) =>
                      _buildSessionGroup(groups[index]),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildSessionGroup(List<SessionStudent> items) {
    final first = items.first;
    final time = first.sessionStartTime;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(Icons.event_note, size: 16, color: Theme.of(context).hintColor),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                '${first.lessonNameSnapshot.isEmpty ? "Mashg‘ulot" : first.lessonNameSnapshot}'
                '${time != null ? " · ${DateFormat('d MMM, HH:mm').format(time)}" : ""}'
                '${first.teacherNameSnapshot.isEmpty ? "" : " · ${first.teacherNameSnapshot}"}',
                style: TextStyle(
                    fontSize: 12,
                    color: Theme.of(context).hintColor,
                    fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ...items.map((item) => Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 14,
                    backgroundColor: Colors.orangeAccent.withValues(alpha: 0.2),
                    child: Text(
                      item.studentNameSnapshot.isEmpty
                          ? '?'
                          : item.studentNameSnapshot[0].toUpperCase(),
                      style: const TextStyle(
                          fontSize: 12, color: Colors.orangeAccent),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(item.studentNameSnapshot,
                        style: const TextStyle(fontWeight: FontWeight.w500)),
                  ),
                  Text(
                    AppFormatters.formatMoney(item.outstandingAmount),
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(width: 12),
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green,
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      visualDensity: VisualDensity.compact,
                    ),
                    icon: const Icon(Icons.payments, size: 16),
                    label: const Text('Oldim'),
                    onPressed: () => _collectFromSession(item),
                  ),
                ],
              ),
            )),
      ],
    );
  }

  /// Darsga bog'liq bo'lmagan (qo'lda) to'lov kiritish formasi.
  Widget _buildManualForm() {
    final studentsAsync = ref.watch(studentsStreamProvider);

    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            InkWell(
              onTap: () => setState(() => _showManualForm = !_showManualForm),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Row(
                  children: [
                    const Icon(Icons.add_card, size: 20),
                    const SizedBox(width: 8),
                    const Expanded(
                      child: Text('Qo‘lda to‘lov kiritish (avans / boshqa)',
                          style: TextStyle(fontWeight: FontWeight.bold)),
                    ),
                    Icon(_showManualForm
                        ? Icons.expand_less
                        : Icons.expand_more),
                  ],
                ),
              ),
            ),
            if (_showManualForm) ...[
              const Divider(),
              Wrap(
                spacing: 16,
                runSpacing: 12,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  SizedBox(
                    width: 240,
                    child: studentsAsync.when(
                      data: (students) {
                        final activeStudents =
                            students.where((s) => s.isActive).toList();
                        return DropdownButtonFormField<Student>(
                          initialValue: _selectedStudent,
                          decoration: const InputDecoration(
                              labelText: 'O‘quvchini Tanlang *'),
                          items: activeStudents
                              .map((s) => DropdownMenuItem(
                                  value: s, child: Text(s.fullName)))
                              .toList(),
                          onChanged: (val) =>
                              setState(() => _selectedStudent = val),
                        );
                      },
                      loading: () => const LinearProgressIndicator(),
                      error: (_, __) => const Text('Xatolik'),
                    ),
                  ),
                  SizedBox(
                    width: 200,
                    child: TextField(
                      controller: _amountController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                          labelText: 'Summa *', suffixText: 'so‘m'),
                    ),
                  ),
                  SizedBox(
                    width: 200,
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
                            value: 'TRANSFER', child: Text('Bank o‘tkazmasi')),
                      ],
                      onChanged: (val) =>
                          setState(() => _paymentMethod = val ?? 'CASH'),
                    ),
                  ),
                  SizedBox(
                    width: 220,
                    child: TextField(
                      controller: _noteController,
                      decoration: const InputDecoration(labelText: 'Izoh'),
                    ),
                  ),
                  ElevatedButton(
                    onPressed: _isLoading ? null : _submitPayment,
                    child: _isLoading
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                                color: Colors.white, strokeWidth: 2))
                        : const Text('To‘lovni Saqlash'),
                  ),
                ],
              ),
              const SizedBox(height: 8),
            ],
          ],
        ),
      ),
    );
  }
}
