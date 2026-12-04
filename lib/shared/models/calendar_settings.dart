import 'package:flutter/material.dart';

class CalendarSettings {
  final TimeOfDay startHour;
  final TimeOfDay endHour;
  final int slotDurationMinutes;

  CalendarSettings({
    this.startHour = const TimeOfDay(hour: 8, minute: 30),
    this.endHour = const TimeOfDay(hour: 18, minute: 30),
    this.slotDurationMinutes = 50,
  });
}
