import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:urfunfarming_mobile/journal/models.dart';
import 'package:urfunfarming_mobile/journal/validation.dart';

/// An entry from the server at [date] and [time].
JournalEntry entryAt(DateTime date, String time) => JournalEntry.fromJson({
      'id': 1,
      'planting': 7,
      'date': '${date.year}-${'${date.month}'.padLeft(2, '0')}-'
          '${'${date.day}'.padLeft(2, '0')}',
      'time': '$time:00',
      'height_cm': 10,
      'stage': 'seedling',
      'health': 'healthy',
      'observation': 'x',
      'photos': [],
    });

void main() {
  final today = DateTime(2026, 12, 8);

  Map<String, String> check({
    DateTime? date,
    String? time = '07:30',
    String height = '92',
    String observation = 'New flowers.',
    int photoCount = 0,
    JournalEntry? earliest,
    JournalEntry? latest,
    bool editing = false,
  }) =>
      validateEntry(
        date: date ?? DateTime(2026, 10, 24),
        time: time,
        height: height,
        observation: observation,
        earliest: earliest,
        latest: latest,
        editing: editing,
        photoCount: photoCount,
        today: today,
      );

  test('a good entry has no errors', () {
    expect(check(), isEmpty);
  });

  test('empty required fields get the Figma messages', () {
    final errors = check(height: ' ', observation: '  ', time: '');
    expect(errors['height_cm'], heightRequired);
    expect(errors['observation'], observationRequired);
    expect(errors['time'], 'Please pick a time.');
  });

  test(
      'date cannot be in the future, but the first entry can be any past '
      'date', () {
    expect(check(date: DateTime(2026, 12, 9))['date'],
        "The date can't be in the future.");
    expect(check(date: today), isEmpty);
    // No planting date rule anymore: years back is fine.
    expect(check(date: DateTime(2020, 1, 1)), isEmpty);
  });

  test('a new entry cannot be before the latest entry', () {
    final latest = entryAt(DateTime(2026, 12, 5), '07:15');
    String? dateError(DateTime date, String time) =>
        check(date: date, time: time, earliest: latest)['date'];

    expect(dateError(DateTime(2026, 12, 4), '23:00'),
        "This entry can't be before the latest entry (5 Dec 2026, 07:15).");
    // Same day: the time decides.
    expect(dateError(DateTime(2026, 12, 5), '07:14'), isNotNull);
    expect(dateError(DateTime(2026, 12, 5), '07:15'), isNull);
    expect(dateError(DateTime(2026, 12, 6), '06:00'), isNull);
  });

  test('an edited entry stays between the entries before and after it', () {
    final before = entryAt(DateTime(2026, 10, 6), '08:00');
    final after = entryAt(DateTime(2026, 10, 24), '07:30');
    String? dateError(DateTime date, String time) => check(
          date: date,
          time: time,
          earliest: before,
          latest: after,
          editing: true,
        )['date'];

    expect(dateError(DateTime(2026, 10, 6), '07:59'),
        "This entry can't be before the entry before it (6 Oct 2026, 08:00).");
    expect(dateError(DateTime(2026, 10, 24), '07:31'),
        "This entry can't be after the entry after it (24 Oct 2026, 07:30).");
    expect(dateError(DateTime(2026, 10, 6), '08:00'), isNull);
    expect(dateError(DateTime(2026, 10, 24), '07:30'), isNull);
    expect(dateError(DateTime(2026, 10, 15), '12:00'), isNull);
  });

  test('the date picker opens only the days that can work', () {
    final earliest = entryAt(DateTime(2026, 10, 6), '08:00');
    final latest = entryAt(DateTime(2026, 10, 24), '07:30');
    bool open(DateTime day) =>
        dayAllowed(day, earliest: earliest, latest: latest, today: today);

    expect(open(DateTime(2026, 10, 5)), isFalse);
    // The limit days stay open; the time is checked after.
    expect(open(DateTime(2026, 10, 6)), isTrue);
    expect(open(DateTime(2026, 10, 24)), isTrue);
    expect(open(DateTime(2026, 10, 25)), isFalse);
    // No limits: every day up to today.
    expect(dayAllowed(DateTime(2019, 1, 1), today: today), isTrue);
    expect(dayAllowed(DateTime(2026, 12, 9), today: today), isFalse);
  });

  test('height must be a number, 0 or more', () {
    expect(check(height: 'tall')['height_cm'], contains('as a number'));
    expect(check(height: '-1')['height_cm'], "The height can't be below 0 cm.");
    expect(check(height: '0'), isEmpty);
    expect(parseHeight('92,5'), 92.5);
  });

  test('at most 5 photos', () {
    expect(check(photoCount: 5), isEmpty);
    expect(check(photoCount: 6)['photo_urls'], 'You can add up to 5 photos.');
  });

  test('photo links must be https', () {
    expect(photoLinkError('https://example.com/a.jpg'), isNull);
    // No scheme: https:// is added, like Django does.
    expect(photoLinkError('example.com/a.jpg'), isNull);
    expect(photoLink(' example.com/a.jpg '), 'https://example.com/a.jpg');
    expect(
      photoLinkError('http://example.com/a.jpg'),
      'Please use a link that starts with https://.',
    );
    expect(photoLinkError('ftp://example.com/a.jpg'), isNotNull);
    expect(photoLinkError(''), 'Please paste an image link.');
    expect(photoLinkError('not a link'), 'Please paste a valid image link.');
    expect(photoLinkError('mailto://example.com'), isNotNull);
  });

  test('a picked photo must be a JPG, PNG or WEBP of 5 MB or less', () {
    PhotoUpload file(String name, int size) =>
        PhotoUpload(name: name, bytes: Uint8List(size));
    const mb = 1024 * 1024;

    expect(photoFileOk(file('leaf.jpg', 10)), isTrue);
    expect(photoFileOk(file('LEAF.JPEG', 10)), isTrue);
    expect(photoFileOk(file('leaf.png', 5 * mb)), isTrue);
    expect(photoFileOk(file('leaf.webp', 10)), isTrue);
    expect(photoFileOk(file('leaf.png', 5 * mb + 1)), isFalse);
    expect(photoFileOk(file('leaf.gif', 10)), isFalse);
    expect(photoFileOk(file('leaf', 10)), isFalse);
  });
}
