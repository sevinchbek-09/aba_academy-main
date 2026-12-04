import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/services/lesson_calculation_service.dart';
import '../../../core/utils/formatters.dart';
import '../../../shared/models/lesson.dart';
import '../../../shared/providers/providers.dart';

class LessonFormPage extends ConsumerStatefulWidget {
  final Lesson? lesson;

  const LessonFormPage({super.key, this.lesson});

  @override
  ConsumerState<LessonFormPage> createState() => _LessonFormPageState();
}

class _LessonFormPageState extends ConsumerState<LessonFormPage> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nameController;
  late TextEditingController _descriptionController;
  late TextEditingController _unitDurationController;
  late TextEditingController _totalUnitsController;
  late TextEditingController _pricePerUnitController;
  late TextEditingController _teacherPercentageController;

  bool _isLoading = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.lesson?.name ?? '');
    _descriptionController =
        TextEditingController(text: widget.lesson?.description ?? '');
    _unitDurationController = TextEditingController(
        text: (widget.lesson?.unitDurationMinutes ?? 50).toString());
    _totalUnitsController = TextEditingController(
        text: (widget.lesson?.totalUnits ?? 10).toString());
    _pricePerUnitController = TextEditingController(
        text: (widget.lesson?.pricePerUnit ?? 80000).toString());
    _teacherPercentageController = TextEditingController(
        text: (widget.lesson?.defaultTeacherPercentage ?? 50).toString());
  }

  Future<void> _saveLesson() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      await ref.read(connectivityServiceProvider).assertConnected();

      final adminUser = ref.read(firebaseAuthProvider).currentUser;
      final adminUid = adminUser?.uid ?? 'system_admin';

      final name = _nameController.text.trim();
      final description = _descriptionController.text.trim();
      final unitDuration = int.parse(_unitDurationController.text);
      final totalUnits = int.parse(_totalUnitsController.text);
      final pricePerUnit = int.parse(_pricePerUnitController.text);
      final teacherPercentage = int.parse(_teacherPercentageController.text);

      final lessonRepo = ref.read(lessonRepositoryProvider);

      if (widget.lesson == null) {
        final newLesson = Lesson(
          id: '',
          name: name,
          description: description,
          unitDurationMinutes: unitDuration,
          totalUnits: totalUnits,
          pricePerUnit: pricePerUnit,
          totalDurationMinutes: LessonCalculationService.calculateTotalDuration(
              unitDuration, totalUnits),
          totalPrice: LessonCalculationService.calculateTotalPrice(
              pricePerUnit, totalUnits),
          defaultTeacherPercentage: teacherPercentage,
          isActive: true,
        );
        await lessonRepo.createLesson(newLesson, adminUid);
      } else {
        final updatedLesson = Lesson(
          id: widget.lesson!.id,
          name: name,
          description: description,
          unitDurationMinutes: unitDuration,
          totalUnits: totalUnits,
          pricePerUnit: pricePerUnit,
          totalDurationMinutes: LessonCalculationService.calculateTotalDuration(
              unitDuration, totalUnits),
          totalPrice: LessonCalculationService.calculateTotalPrice(
              pricePerUnit, totalUnits),
          defaultTeacherPercentage: teacherPercentage,
          isActive: widget.lesson!.isActive,
        );
        await lessonRepo.updateLesson(updatedLesson, adminUid);
      }

      if (mounted) {
        context.pop();
      }
    } catch (e) {
      setState(() {
        _errorMessage = e.toString().replaceAll('Exception: ', '');
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final unitDuration = int.tryParse(_unitDurationController.text) ?? 50;
    final totalUnits = int.tryParse(_totalUnitsController.text) ?? 0;
    final pricePerUnit = int.tryParse(_pricePerUnitController.text) ?? 0;

    final previewDuration = LessonCalculationService.calculateTotalDuration(
        unitDuration, totalUnits);
    final previewPrice =
        LessonCalculationService.calculateTotalPrice(pricePerUnit, totalUnits);

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.lesson == null
            ? 'Yangi Dars Qo‘shish'
            : 'Darsni Tahrirlash'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Center(
          child: Container(
            constraints: const BoxConstraints(maxWidth: 600),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (_errorMessage != null)
                        Container(
                          padding: const EdgeInsets.all(12),
                          margin: const EdgeInsets.only(bottom: 16),
                          decoration: BoxDecoration(
                            color: Colors.red.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: Colors.redAccent),
                          ),
                          child: Text(_errorMessage!,
                              style: const TextStyle(color: Colors.redAccent)),
                        ),
                      TextFormField(
                        controller: _nameController,
                        decoration: const InputDecoration(
                            labelText: 'Dars nomi *',
                            hintText: 'Masalan: Logopediya'),
                        onChanged: (_) => setState(() {}),
                        validator: (v) => v == null || v.trim().isEmpty
                            ? 'Dars nomi kiritilishi shart'
                            : null,
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _descriptionController,
                        decoration: const InputDecoration(
                            labelText: 'Tavsif',
                            hintText: 'Dars haqida qisqacha ma’lumot'),
                        maxLines: 2,
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _unitDurationController,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                            labelText: 'Bitta soat davomiyligi (daqiqa) *',
                            suffixText: 'daqiqa'),
                        onChanged: (_) => setState(() {}),
                        validator: (v) {
                          final val = int.tryParse(v ?? '');
                          if (val == null || val < 1) {
                            return 'Kamida 1 daqiqa bo‘lishi kerak';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _totalUnitsController,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                            labelText: 'Jami dars soatlari soni *',
                            suffixText: 'ta'),
                        onChanged: (_) => setState(() {}),
                        validator: (v) {
                          final val = int.tryParse(v ?? '');
                          if (val == null || val < 1) {
                            return 'Musbat butun son kiritilishi shart';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _pricePerUnitController,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                            labelText: 'Har bir soat narxi (so‘m) *',
                            suffixText: 'so‘m'),
                        onChanged: (_) => setState(() {}),
                        validator: (v) {
                          final val = int.tryParse(v ?? '');
                          if (val == null || val < 0) {
                            return 'Yaroqli narx kiritilishi shart';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _teacherPercentageController,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                            labelText: 'O‘qituvchi ulush foizi (%) *',
                            suffixText: '%'),
                        validator: (v) {
                          final val = int.tryParse(v ?? '');
                          if (val == null || val < 0 || val > 100) {
                            return '0-100 orasida foiz kiriting';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 24),
                      // Real-time Automatic Calculation Preview Box
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: const Color(0xFF4F46E5).withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: const Color(0xFF4F46E5)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('LessonCalculationService Preview:',
                                style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: Colors.indigoAccent)),
                            const SizedBox(height: 8),
                            Text(
                                '• Jami Davomiylik: $totalUnits ta dars × $unitDuration daqiqa = $previewDuration daqiqa'),
                            const SizedBox(height: 4),
                            Text(
                                '• Jami Narx: $totalUnits ta dars × ${AppFormatters.formatMoney(pricePerUnit)} = ${AppFormatters.formatMoney(previewPrice)}'),
                          ],
                        ),
                      ),
                      const SizedBox(height: 24),
                      SizedBox(
                        width: double.infinity,
                        height: 50,
                        child: ElevatedButton(
                          onPressed: _isLoading ? null : _saveLesson,
                          child: _isLoading
                              ? const CircularProgressIndicator(
                                  color: Colors.white)
                              : Text(widget.lesson == null
                                  ? 'Saqlash'
                                  : 'O‘zgarishlarni saqlash'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
