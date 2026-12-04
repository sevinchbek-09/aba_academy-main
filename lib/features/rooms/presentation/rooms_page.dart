import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../shared/models/room.dart';
import '../../../shared/providers/providers.dart';

class RoomsPage extends ConsumerStatefulWidget {
  const RoomsPage({super.key});

  @override
  ConsumerState<RoomsPage> createState() => _RoomsPageState();
}

class _RoomsPageState extends ConsumerState<RoomsPage> {
  bool _isSaving = false;

  void _showRoomDialog({Room? room}) {
    final nameController = TextEditingController(text: room?.name ?? '');
    final capacityController =
        TextEditingController(text: room?.capacity.toString() ?? '1');
    final descController =
        TextEditingController(text: room?.description ?? '');
    final formKey = GlobalKey<FormState>();

    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text(room == null ? 'Yangi Xona' : 'Xonani Tahrirlash'),
          content: SizedBox(
            width: 400,
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: nameController,
                    decoration: const InputDecoration(labelText: 'Xona nomi *'),
                    validator: (v) =>
                        (v == null || v.trim().isEmpty) ? 'Majburiy' : null,
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: capacityController,
                    decoration: const InputDecoration(
                        labelText: 'Sig\'imi (o\'quvchilar soni) *'),
                    keyboardType: TextInputType.number,
                    validator: (v) {
                      if (v == null || v.trim().isEmpty) return 'Majburiy';
                      final n = int.tryParse(v.trim());
                      if (n == null || n < 1) return 'Kamida 1 bo\'lishi kerak';
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: descController,
                    decoration:
                        const InputDecoration(labelText: 'Tavsif (Ixtiyoriy)'),
                    maxLines: 2,
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Bekor qilish'),
            ),
            ElevatedButton(
              onPressed: () async {
                if (!formKey.currentState!.validate()) return;
                Navigator.of(dialogContext).pop();
                await _saveRoom(
                  existingRoom: room,
                  name: nameController.text.trim(),
                  capacity: int.parse(capacityController.text.trim()),
                  description: descController.text.trim(),
                );
              },
              child: const Text('Saqlash'),
            ),
          ],
        );
      },
    );
  }

  Future<void> _saveRoom({
    Room? existingRoom,
    required String name,
    required int capacity,
    required String description,
  }) async {
    if (_isSaving) return;
    setState(() => _isSaving = true);

    try {
      await ref.read(connectivityServiceProvider).assertConnected();
      final adminUid =
          ref.read(firebaseAuthProvider).currentUser?.uid ?? 'system_admin';

      final roomData = Room(
        id: existingRoom?.id ?? '',
        name: name,
        capacity: capacity,
        description: description,
        isActive: existingRoom?.isActive ?? true,
      );

      if (existingRoom == null) {
        await ref.read(roomRepositoryProvider).createRoom(roomData, adminUid);
      } else {
        await ref.read(roomRepositoryProvider).updateRoom(roomData, adminUid);
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(existingRoom == null
                ? 'Xona yaratildi'
                : 'Xona yangilandi'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Xatolik: ${e.toString().replaceAll('Exception: ', '')}'),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _toggleActive(Room room) async {
    try {
      await ref.read(connectivityServiceProvider).assertConnected();
      final adminUid =
          ref.read(firebaseAuthProvider).currentUser?.uid ?? 'system_admin';
      await ref
          .read(roomRepositoryProvider)
          .toggleActive(room.id, !room.isActive, adminUid);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Xatolik: ${e.toString().replaceAll('Exception: ', '')}'),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final roomsAsync = ref.watch(roomsStreamProvider);

    // Telefonda sarlavhani MainLayout ko'rsatadi.
    final isMobile = MediaQuery.of(context).size.width < 900;

    return Scaffold(
      floatingActionButton: isMobile
          ? FloatingActionButton(
              tooltip: 'Yangi Xona',
              onPressed: _isSaving ? null : () => _showRoomDialog(),
              child: const Icon(Icons.add),
            )
          : null,
      appBar: isMobile ? null : AppBar(
        title: const Text('Xonalar'),
        actions: [
          ElevatedButton.icon(
            onPressed: _isSaving ? null : () => _showRoomDialog(),
            icon: const Icon(Icons.add),
            label: const Text('Yangi Xona'),
          ),
          const SizedBox(width: 16),
        ],
      ),
      body: roomsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Xatolik: $e')),
        data: (rooms) {
          if (rooms.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.meeting_room_outlined,
                      size: 64, color: Theme.of(context).hintColor),
                  const SizedBox(height: 16),
                  Text('Hali xona qo\'shilmagan',
                      style: TextStyle(
                          color: Theme.of(context).hintColor, fontSize: 16)),
                ],
              ),
            );
          }

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Center(
              child: Container(
                constraints: const BoxConstraints(maxWidth: 900),
                child: Card(
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: DataTable(
                    columns: const [
                      DataColumn(label: Text('Nomi')),
                      DataColumn(label: Text('Sig\'imi')),
                      DataColumn(label: Text('Tavsif')),
                      DataColumn(label: Text('Holati')),
                      DataColumn(label: Text('Amallar')),
                    ],
                    rows: rooms.map((room) {
                      return DataRow(
                        cells: [
                          DataCell(Text(room.name,
                              style: const TextStyle(
                                  fontWeight: FontWeight.bold))),
                          DataCell(Text('${room.capacity} o\'quvchi')),
                          DataCell(
                            ConstrainedBox(
                              constraints:
                                  const BoxConstraints(maxWidth: 200),
                              child: Text(
                                room.description.isEmpty
                                    ? '—'
                                    : room.description,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ),
                          DataCell(
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: room.isActive
                                    ? Colors.green.withValues(alpha: 0.15)
                                    : Colors.red.withValues(alpha: 0.15),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                room.isActive ? 'Faol' : 'Faol emas',
                                style: TextStyle(
                                  color: room.isActive
                                      ? Colors.greenAccent
                                      : Colors.redAccent,
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ),
                          DataCell(
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  icon: const Icon(Icons.edit_outlined,
                                      size: 20),
                                  tooltip: 'Tahrirlash',
                                  onPressed: () =>
                                      _showRoomDialog(room: room),
                                ),
                                IconButton(
                                  icon: Icon(
                                    room.isActive
                                        ? Icons.toggle_on
                                        : Icons.toggle_off_outlined,
                                    size: 28,
                                    color: room.isActive
                                        ? Colors.greenAccent
                                        : Colors.grey,
                                  ),
                                  tooltip: room.isActive
                                      ? 'Faolsizlantirish'
                                      : 'Faollashtirish',
                                  onPressed: () => _toggleActive(room),
                                ),
                              ],
                            ),
                          ),
                        ],
                      );
                    }).toList(),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    ),
  );
}
}
