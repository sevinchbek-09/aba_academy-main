import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../shared/models/lesson.dart';
import '../../../shared/models/teacher.dart';
import '../../../shared/models/teacher_assignment.dart';
import '../../../shared/providers/providers.dart';

class TeacherLessonAssignmentPage extends ConsumerStatefulWidget {
  const TeacherLessonAssignmentPage({super.key});

  @override
  ConsumerState<TeacherLessonAssignmentPage> createState() =>
      _TeacherLessonAssignmentPageState();
}

class _TeacherLessonAssignmentPageState
    extends ConsumerState<TeacherLessonAssignmentPage> {
  Lesson? _selectedLesson;
  Teacher? _selectedTeacher;
  final _percentageController = TextEditingController();
  bool _isLoading = false;

  Future<bool> _assignTeacher() async {
    if (_selectedLesson == null || _selectedTeacher == null) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Dars va O‘qituvchini tanlang!')));
      return false;
    }

    final customPercentage = int.tryParse(_percentageController.text) ??
        _selectedLesson!.defaultTeacherPercentage;

    setState(() => _isLoading = true);
    try {
      await ref.read(connectivityServiceProvider).assertConnected();
      final adminUser = ref.read(firebaseAuthProvider).currentUser;
      final adminUid = adminUser?.uid ?? 'system_admin';

      final assignment = TeacherAssignment(
        id: '',
        lessonId: _selectedLesson!.id,
        lessonName: _selectedLesson!.name,
        teacherId: _selectedTeacher!.id,
        teacherName: _selectedTeacher!.fullName,
        teacherPercentage: customPercentage,
        isActive: true,
      );

      await ref
          .read(teacherAssignmentRepositoryProvider)
          .assignTeacher(assignment, adminUid);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('O‘qituvchi muvaffaqiyatli biriktirildi!')));
        _percentageController.clear();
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

  void _showAssignTeacherDialog(
    AsyncValue<List<Teacher>> teachersAsync,
    AsyncValue<List<Lesson>> lessonsAsync,
  ) {
    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text('Yangi Biriktirish Yaratish'),
              content: SizedBox(
                width: 400,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    lessonsAsync.when(
                      data: (lessons) {
                        final activeLessons =
                            lessons.where((l) => l.isActive).toList();
                        return DropdownButtonFormField<Lesson>(
                          initialValue: _selectedLesson,
                          decoration: const InputDecoration(
                              labelText: 'Dars Turini Tanlang'),
                          items: activeLessons
                              .map((l) => DropdownMenuItem(
                                  value: l, child: Text(l.name)))
                              .toList(),
                          onChanged: (val) {
                            setDialogState(() {
                              _selectedLesson = val;
                              if (val != null) {
                                _percentageController.text =
                                    val.defaultTeacherPercentage.toString();
                              }
                            });
                            setState(() {
                              _selectedLesson = val;
                            });
                          },
                        );
                      },
                      loading: () => const CircularProgressIndicator(),
                      error: (_, __) => const Text('Xatolik'),
                    ),
                    const SizedBox(height: 16),
                    teachersAsync.when(
                      data: (teachers) {
                        final activeTeachers =
                            teachers.where((t) => t.isActive).toList();
                        return DropdownButtonFormField<Teacher>(
                          initialValue: _selectedTeacher,
                          decoration: const InputDecoration(
                              labelText: 'O‘qituvchini Tanlang'),
                          items: activeTeachers
                              .map((t) => DropdownMenuItem(
                                  value: t, child: Text(t.fullName)))
                              .toList(),
                          onChanged: (val) {
                            setDialogState(() => _selectedTeacher = val);
                            setState(() => _selectedTeacher = val);
                          },
                        );
                      },
                      loading: () => const CircularProgressIndicator(),
                      error: (_, __) => const Text('Xatolik'),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: _percentageController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                          labelText: 'Individual Foiz (%)',
                          suffixText: '%'),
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
                          final success = await _assignTeacher();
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
    final teachersAsync = ref.watch(teachersStreamProvider);
    final lessonsAsync = ref.watch(lessonsStreamProvider);
    final assignmentsAsync = ref.watch(teacherAssignmentsStreamProvider);

    // Telefonda sarlavhani MainLayout ko'rsatadi.
    final isMobile = MediaQuery.of(context).size.width < 900;

    return Scaffold(
      floatingActionButton: isMobile
          ? FloatingActionButton(
              tooltip: 'Yangi Biriktirish',
              onPressed: () =>
                  _showAssignTeacherDialog(teachersAsync, lessonsAsync),
              child: const Icon(Icons.add),
            )
          : null,
      appBar: isMobile ? null : AppBar(
        title: const Text('O‘qituvchini Darsga Biriktirish'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            tooltip: 'Yangi Biriktirish',
            onPressed: () => _showAssignTeacherDialog(teachersAsync, lessonsAsync),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Mavjud Biriktirishlar Ro‘yxati',
                style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 16),
            Expanded(
              child: assignmentsAsync.when(
                data: (assignments) {
                  final activeAssignments =
                      assignments.where((a) => a.isActive).toList();

                  if (activeAssignments.isEmpty) {
                    return const Center(
                        child: Text('Biriktirilgan o‘qituvchilar yo‘q.'));
                  }

                  return ListView.builder(
                    itemCount: activeAssignments.length,
                    itemBuilder: (context, index) {
                      final assign = activeAssignments[index];

                      return Card(
                        margin: const EdgeInsets.only(bottom: 8),
                        child: ListTile(
                          title: Text(
                              '${assign.lessonName} ➔ ${assign.teacherName}',
                              style:
                                  const TextStyle(fontWeight: FontWeight.bold)),
                          subtitle: Text(
                              'Pedagog ulushi: ${assign.teacherPercentage}%'),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                icon: const Icon(Icons.edit,
                                    color: Colors.indigoAccent),
                                onPressed: () {
                                  final controller = TextEditingController(
                                      text:
                                          assign.teacherPercentage.toString());
                                  showDialog(
                                    context: context,
                                    builder: (context) => AlertDialog(
                                      title: const Text('Foizni Tahrirlash'),
                                      content: TextField(
                                          controller: controller,
                                          keyboardType: TextInputType.number,
                                          decoration: const InputDecoration(
                                              labelText: 'Yangi Foiz (%)')),
                                      actions: [
                                        TextButton(
                                            onPressed: () =>
                                                Navigator.pop(context),
                                            child: const Text('Bekor qilish')),
                                        ElevatedButton(
                                          onPressed: () async {
                                            final val =
                                                int.tryParse(controller.text);
                                            if (val != null) {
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
                                                        teacherAssignmentRepositoryProvider)
                                                    .updateAssignment(
                                                        assign.id,
                                                        val,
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
                                            }
                                            if (context.mounted) {
                                              Navigator.pop(context);
                                            }
                                          },
                                          child: const Text('Saqlash'),
                                        ),
                                      ],
                                    ),
                                  );
                                },
                              ),
                              IconButton(
                                icon: const Icon(Icons.delete_outline,
                                    color: Colors.redAccent),
                                onPressed: () async {
                                  try {
                                    await ref
                                        .read(connectivityServiceProvider)
                                        .assertConnected();
                                    final adminUser = ref
                                        .read(firebaseAuthProvider)
                                        .currentUser;
                                    await ref
                                        .read(
                                            teacherAssignmentRepositoryProvider)
                                        .deactivateAssignment(assign.id,
                                            adminUser?.uid ?? 'system_admin');
                                  } catch (e) {
                                    if (context.mounted) {
                                      ScaffoldMessenger.of(context)
                                          .showSnackBar(SnackBar(
                                              content: Text(e
                                                  .toString()
                                                  .replaceAll(
                                                      'Exception: ', ''))));
                                    }
                                  }
                                },
                              ),
                            ],
                          ),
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
