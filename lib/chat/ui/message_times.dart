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

const _months = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];

/// Calendar days from [day] to today.
int _age(DateTime day) {
  // In UTC, where every day is 24 hours long.
  DateTime date(DateTime at) => DateTime.utc(at.year, at.month, at.day);
  return date(clock.now()).difference(date(day)).inDays;
}

/// The time in a chat list row: today's as in a bubble, then Yesterday, the
/// weekday within the last week, otherwise the date, with its year if that is
/// not this one.
String chatTime(BuildContext context, DateTime at) {
  final date = '${at.day} ${_months[at.month - 1]}';
  return switch (_age(at)) {
    // A device clock set back can put a message in the future.
    <= 0 => messageTime(context, at),
    1 => 'Yesterday',
    < 7 => _weekdays[at.weekday - 1],
    _ => at.year == clock.now().year ? date : '$date ${at.year}',
  };
}

/// The separator above a day's messages: Today, Yesterday, the weekday within
/// the last week, otherwise the date.
String dayLabel(BuildContext context, DateTime day) {
  return switch (_age(day)) {
    0 => 'Today',
    1 => 'Yesterday',
    > 1 && < 7 => _weekdays[day.weekday - 1],
    _ => MaterialLocalizations.of(context).formatShortDate(day),
  };
}
