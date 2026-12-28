import 'package:clock/clock.dart';
import 'package:material_ui/material_ui.dart';

const _weekdays = [
  'Monday',
  'Tuesday',
  'Wednesday',
  'Thursday',
  'Friday',
  'Saturday',
  'Sunday',
];

/// The time inside a bubble, in the device's 12 or 24 hour setting.
String messageTime(BuildContext context, DateTime at) =>
    MaterialLocalizations.of(context).formatTimeOfDay(
      TimeOfDay.fromDateTime(at),
      alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(context),
    );

/// The separator above a day's messages: Today, Yesterday, the weekday within
/// the last week, otherwise the date.
String dayLabel(BuildContext context, DateTime day) {
  // In UTC, where every day is 24 hours long.
  DateTime date(DateTime at) => DateTime.utc(at.year, at.month, at.day);
  final age = date(clock.now()).difference(date(day)).inDays;
  return switch (age) {
    0 => 'Today',
    1 => 'Yesterday',
    > 1 && < 7 => _weekdays[day.weekday - 1],
    _ => MaterialLocalizations.of(context).formatShortDate(day),
  };
}
