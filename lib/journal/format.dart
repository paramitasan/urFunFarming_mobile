// Small text helpers for dates, times and heights on the journal screens.

const _months = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', //
  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
];

/// "24 Oct", used on the journal cards.
String shortDate(DateTime date) => '${date.day} ${_months[date.month - 1]}';

/// "24 Oct 2026", used on the timeline.
String longDate(DateTime date) => '${shortDate(date)} ${date.year}';

/// "07:30" from the API becomes "07.30", like on the website.
String timeText(String time) => time.replaceAll(':', '.');

/// 92.0 becomes "92 cm", 92.5 stays "92.5 cm".
String heightText(double cm) => '${cmNumber(cm)} cm';

/// At most 2 decimals and no zeros at the end, like the website:
/// 92.0 is "92", 92.50 is "92.5", 7.333 is "7.33".
String cmNumber(double cm) {
  final text = cm.toStringAsFixed(2);
  return text.replaceFirst(RegExp(r'\.?0+$'), '');
}
