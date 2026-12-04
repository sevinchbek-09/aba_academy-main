class SessionCalculationService {
  static int calculateSessionDuration(
      int unitsCount, int unitDurationMinutesSnapshot) {
    return unitsCount * unitDurationMinutesSnapshot;
  }

  static int calculateSessionPrice(int unitsCount, int pricePerUnitSnapshot) {
    return unitsCount * pricePerUnitSnapshot;
  }

  static Map<String, int> calculateFinancialSplit(
      int sessionPrice, int teacherPercentageSnapshot) {
    final teacherAmount =
        ((sessionPrice * teacherPercentageSnapshot) / 100).round();
    final centerAmount =
        sessionPrice - teacherAmount; // Remainder goes to center
    return {
      'teacherAmount': teacherAmount,
      'centerAmount': centerAmount,
    };
  }

  static DateTime calculateEndDateTime(
      DateTime startDateTime, int sessionDurationMinutes) {
    return startDateTime.add(Duration(minutes: sessionDurationMinutes));
  }

  static bool checkTimeOverlap({
    required DateTime startA,
    required DateTime endA,
    required DateTime startB,
    required DateTime endB,
  }) {
    return startA.isBefore(endB) && endA.isAfter(startB);
  }
}
