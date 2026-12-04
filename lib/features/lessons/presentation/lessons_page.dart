import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/utils/formatters.dart';
import '../../../shared/providers/providers.dart';

class LessonsPage extends ConsumerStatefulWidget {
  const LessonsPage({super.key});

  @override
  ConsumerState<LessonsPage> createState() => _LessonsPageState();
}

class _LessonsPageState extends ConsumerState<LessonsPage> {
  String _searchQuery = '';
  bool? _filterActive;

  @override
  Widget build(BuildContext context) {
    final lessonsAsync = ref.watch(lessonsStreamProvider);
    final isMobile = MediaQuery.of(context).size.width < 900;

    return Scaffold(
      // Telefonda sarlavhani MainLayout ko'rsatadi, "+" esa suzuvchi tugmada.
      floatingActionButton: isMobile
          ? FloatingActionButton(
              tooltip: 'Yangi Dars Qo‘shish',
              onPressed: () => context.push('/lessons/new'),
              child: const Icon(Icons.add),
            )
          : null,
      appBar: isMobile
          ? null
          : AppBar(
        title: const Text('Darslar va Xizmat Turlari'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            tooltip: 'Yangi Dars Qo‘shish',
            onPressed: () => context.push('/lessons/new'),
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
                  hintText: 'Dars nomi bo‘yicha qidiruv...',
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
                        hintText: 'Dars nomi bo‘yicha qidiruv...',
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
            const SizedBox(height: 24),
            Expanded(
              child: lessonsAsync.when(
                data: (lessons) {
                  final filtered = lessons.where((l) {
                    final matchesQuery =
                        l.name.toLowerCase().contains(_searchQuery);
                    final matchesActive =
                        _filterActive == null || l.isActive == _filterActive;
                    return matchesQuery && matchesActive;
                  }).toList();

                  if (filtered.isEmpty) {
                    return const Center(
                        child: Text('Hech qanday dars topilmadi.'));
                  }

                  return ListView.builder(
                    itemCount: filtered.length,
                    itemBuilder: (context, index) {
                      final lesson = filtered[index];
                      return Card(
                        margin: const EdgeInsets.only(bottom: 12),
                        child: ListTile(
                          title: Text(lesson.name,
                              style: const TextStyle(
                                  fontWeight: FontWeight.bold, fontSize: 18)),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (lesson.description.isNotEmpty)
                                Text(lesson.description),
                              const SizedBox(height: 6),
                              Text(
                                'Bitta soat: ${lesson.unitDurationMinutes} daq | Jami soat: ${lesson.totalUnits} | Jami vaqt: ${lesson.totalDurationMinutes} daq',
                                style: const TextStyle(
                                    fontSize: 13),
                              ),
                              Text(
                                'Har soat narxi: ${AppFormatters.formatMoney(lesson.pricePerUnit)} | Jami narxi: ${AppFormatters.formatMoney(lesson.totalPrice)} | Pedagog: ${lesson.defaultTeacherPercentage}%',
                                style: const TextStyle(
                                    color: Colors.amberAccent,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600),
                              ),
                            ],
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Switch(
                                value: lesson.isActive,
                                onChanged: (val) async {
                                  await ref
                                      .read(functionsServiceProvider)
                                      .changeLessonStatus(lesson.id, val);
                                },
                              ),
                              IconButton(
                                icon: const Icon(Icons.edit,
                                    color: Colors.indigoAccent),
                                onPressed: () => context.push('/lessons/edit',
                                    extra: lesson),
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
