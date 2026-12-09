import 'package:urfunfarming_mobile/journal/format.dart';
import 'package:urfunfarming_mobile/journal/models.dart';
import 'package:urfunfarming_mobile/marketplace/market_api.dart';

/// The most photos one entry can have, same as the website.
const maxPhotos = 5;

// Figma: the messages under empty required fields.
const heightRequired = 'Please enter the height in cm.';
const observationRequired = 'Please write what you noticed.';

/// Reads the height field. Accepts "92", "92.5" and "92,5". Null when it
/// is not a number.
double? parseHeight(String text) =>
    double.tryParse(text.trim().replaceAll(',', '.'));

/// Checks an entry form with the website's rules before it is sent.
/// Returns one message per field that has a problem, keyed like the API
/// (date, time, height_cm, observation, photo_urls). Empty means it is ok.
///
/// Entries stay in order, same as the server: the entry can't be before
/// [earliest] or after [latest] (date and time together). A new entry
/// gets the plant's latest entry as [earliest]; an edited one its two
/// neighbours, with [editing] true. The first entry has no limit.
Map<String, String> validateEntry({
  required DateTime? date,
  required String? time,
  required String height,
  required String observation,
  JournalEntry? earliest,
  JournalEntry? latest,
  bool editing = false,
  int photoCount = 0,
  DateTime? today,
}) {
  final errors = <String, String>{};

  if (time == null || time.isEmpty) errors['time'] = 'Please pick a time.';

  if (date == null) {
    errors['date'] = 'Please pick a date.';
  } else if (_day(date).isAfter(_day(today ?? jakartaDate()))) {
    errors['date'] = "The date can't be in the future.";
  } else if (time != null && time.isNotEmpty) {
    final at = _moment(date, time);
    if (earliest != null &&
        at.isBefore(_moment(earliest.date, earliest.time))) {
      errors['date'] = editing
          ? "This entry can't be before the entry before it "
              '(${_when(earliest)}).'
          : "This entry can't be before the latest entry (${_when(earliest)}).";
    } else if (latest != null &&
        at.isAfter(_moment(latest.date, latest.time))) {
      errors['date'] =
          "This entry can't be after the entry after it (${_when(latest)}).";
    }
  }

  final cm = parseHeight(height);
  if (height.trim().isEmpty) {
    errors['height_cm'] = heightRequired;
  } else if (cm == null) {
    errors['height_cm'] = 'Please enter the height as a number, like 92.5.';
  } else if (cm < 0) {
    errors['height_cm'] = "The height can't be below 0 cm.";
  }

  if (observation.trim().isEmpty) errors['observation'] = observationRequired;

  if (photoCount > maxPhotos) {
    errors['photo_urls'] = 'You can add up to $maxPhotos photos.';
  }
  return errors;
}

/// The link as it will be saved. Like the website, a link typed without
/// a scheme ("example.com/a.jpg") gets https:// in front.
String photoLink(String link) {
  final text = link.trim();
  return text.contains('://') ? text : 'https://$text';
}

/// The website's message for a photo file it won't take.
const photoFileProblem = 'Use a JPG, PNG or WEBP under 5 MB.';

/// True when a picked photo is a JPG, PNG or WEBP of 5 MB or less, the
/// same rule as the website. The server checks again with the real file.
bool photoFileOk(PhotoUpload photo) {
  final name = photo.name.toLowerCase();
  final type = name.contains('.') ? name.split('.').last : '';
  return const {'jpg', 'jpeg', 'png', 'webp'}.contains(type) &&
      photo.bytes.length <= 5 * 1024 * 1024;
}

/// Checks one photo link before it is added. Null when it looks ok. Only
/// https links, so photos never load over a plain connection.
String? photoLinkError(String link) {
  if (link.trim().isEmpty) return 'Please paste an image link.';
  final uri = Uri.tryParse(photoLink(link));
  if (uri == null || !uri.host.contains('.')) {
    return 'Please paste a valid image link.';
  }
  if (uri.scheme.toLowerCase() != 'https') {
    return 'Please use a link that starts with https://.';
  }
  return null;
}

/// True when [day] can be picked in the date picker: not in the future,
/// and not outside the days of [earliest] and [latest]. On those days
/// themselves the time decides, so they stay open.
bool dayAllowed(
  DateTime day, {
  JournalEntry? earliest,
  JournalEntry? latest,
  DateTime? today,
}) {
  final d = _day(day);
  return !d.isAfter(_day(today ?? jakartaDate())) &&
      (earliest == null || !d.isBefore(_day(earliest.date))) &&
      (latest == null || !d.isAfter(_day(latest.date)));
}

// Only the day counts, not the hour or the time zone.
DateTime _day(DateTime date) => DateTime.utc(date.year, date.month, date.day);

// The day plus the time ("07:30" or "07:30:00"), to compare two entries.
DateTime _moment(DateTime date, String time) {
  final [hour, minute, ...] = time.split(':');
  return DateTime.utc(
      date.year, date.month, date.day, int.parse(hour), int.parse(minute));
}

// Like the server's messages: "5 Dec 2026, 07:15".
String _when(JournalEntry entry) =>
    '${longDate(entry.date)}, ${entry.time.substring(0, 5)}';
