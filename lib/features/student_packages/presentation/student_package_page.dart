import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/utils/formatters.dart';
import '../../../shared/models/lesson.dart';
import '../../../shared/models/student.dart';
import '../../../shared/models/student_package.dart';
import '../../../shared/providers/providers.dart';

class StudentLessonPackagePage extends ConsumerStatefulWidget {
  const StudentLessonPackagePage({super.key});

  @override
  ConsumerState<StudentLessonPackagePage> createState() =>
      _StudentLessonPackagePageState();
}

class _StudentLessonPackagePageState
    extends ConsumerState<StudentLessonPackagePage> {
  Student? _selectedStudent;
  Lesson? _selectedLesson;
  bool _isLoading = false;

  Future<bool> _assignPackage() async {
    if (_selectedStudent == null || _selectedLesson == null) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('O‘quvchi va Dars turini tanlang!')));
      return false;
    }

    setState(() => _isLoading = true);
    try {
      await ref.read(connectivityServiceProvider).assertConnected();
      final adminUser = ref.read(firebaseAuthProvider).currentUser;
      final adminUid = adminUser?.uid ?? 'system_admin';

      final package = StudentPackage(
        id: '',
        studentId: _selectedStudent!.id,
        studentName: _selectedStudent!.fullName,
        lessonId: _selectedLesson!.id,
        lessonNameSnapshot: _selectedLesson!.name,
        unitDurationMinutesSnapshot: _selectedLesson!.unitDurationMinutes,
        totalUnitsSnapshot: _selectedLesson!.totalUnits,
        pricePerUnitSnapshot: _selectedLesson!.pricePerUnit,
        totalDurationMinutesSnapshot: _selectedLesson!.totalDurationMinutes,
        totalPriceSnapshot: _selectedLesson!.totalPrice,
        usedUnits: 0,
        remainingUnits: _selectedLesson!.totalUnits,
        status: 'ACTIVE',
        isActive: true,
      );

      await ref
          .read(studentPackageRepositoryProvider)
          .createPackage(package, adminUid);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('Dars paketi o‘quvchiga biriktirildi!')));
        setState(() {
          _selectedStudent = null;
          _selectedLesson = null;
        });
      }
      return true;
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text(e.toString().replaceAll('Exception: ', ''))));
      }
      return false;
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showAssignPackageDialog(
    AsyncValue<List<Student>> studentsAsync,
    AsyncValue<List<Lesson>> lessonsAsync,
  ) {
    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text('Yangi Paket Biriktirish'),
              content: SizedBox(
                width: 400,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    studentsAsync.when(
                      data: (students) {
                        final activeStudents =
                            students.where((s) => s.isActive).toList();
                        return DropdownButtonFormField<Student>(
                          initialValue: _selectedStudent,
                          decoration: const InputDecoration(
                              labelText: 'O‘quvchini Tanlang'),
                          items: activeStudents
                              .map((s) => DropdownMenuItem(
                                  value: s, child: Text(s.fullName)))
                              .toList(),
                          onChanged: (val) {
                            setDialogState(() => _selectedStudent = val);
                            setState(() => _selectedStudent = val);
                          },
                        );
                      },
                      loading: () => const CircularProgressIndicator(),
                      error: (_, __) => const Text('Xatolik'),
                    ),
                    const SizedBox(height: 16),
                    lessonsAsync.when(
                      data: (lessons) {
                        final activeLessons =
                            lessons.where((l) => l.isActive).toList();
                        return DropdownButtonFormField<Lesson>(
                          initialValue: _selectedLesson,
                          decoration: const InputDecoration(
                              labelText: 'Dars Paketini Tanlang'),
                          items: activeLessons
                              .map((l) => DropdownMenuItem(
                                  value: l,
                                  child: Text(
                                      '${l.name} (${l.totalUnits} soat / ${AppFormatters.formatMoney(l.totalPrice)})')))
                              .toList(),
                          onChanged: (val) {
                            setDialogState(() => _selectedLesson = val);
                            setState(() => _selectedLesson = val);
                          },
                        );
                      },
                      loading: () => const CircularProgressIndicator(),
                      error: (_, __) => const Text('Xatolik'),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Bekor qilish'),
                ),
                ElevatedButton(
                  onPressed: _isLoading
                      ? null
                      : () async {
                          setDialogState(() => _isLoading = true);
                          final success = await _assignPackage();
                          if (success && context.mounted) {
                            Navigator.pop(context);
                          }
                          setDialogState(() => _isLoading = false);
                        },
                  child: _isLoading
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                              color: Colors.white, strokeWidth: 2))
                      : const Text('Biriktirish'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final studentsAsync = ref.watch(studentsStreamProvider);
    final lessonsAsync = ref.watch(lessonsStreamProvider);
    final packagesAsync = ref.watch(studentPackagesStreamProvider);

    // Telefonda sarlavhani MainLayout ko'rsatadi.
    final isMobile = MediaQuery.of(context).size.width < 900;

    return Scaffold(
      floatingActionButton: isMobile
          ? FloatingActionButton(
              tooltip: 'Yangi Paket Biriktirish',
              onPressed: () =>
                  _showAssignPackageDialog(studentsAsync, lessonsAsync),
              child: const Icon(Icons.add),
            )
          : null,
      appBar: isMobile ? null : AppBar(
        title: const Text('O‘quvchiga Dars Paketini Biriktirish'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            tooltip: 'Yangi Paket Biriktirish',
            onPressed: () => _showAssignPackageDialog(studentsAsync, lessonsAsync),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Biriktirilgan Paketlar Ro‘yxati',
                style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 16),
            Expanded(
              child: packagesAsync.when(
                data: (packages) {
                  final activePackages =
                      packages.where((p) => p.isActive).toList();

                  if (activePackages.isEmpty) {
                    return const Center(
                        child: Text('Paketlar biriktirilmagan.'));
                  }

                  final packagesByStudent = <String, List<StudentPackage>>{};
                  for (final pkg in activePackages) {
                    packagesByStudent.putIfAbsent(pkg.studentName, () => []).add(pkg);
                  }
                  
                  final sortedStudents = packagesByStudent.keys.toList()..sort();

                  return ListView.builder(
                    itemCount: sortedStudents.length,
                    itemBuilder: (context, index) {
                      final studentName = sortedStudents[index];
                      final studentPackages = packagesByStudent[studentName]!;
                      
                      return Card(
                        margin: const EdgeInsets.only(bottom: 8),
                        child: ExpansionTile(
                          shape: const Border(),
                          collapsedShape: const Border(),
                          title: Text(studentName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                          subtitle: Text('${studentPackages.length} ta dars biriktirilgan'),
                          children: studentPackages.map((pkg) {
                            return Column(
                              children: [
                                const Divider(height: 1),
                                ListTile(
                                  title: Text(
                                      pkg.lessonNameSnapshot,
                                      style:
                                          const TextStyle(fontWeight: FontWeight.bold)),
                                  subtitle: Text(
                                      'Jami: ${pkg.totalUnitsSnapshot} soat | Qolgan: ${pkg.remainingUnits} soat | Narxi: ${AppFormatters.formatMoney(pkg.totalPriceSnapshot)}'),
                                  trailing: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Chip(
                                        label: Text(pkg.status,
                                            style: const TextStyle(
                                                fontSize: 12,
                                                fontWeight: FontWeight.bold)),
                                        backgroundColor: pkg.status == 'ACTIVE'
                                            ? Colors.blue.withValues(alpha: 0.2)
                                            : Colors.grey.withValues(alpha: 0.2),
                                      ),
                                      if (pkg.status == 'ACTIVE')
                                        IconButton(
                                          icon: const Icon(Icons.cancel_outlined,
                                              color: Colors.redAccent),
                                          tooltip: 'Paketni bekor qilish',
                                          onPressed: () async {
                                            final reasonController =
                                                TextEditingController();
                                            showDialog(
                                              context: context,
                                              builder: (context) => AlertDialog(
                                                title:
                                                    const Text('Paketni Bekor Qilish'),
                                                content: TextField(
                                                    controller: reasonController,
                                                    decoration: const InputDecoration(
                                                        labelText:
                                                            'Bekor qilish sababi')),
                                                actions: [
                                                  TextButton(
                                                      onPressed: () =>
                                                          Navigator.pop(context),
                                                      child: const Text('Orqaga')),
                                                  ElevatedButton(
                                                    onPressed: () async {
                                                      try {
                                                        await ref
                                                            .read(
                                                                connectivityServiceProvider)
                                                            .assertConnected();
                                                        final adminUser = ref
                                                            .read(firebaseAuthProvider)
                                                            .currentUser;
                                                        await ref
                                                            .read(
                                                                studentPackageRepositoryProvider)
                                                            .cancelPackage(
                                                                pkg.id,
                                                                reasonController.text,
                                                                adminUser?.uid ??
                                                                    'system_admin');
                                                      } catch (e) {
                                                        if (context.mounted) {
                                                          ScaffoldMessenger.of(context)
                                                              .showSnackBar(SnackBar(
                                                                  content: Text(e
                                                                      .toString()
                                                                      .replaceAll(
                                                                          'Exception: ',
                                                                          ''))));
                                                        }
                                                      }
                                                      if (context.mounted) {
                                                        Navigator.pop(context);
                                                      }
                                                    },
                                                    child: const Text('Bekor qilish'),
                                                  ),
                                                ],
                                              ),
                                            );
                                          },
                                        ),
                                    ],
                                  ),
                                ),
                              ],
                            );
                          }).toList(),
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
