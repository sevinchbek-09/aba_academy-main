class LessonCalculationService {
  static int calculateTotalDuration(int unitDurationMinutes, int totalUnits) {
    if (unitDurationMinutes < 1 || totalUnits < 1) return 0;
    return unitDurationMinutes * totalUnits;
  }

  static int calculateTotalPrice(int pricePerUnit, int totalUnits) {
    if (pricePerUnit < 0 || totalUnits < 1) return 0;
    return pricePerUnit * totalUnits;
  }

  static void validateLessonInput({
    required String name,
    required int unitDurationMinutes,
    required int totalUnits,
    required int pricePerUnit,
    required int defaultTeacherPercentage,
  }) {
    if (name.trim().isEmpty) {
      throw Exception('Dars nomi bo‘sh bo‘lishi mumkin emas.');
    }
    if (unitDurationMinutes < 1) {
      throw Exception('Bitta soat davomiyligi kamida 1 daqiqa bo‘lishi kerak.');
    }
    if (totalUnits < 1) {
      throw Exception('Jami dars soatlari musbat integer bo‘lishi kerak.');
    }
    if (pricePerUnit < 0) {
      throw Exception('Har bir soat narxi musbat integer bo‘lishi kerak.');
    }
    if (defaultTeacherPercentage < 0 || defaultTeacherPercentage > 100) {
      throw Exception('O‘qituvchi ulush foizi 0 dan 100 gacha bo‘lishi kerak.');
    }
  }
}
