import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../core/services/student_balance_service.dart';
import '../../../core/utils/formatters.dart';
import '../../../shared/models/student_payment.dart';
import '../../../shared/providers/providers.dart';

/// Hisob harakati: to'lov (+) yoki o'tilgan dars (−).
class _LedgerEntry {
  final DateTime date;
  final String title;
  final String subtitle;
  final int amount;
  final bool isPayment;

  const _LedgerEntry({
    required this.date,
    required this.title,
    required this.subtitle,
    required this.amount,
    required this.isPayment,
  });
}

/// Har bir o'quvchining moliyaviy holati: qancha to'lagan, qancha darsdan
/// foydalangan va qancha qarzi bor.
class StudentBalancesPage extends ConsumerStatefulWidget {
  const StudentBalancesPage({super.key});

  @override
  ConsumerState<StudentBalancesPage> createState() =>
      _StudentBalancesPageState();
}

class _StudentBalancesPageState extends ConsumerState<StudentBalancesPage> {
  final _searchController = TextEditingController();
  String _filter = 'ALL'; // ALL | DEBT | PREPAID

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final balancesAsync = ref.watch(studentBalancesProvider);
    final isMobile = MediaQuery.of(context).size.width < 900;

    return Scaffold(
      appBar: isMobile
          ? null
          : AppBar(
              title: const Text('O‘quvchilar Balansi'),
              actions: [
                IconButton(
                  icon: const Icon(Icons.refresh),
                  tooltip: 'Yangilash',
                  onPressed: () => ref.invalidate(studentBalancesProvider),
                ),
              ],
            ),
      body: balancesAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('Balanslarni hisoblab bo‘lmadi:\n$err',
                    textAlign: TextAlign.center),
                const SizedBox(height: 12),
                ElevatedButton.icon(
                  icon: const Icon(Icons.refresh),
                  label: const Text('Qayta urinish'),
                  onPressed: () => ref.invalidate(studentBalancesProvider),
                ),
              ],
            ),
          ),
        ),
        data: (all) {
          final query = _searchController.text.trim().toLowerCase();
          final rows = all.where((r) {
            if (_filter == 'DEBT' && !r.hasDebt) return false;
            if (_filter == 'PREPAID' && r.prepaid <= 0) return false;
            if (query.isNotEmpty &&
                !r.student.fullName.toLowerCase().contains(query)) {
              return false;
            }
            return true;
          }).toList();

          final totalDebt = all.fold<int>(0, (total, r) => total + r.debt);
          final totalPrepaid =
              all.fold<int>(0, (total, r) => total + r.prepaid);
          final debtorCount = all.where((r) => r.hasDebt).length;

          return Column(
            children: [
              _buildSummaryBar(
                  isMobile, totalDebt, totalPrepaid, debtorCount, all.length),
              _buildFilterBar(isMobile),
              Expanded(
                child: rows.isEmpty
                    ? const Center(child: Text('O‘quvchi topilmadi.'))
                    : ListView.builder(
                        padding: EdgeInsets.symmetric(
                            horizontal: isMobile ? 8 : 24, vertical: 8),
                        itemCount: rows.length,
                        itemBuilder: (context, index) =>
                            _buildRow(rows[index], isMobile),
                      ),
              ),
            ],
          );
        },
      ),
    );
  }

  /// Uchta umumiy ko'rsatkich — bir qatorda, kenglikni teng bo'lishib.
  ///
  /// Tor ekranda (telefon) kartalar ixchamlashadi: ikonka tepada, matn
  /// ostida — shunda uchalasi baribir bitta qatorga sig'adi.
  Widget _buildSummaryBar(bool isMobile, int totalDebt, int totalPrepaid,
      int debtorCount, int studentCount) {
    return Padding(
      padding: EdgeInsets.fromLTRB(isMobile ? 8 : 24, 16, isMobile ? 8 : 24, 0),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final compact = constraints.maxWidth < 620;
          final gap = compact ? 8.0 : 12.0;

          return IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: _summaryCard(
                    'Jami qarzdorlik',
                    AppFormatters.formatMoney(totalDebt),
                    Colors.redAccent,
                    Icons.trending_down,
                    compact: compact,
                  ),
                ),
                SizedBox(width: gap),
                Expanded(
                  child: _summaryCard(
                    'Qarzdorlar',
                    '$debtorCount / $studentCount',
                    Colors.orangeAccent,
                    Icons.people_outline,
                    compact: compact,
                  ),
                ),
                SizedBox(width: gap),
                Expanded(
                  child: _summaryCard(
                    'Oldindan to‘langan',
                    AppFormatters.formatMoney(totalPrepaid),
                    Colors.greenAccent,
                    Icons.savings_outlined,
                    compact: compact,
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _summaryCard(
    String title,
    String value,
    Color color,
    IconData icon, {
    required bool compact,
  }) {
    final valueText = FittedBox(
      fit: BoxFit.scaleDown,
      alignment: compact ? Alignment.center : Alignment.centerLeft,
      child: Text(
        value,
        maxLines: 1,
        style: TextStyle(
          fontSize: compact ? 16 : 18,
          fontWeight: FontWeight.bold,
          color: color,
        ),
      ),
    );

    final titleText = Text(
      title,
      maxLines: 2,
      textAlign: compact ? TextAlign.center : TextAlign.start,
      style: TextStyle(fontSize: 11, color: Theme.of(context).hintColor),
    );

    return Container(
      padding: EdgeInsets.symmetric(
          horizontal: compact ? 8 : 16, vertical: compact ? 12 : 14),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: compact
          ? Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, color: color, size: 20),
                const SizedBox(height: 6),
                valueText,
                const SizedBox(height: 2),
                titleText,
              ],
            )
          : Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(icon, color: color, size: 22),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      titleText,
                      const SizedBox(height: 2),
                      valueText,
                    ],
                  ),
                ),
              ],
            ),
    );
  }

  Widget _buildFilterBar(bool isMobile) {
    return Padding(
      padding: EdgeInsets.fromLTRB(isMobile ? 8 : 24, 16, isMobile ? 8 : 24, 0),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _searchController,
              decoration: const InputDecoration(
                hintText: 'O‘quvchini qidirish...',
                prefixIcon: Icon(Icons.search),
                isDense: true,
              ),
              onChanged: (_) => setState(() {}),
            ),
          ),
          const SizedBox(width: 12),
          SegmentedButton<String>(
            segments: const [
              ButtonSegment(value: 'ALL', label: Text('Hammasi')),
              ButtonSegment(value: 'DEBT', label: Text('Qarzdor')),
              ButtonSegment(value: 'PREPAID', label: Text('Avans')),
            ],
            selected: {_filter},
            showSelectedIcon: false,
            onSelectionChanged: (value) =>
                setState(() => _filter = value.first),
          ),
        ],
      ),
    );
  }

  /// Hisobni to'ldirish — o'quvchi balansiga pul qo'shish.
  Future<void> _showTopUpDialog(StudentBalanceSummary row) async {
    final amountController =
        TextEditingController(text: row.debt > 0 ? row.debt.toString() : '');
    final noteController = TextEditingController();
    String method = 'CASH';
    bool isSaving = false;

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          title: const Text('Hisobni to‘ldirish'),
          content: SizedBox(
            width: 360,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(row.student.fullName,
                    style: const TextStyle(
                        fontWeight: FontWeight.bold, fontSize: 16)),
                const SizedBox(height: 4),
                Text(
                  row.hasDebt
                      ? 'Joriy qarzi: ${AppFormatters.formatMoney(row.debt)}'
                      : 'Joriy balansi: ${AppFormatters.formatMoney(row.balance)}',
                  style: TextStyle(
                    fontSize: 12,
                    color: row.hasDebt ? Colors.redAccent : Colors.greenAccent,
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: amountController,
                  keyboardType: TextInputType.number,
                  autofocus: true,
                  decoration: const InputDecoration(
                    labelText: 'Summa *',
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
                const SizedBox(height: 12),
                TextField(
                  controller: noteController,
                  decoration: const InputDecoration(
                    labelText: 'Izoh (ixtiyoriy)',
                    border: OutlineInputBorder(),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            if (!isSaving)
              TextButton(
                onPressed: () => Navigator.pop(dialogContext),
                child: const Text('Bekor qilish'),
              ),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
              icon: isSaving
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                          color: Colors.white, strokeWidth: 2))
                  : const Icon(Icons.add_card),
              label: const Text('To‘ldirish'),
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
                        final adminUid =
                            ref.read(firebaseAuthProvider).currentUser?.uid ??
                                'system_admin';

                        await ref
                            .read(paymentRepositoryProvider)
                            .addStudentPayment(
                              StudentPayment(
                                id: '',
                                studentId: row.student.id,
                                studentName: row.student.fullName,
                                amount: amount,
                                paymentMethod: method,
                                paymentDate: DateTime.now(),
                                note: noteController.text.trim(),
                              ),
                              adminUid,
                            );

                        ref.invalidate(studentBalancesProvider);
                        navigator.pop();
                        messenger.showSnackBar(SnackBar(
                          content: Text(
                              '${row.student.fullName}: ${AppFormatters.formatMoney(amount)} hisobga qo‘shildi'),
                          backgroundColor: Colors.green,
                        ));
                      } catch (e) {
                        setDialogState(() => isSaving = false);
                        messenger.showSnackBar(SnackBar(
                          content:
                              Text(e.toString().replaceAll('Exception: ', '')),
                          backgroundColor: Colors.red,
                        ));
                      }
                    },
            ),
          ],
        ),
      ),
    );

    amountController.dispose();
    noteController.dispose();
  }

  /// O'quvchi hisobi: barcha to'lovlar va o'tilgan darslar tarixi.
  void _showStudentLedger(StudentBalanceSummary row) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).cardColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.8,
        minChildSize: 0.5,
        maxChildSize: 0.95,
        builder: (sheetContext, scrollController) => Consumer(
          builder: (context, ref, _) {
            final paymentsAsync =
                ref.watch(studentPaymentHistoryProvider(row.student.id));
            final sessionsAsync =
                ref.watch(studentSessionsStreamProvider(row.student.id));

            final payments = paymentsAsync.asData?.value ?? [];
            final sessions = sessionsAsync.asData?.value ?? [];

            final totalPaid =
                payments.fold<int>(0, (total, p) => total + p.amount);
            final completed =
                sessions.where((s) => s.status == 'COMPLETED').toList();
            final completedCost = completed.fold<int>(
                0, (total, s) => total + s.priceForStudent(row.student.id));
            final balance = totalPaid - completedCost;

            // Bitta vaqt o'qi: to'lovlar (+) va o'tilgan darslar (−).
            final entries = <_LedgerEntry>[
              for (final p in payments)
                _LedgerEntry(
                  date: p.paymentDate,
                  title: 'To‘lov qabul qilindi',
                  subtitle: [
                    _methodLabel(p.paymentMethod),
                    if (p.note.trim().isNotEmpty) p.note.trim(),
                  ].join(' · '),
                  amount: p.amount,
                  isPayment: true,
                ),
              for (final s in completed)
                _LedgerEntry(
                  date: s.startTime,
                  title: s.lessonNameSnapshot.isEmpty
                      ? 'Mashg‘ulot'
                      : s.lessonNameSnapshot,
                  subtitle: [
                    if (s.teacherNameSnapshot.isNotEmpty) s.teacherNameSnapshot,
                    if (s.isGroupSession) 'guruhli dars',
                  ].join(' · '),
                  amount: s.priceForStudent(row.student.id),
                  isPayment: false,
                ),
            ]..sort((a, b) => b.date.compareTo(a.date));

            final isLoading = paymentsAsync.isLoading || sessionsAsync.isLoading;

            return Column(
              children: [
                const SizedBox(height: 8),
                Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Theme.of(context).dividerColor,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(row.student.fullName,
                                style: const TextStyle(
                                    fontSize: 18, fontWeight: FontWeight.bold)),
                            if (row.student.phone.isNotEmpty)
                              Text(row.student.phone,
                                  style: TextStyle(
                                      fontSize: 12, color: Theme.of(context).hintColor)),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'O‘quvchi kartasi',
                        icon: const Icon(Icons.open_in_new),
                        onPressed: () {
                          Navigator.pop(sheetContext);
                          context.push('/students/details',
                              extra: row.student);
                        },
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Row(
                    children: [
                      _ledgerStat('To‘lagan', totalPaid, Colors.greenAccent),
                      _ledgerStat(
                          'Darslar qiymati', completedCost, Colors.amberAccent),
                      _ledgerStat(
                        balance < 0 ? 'Qarzi' : 'Balans',
                        balance < 0 ? -balance : balance,
                        balance < 0 ? Colors.redAccent : Colors.greenAccent,
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 4),
                  child: SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      style:
                          ElevatedButton.styleFrom(backgroundColor: Colors.green),
                      icon: const Icon(Icons.add_card),
                      label: const Text('Hisobni to‘ldirish'),
                      onPressed: () {
                        Navigator.pop(sheetContext);
                        _showTopUpDialog(row);
                      },
                    ),
                  ),
                ),
                const Divider(height: 24),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Row(
                    children: [
                      const Text('Hisob harakatlari',
                          style: TextStyle(fontWeight: FontWeight.bold)),
                      const Spacer(),
                      Text('${entries.length} ta yozuv',
                          style: TextStyle(
                              fontSize: 11, color: Theme.of(context).hintColor)),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                Expanded(
                  child: isLoading && entries.isEmpty
                      ? const Center(child: CircularProgressIndicator())
                      : entries.isEmpty
                          ? const Center(
                              child: Text('Hali hech qanday harakat yo‘q.'))
                          : ListView.separated(
                              controller: scrollController,
                              padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                              itemCount: entries.length,
                              separatorBuilder: (_, __) =>
                                  const Divider(height: 12),
                              itemBuilder: (context, index) =>
                                  _buildLedgerTile(entries[index]),
                            ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _ledgerStat(String label, int value, Color color) {
    return Expanded(
      child: Container(
        margin: const EdgeInsets.only(right: 8),
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.10),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Column(
          children: [
            Text(label,
                style: TextStyle(fontSize: 10, color: Theme.of(context).hintColor)),
            const SizedBox(height: 2),
            FittedBox(
              child: Text(AppFormatters.formatMoney(value),
                  style:
                      TextStyle(color: color, fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLedgerTile(_LedgerEntry entry) {
    final color = entry.isPayment ? Colors.greenAccent : Colors.amberAccent;

    return Row(
      children: [
        CircleAvatar(
          radius: 16,
          backgroundColor: color.withValues(alpha: 0.15),
          child: Icon(
            entry.isPayment ? Icons.arrow_downward : Icons.school_outlined,
            size: 16,
            color: color,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(entry.title,
                  style: const TextStyle(fontWeight: FontWeight.w600)),
              const SizedBox(height: 2),
              Text(
                [
                  DateFormat('d MMMM yyyy, HH:mm').format(entry.date),
                  if (entry.subtitle.isNotEmpty) entry.subtitle,
                ].join(' · '),
                style: TextStyle(fontSize: 11, color: Theme.of(context).hintColor),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        Text(
          '${entry.isPayment ? "+" : "−"}${AppFormatters.formatMoney(entry.amount)}',
          style: TextStyle(color: color, fontWeight: FontWeight.bold),
        ),
      ],
    );
  }

  String _methodLabel(String method) {
    switch (method) {
      case 'CARD':
        return 'Plastik karta';
      case 'TRANSFER':
        return 'Bank o‘tkazmasi';
      default:
        return 'Naqd pul';
    }
  }

  Widget _buildRow(StudentBalanceSummary row, bool isMobile) {
    final color = row.hasDebt
        ? Colors.redAccent
        : (row.prepaid > 0 ? Colors.greenAccent : Theme.of(context).hintColor);

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        // Ustiga bosilganda — barcha to'lovlar va darslar tarixi.
        onTap: () => _showStudentLedger(row),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              CircleAvatar(
                backgroundColor: color.withValues(alpha: 0.2),
                child: Text(
                  row.student.fullName.isEmpty
                      ? '?'
                      : row.student.fullName[0].toUpperCase(),
                  style: TextStyle(color: color, fontWeight: FontWeight.bold),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 3,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(row.student.fullName,
                        style: const TextStyle(
                            fontWeight: FontWeight.bold, fontSize: 15)),
                    const SizedBox(height: 2),
                    Text(
                      '${row.completedSessions} ta o‘tilgan dars'
                      '${row.student.phone.isEmpty ? "" : " · ${row.student.phone}"}',
                      style:
                          TextStyle(fontSize: 11, color: Theme.of(context).hintColor),
                    ),
                  ],
                ),
              ),
              if (!isMobile) ...[
                _amountCell('To‘lagan', row.totalPaid, Colors.greenAccent),
                _amountCell(
                    'Darslar qiymati', row.completedCost, Colors.amberAccent),
              ],
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: color.withValues(alpha: 0.5)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      row.hasDebt
                          ? 'Qarzi'
                          : (row.prepaid > 0 ? 'Avans' : 'Balans'),
                      style: TextStyle(fontSize: 10, color: Theme.of(context).hintColor),
                    ),
                    Text(
                      AppFormatters.formatMoney(
                          row.hasDebt ? row.debt : row.balance),
                      style: TextStyle(
                          color: color,
                          fontWeight: FontWeight.bold,
                          fontSize: 15),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              IconButton(
                tooltip: 'Hisobni to‘ldirish',
                icon: const Icon(Icons.add_card, color: Colors.green),
                onPressed: () => _showTopUpDialog(row),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _amountCell(String label, int value, Color color) {
    return Expanded(
      flex: 2,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text(label,
              style: TextStyle(fontSize: 10, color: Theme.of(context).hintColor)),
          const SizedBox(height: 2),
          Text(AppFormatters.formatMoney(value),
              style: TextStyle(color: color, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}
