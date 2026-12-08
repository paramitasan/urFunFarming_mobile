import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:urfunfarming_mobile/theme.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('the theme uses Poppins', () {
    expect(appTheme().textTheme.bodyMedium?.fontFamily, 'Poppins');
  });

  test('Poppins is bundled in the five weights the design uses', () async {
    final manifest =
        jsonDecode(await rootBundle.loadString('FontManifest.json'))
            as List<dynamic>;
    final poppins = manifest
        .cast<Map<String, dynamic>>()
        .singleWhere((family) => family['family'] == 'Poppins');
    final weights = {
      for (final font
          in (poppins['fonts'] as List).cast<Map<String, dynamic>>())
        font['weight']: font['asset'],
    };

    expect(weights, {
      400: 'assets/fonts/Poppins-Regular.ttf',
      500: 'assets/fonts/Poppins-Medium.ttf',
      600: 'assets/fonts/Poppins-SemiBold.ttf',
      700: 'assets/fonts/Poppins-Bold.ttf',
      800: 'assets/fonts/Poppins-ExtraBold.ttf',
    });
    for (final asset in weights.values) {
      final data = await rootBundle.load(asset as String);
      expect(data.lengthInBytes, greaterThan(100000), reason: asset);
    }
  });
}
