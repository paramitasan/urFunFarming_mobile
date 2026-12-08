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
String heightText(double cm) {
  final whole = cm == cm.roundToDouble();
  return '${whole ? cm.toInt() : cm} cm';
}
