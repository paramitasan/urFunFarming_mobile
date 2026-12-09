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
Map<String, String> validateEntry({
  required DateTime? date,
  required String? time,
  required String height,
  required String observation,
  required DateTime plantingDate,
  int photoCount = 0,
  DateTime? today,
}) {
  final errors = <String, String>{};

  if (date == null) {
    errors['date'] = 'Please pick a date.';
  } else {
    final day = _day(date);
    if (day.isAfter(_day(today ?? jakartaDate()))) {
      errors['date'] = "The date can't be in the future.";
    } else if (day.isBefore(_day(plantingDate))) {
      errors['date'] = "The date can't be before the planting date "
          '(${longDate(plantingDate)}).';
    }
  }

  if (time == null || time.isEmpty) errors['time'] = 'Please pick a time.';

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

// Only the day counts, not the hour or the time zone.
DateTime _day(DateTime date) => DateTime.utc(date.year, date.month, date.day);
