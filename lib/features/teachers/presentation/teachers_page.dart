import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../shared/models/teacher.dart';
import '../../../shared/providers/providers.dart';

class TeachersPage extends ConsumerStatefulWidget {
  const TeachersPage({super.key});

  @override
  ConsumerState<TeachersPage> createState() => _TeachersPageState();
}

class _TeachersPageState extends ConsumerState<TeachersPage> {
  String _searchQuery = '';
  bool? _filterActive;

  void _showTeacherDialog([Teacher? teacher]) {
    final nameController = TextEditingController(text: teacher?.fullName ?? '');
    final phoneController = TextEditingController(text: teacher?.phone ?? '');
    final specController =
        TextEditingController(text: teacher?.specialization ?? '');
    final noteController = TextEditingController(text: teacher?.note ?? '');

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(teacher == null
            ? 'Yangi O‘qituvchi Qo‘shish'
            : 'O‘qituvchini Tahrirlash'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
                controller: nameController,
                decoration: const InputDecoration(labelText: 'Ism-sharif *')),
            const SizedBox(height: 12),
            TextField(
                controller: phoneController,
                decoration: const InputDecoration(labelText: 'Telefon Nomer')),
            const SizedBox(height: 12),
            TextField(
                controller: specController,
                decoration: const InputDecoration(
                    labelText: 'Mutaxassislik (masalan: Logoped)')),
            const SizedBox(height: 12),
            TextField(
                controller: noteController,
                decoration: const InputDecoration(labelText: 'Izoh')),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Bekor qilish')),
          ElevatedButton(
            onPressed: () async {
              final name = nameController.text.trim();
              if (name.isEmpty) return;

              try {
                await ref.read(connectivityServiceProvider).assertConnected();
                final adminUser = ref.read(firebaseAuthProvider).currentUser;
                final adminUid = adminUser?.uid ?? 'system_admin';
                final teacherRepo = ref.read(teacherRepositoryProvider);

                if (teacher == null) {
                  final newTeacher = Teacher(
                    id: '',
                    fullName: name,
                    phone: phoneController.text.trim(),
                    specialization: specController.text.trim(),
                    note: noteController.text.trim(),
                    isActive: true,
                  );
                  await teacherRepo.createTeacher(newTeacher, adminUid);
                } else {
                  final updatedTeacher = Teacher(
                    id: teacher.id,
                    fullName: name,
                    phone: phoneController.text.trim(),
                    specialization: specController.text.trim(),
                    note: noteController.text.trim(),
                    isActive: teacher.isActive,
                  );
                  await teacherRepo.updateTeacher(updatedTeacher, adminUid);
                }
                if (context.mounted) Navigator.pop(context);
              } catch (e) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                      content:
                          Text(e.toString().replaceAll('Exception: ', ''))));
                }
              }
            },
            child: const Text('Saqlash'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final teachersAsync = ref.watch(teachersStreamProvider);
    final isMobile = MediaQuery.of(context).size.width < 900;

    return Scaffold(
      floatingActionButton: isMobile
          ? FloatingActionButton(
              tooltip: 'Yangi O‘qituvchi',
              onPressed: () => _showTeacherDialog(),
              child: const Icon(Icons.person_add_alt_1),
            )
          : null,
      appBar: isMobile
          ? null
          : AppBar(
        title: const Text('O‘qituvchilar'),
        actions: [
          IconButton(
            icon: const Icon(Icons.person_add_alt_1),
            tooltip: 'Yangi O‘qituvchi',
            onPressed: () => _showTeacherDialog(),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            if (isMobile) ...[
              TextField(
                decoration: const InputDecoration(
                  hintText: 'Ism-sharif bo‘yicha qidiruv...',
                  prefixIcon: Icon(Icons.search),
                ),
                onChanged: (val) =>
                    setState(() => _searchQuery = val.trim().toLowerCase()),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: DropdownButton<bool?>(
                  value: _filterActive,
                  isExpanded: true,
                  hint: const Text('Holati (Barchasi)'),
                  items: const [
                    DropdownMenuItem(value: null, child: Text('Barchasi')),
                    DropdownMenuItem(value: true, child: Text('Faol')),
                    DropdownMenuItem(value: false, child: Text('Faol emas')),
                  ],
                  onChanged: (val) => setState(() => _filterActive = val),
                ),
              ),
            ] else ...[
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      decoration: const InputDecoration(
                        hintText: 'Ism-sharif bo‘yicha qidiruv...',
                        prefixIcon: Icon(Icons.search),
                      ),
                      onChanged: (val) =>
                          setState(() => _searchQuery = val.trim().toLowerCase()),
                    ),
                  ),
                  const SizedBox(width: 16),
                  DropdownButton<bool?>(
                    value: _filterActive,
                    hint: const Text('Holati (Barchasi)'),
                    items: const [
                      DropdownMenuItem(value: null, child: Text('Barchasi')),
                      DropdownMenuItem(value: true, child: Text('Faol')),
                      DropdownMenuItem(value: false, child: Text('Faol emas')),
                    ],
                    onChanged: (val) => setState(() => _filterActive = val),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 16),
            Expanded(
              child: teachersAsync.when(
                data: (teachers) {
                  final filtered = teachers.where((t) {
                    final matchesQuery =
                        t.fullName.toLowerCase().contains(_searchQuery);
                    final matchesActive =
                        _filterActive == null || t.isActive == _filterActive;
                    return matchesQuery && matchesActive;
                  }).toList();

                  if (filtered.isEmpty) {
                    return const Center(
                        child: Text('Hech qanday o‘qituvchi topilmadi.'));
                  }

                  return ListView.builder(
                    itemCount: filtered.length,
                    itemBuilder: (context, index) {
                      final teacher = filtered[index];
                      return Card(
                        margin: const EdgeInsets.only(bottom: 12),
                        child: ListTile(
                          onTap: () =>
                              context.push('/teachers/details', extra: teacher),
                          leading: CircleAvatar(
                            backgroundColor:
                                const Color(0xFF4F46E5).withValues(alpha: 0.2),
                            child: Text(teacher.fullName.isNotEmpty
                                ? teacher.fullName[0]
                                : 'T'),
                          ),
                          title: Text(teacher.fullName,
                              style: const TextStyle(
                                  fontWeight: FontWeight.bold, fontSize: 18)),
                          subtitle: Text(
                              'Tel: ${teacher.phone.isNotEmpty ? teacher.phone : "-"} | Mutaxassislik: ${teacher.specialization}'),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                icon: const Icon(Icons.analytics_outlined,
                                    color: Color(0xFF10B981)),
                                tooltip: 'Tafsilotlar & Balans',
                                onPressed: () => context
                                    .push('/teachers/details', extra: teacher),
                              ),
                              Switch(
                                value: teacher.isActive,
                                onChanged: (val) async {
                                  try {
                                    await ref
                                        .read(connectivityServiceProvider)
                                        .assertConnected();
                                    final adminUser = ref
                                        .read(firebaseAuthProvider)
                                        .currentUser;
                                    await ref
                                        .read(teacherRepositoryProvider)
                                        .changeTeacherStatus(teacher.id, val,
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
                              IconButton(
                                icon: const Icon(Icons.edit,
                                    color: Colors.indigoAccent),
                                onPressed: () => _showTeacherDialog(teacher),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  );
                },
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (err, stack) => Center(
                    child: Text('Xatolik: $err',
                        style: const TextStyle(color: Colors.redAccent))),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
