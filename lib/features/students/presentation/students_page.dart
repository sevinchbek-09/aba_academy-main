import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../shared/models/student.dart';
import '../../../shared/providers/providers.dart';

class StudentsPage extends ConsumerStatefulWidget {
  const StudentsPage({super.key});

  @override
  ConsumerState<StudentsPage> createState() => _StudentsPageState();
}

class _StudentsPageState extends ConsumerState<StudentsPage> {
  String _searchQuery = '';
  bool? _filterActive;

  void _showStudentDialog([Student? student]) {
    final nameController = TextEditingController(text: student?.fullName ?? '');
    final birthDateController =
        TextEditingController(text: student?.birthDate ?? '');
    final phoneController = TextEditingController(text: student?.phone ?? '');
    final parentNameController =
        TextEditingController(text: student?.parentName ?? '');
    final parentPhoneController =
        TextEditingController(text: student?.parentPhone ?? '');
    final addressController =
        TextEditingController(text: student?.address ?? '');
    final noteController = TextEditingController(text: student?.note ?? '');

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(student == null
            ? 'Yangi O‘quvchi Qo‘shish'
            : 'O‘quvchini Tahrirlash'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                  controller: nameController,
                  decoration: const InputDecoration(labelText: 'Ism-sharif *')),
              const SizedBox(height: 12),
              TextField(
                  controller: birthDateController,
                  decoration: const InputDecoration(
                      labelText: 'Tug‘ilgan sana (masalan: 2018-05-12)')),
              const SizedBox(height: 12),
              TextField(
                  controller: phoneController,
                  decoration:
                      const InputDecoration(labelText: 'Telefon Nomer')),
              const SizedBox(height: 12),
              TextField(
                  controller: parentNameController,
                  decoration:
                      const InputDecoration(labelText: 'Ota-onasi Ismi')),
              const SizedBox(height: 12),
              TextField(
                  controller: parentPhoneController,
                  decoration:
                      const InputDecoration(labelText: 'Ota-onasi Telefoni')),
              const SizedBox(height: 12),
              TextField(
                  controller: addressController,
                  decoration: const InputDecoration(labelText: 'Manzil')),
              const SizedBox(height: 12),
              TextField(
                  controller: noteController,
                  decoration: const InputDecoration(labelText: 'Izoh')),
            ],
          ),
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
                final studentRepo = ref.read(studentRepositoryProvider);

                if (student == null) {
                  final newStudent = Student(
                    id: '',
                    fullName: name,
                    birthDate: birthDateController.text.trim(),
                    phone: phoneController.text.trim(),
                    parentName: parentNameController.text.trim(),
                    parentPhone: parentPhoneController.text.trim(),
                    address: addressController.text.trim(),
                    note: noteController.text.trim(),
                    isActive: true,
                  );
                  await studentRepo.createStudent(newStudent, adminUid);
                } else {
                  final updatedStudent = Student(
                    id: student.id,
                    fullName: name,
                    birthDate: birthDateController.text.trim(),
                    phone: phoneController.text.trim(),
                    parentName: parentNameController.text.trim(),
                    parentPhone: parentPhoneController.text.trim(),
                    address: addressController.text.trim(),
                    note: noteController.text.trim(),
                    isActive: student.isActive,
                  );
                  await studentRepo.updateStudent(updatedStudent, adminUid);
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
    final studentsAsync = ref.watch(studentsStreamProvider);
    final isMobile = MediaQuery.of(context).size.width < 900;

    return Scaffold(
      floatingActionButton: isMobile
          ? FloatingActionButton(
              tooltip: 'Yangi O‘quvchi',
              onPressed: () => _showStudentDialog(),
              child: const Icon(Icons.person_add_alt_1),
            )
          : null,
      appBar: isMobile
          ? null
          : AppBar(
        title: const Text('O‘quvchilar'),
        actions: [
          IconButton(
            icon: const Icon(Icons.person_add_alt_1),
            tooltip: 'Yangi O‘quvchi',
            onPressed: () => _showStudentDialog(),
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
              child: studentsAsync.when(
                data: (students) {
                  final filtered = students.where((s) {
                    final matchesQuery =
                        s.fullName.toLowerCase().contains(_searchQuery);
                    final matchesActive =
                        _filterActive == null || s.isActive == _filterActive;
                    return matchesQuery && matchesActive;
                  }).toList();

                  if (filtered.isEmpty) {
                    return const Center(
                        child: Text('Hech qanday o‘quvchi topilmadi.'));
                  }

                  return ListView.builder(
                    itemCount: filtered.length,
                    itemBuilder: (context, index) {
                      final student = filtered[index];
                      return Card(
                        margin: const EdgeInsets.only(bottom: 12),
                        child: ListTile(
                          onTap: () =>
                              context.push('/students/details', extra: student),
                          leading: CircleAvatar(
                            backgroundColor: Colors.purple.withValues(alpha: 0.2),
                            child: Text(student.fullName.isNotEmpty
                                ? student.fullName[0]
                                : 'S'),
                          ),
                          title: Text(student.fullName,
                              style: const TextStyle(
                                  fontWeight: FontWeight.bold, fontSize: 18)),
                          subtitle: Text(
                              'Ota-onasi: ${student.parentName} (${student.parentPhone}) | Manzil: ${student.address}'),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                icon: const Icon(Icons.account_balance_wallet,
                                    color: Colors.purpleAccent),
                                tooltip: 'Tafsilotlar & Balans',
                                onPressed: () => context
                                    .push('/students/details', extra: student),
                              ),
                              Switch(
                                value: student.isActive,
                                onChanged: (val) async {
                                  try {
                                    await ref
                                        .read(connectivityServiceProvider)
                                        .assertConnected();
                                    final adminUser = ref
                                        .read(firebaseAuthProvider)
                                        .currentUser;
                                    await ref
                                        .read(studentRepositoryProvider)
                                        .changeStudentStatus(student.id, val,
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
                                onPressed: () => _showStudentDialog(student),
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
