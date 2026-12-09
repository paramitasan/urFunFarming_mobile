import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:urfunfarming_mobile/journal/models.dart';
import 'package:urfunfarming_mobile/journal/validation.dart';

void main() {
  final planted = DateTime(2026, 9, 1);
  final today = DateTime(2026, 12, 8);

  Map<String, String> check({
    DateTime? date,
    String? time = '07:30',
    String height = '92',
    String observation = 'New flowers.',
    int photoCount = 0,
  }) =>
      validateEntry(
        date: date ?? DateTime(2026, 10, 24),
        time: time,
        height: height,
        observation: observation,
        plantingDate: planted,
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

  test('date cannot be in the future or before planting', () {
    expect(check(date: DateTime(2026, 12, 9))['date'],
        "The date can't be in the future.");
    expect(check(date: DateTime(2026, 8, 31))['date'],
        contains('before the planting date'));
    // Today and the planting day itself are fine.
    expect(check(date: today), isEmpty);
    expect(check(date: planted), isEmpty);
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
