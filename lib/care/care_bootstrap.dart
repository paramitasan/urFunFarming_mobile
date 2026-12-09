import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:urfunfarming_mobile/config.dart';
import 'care_api.dart';

/// One CareApi for the care pages. [readToken] reaches the token of the
/// session the app already has (MarketApi.session today), so the grower-only
/// care API is reachable without a second login.
CareApi createCareApi(
        {String? Function()? readToken,
        void Function(String token)? onUnauthorized}) =>
    CareApi(Uri.parse(careOrigin()), http.Client(),
        readToken: readToken, onUnauthorized: onUnauthorized);

/// The API origin for care: the shared [apiBaseUrl], except for the local web
/// preview (tool/demo_marketplace.sh), which serves the app under /app/ next
/// to the Django API on the same origin.
///
/// Same rule as marketOrigin(), repeated so care does not reach into the
/// marketplace module for it. The token of that preview's login only works
/// against that origin.
// TODO: move this and marketOrigin() into config.dart once gardens and
// journal need it too.
String careOrigin({bool isWeb = kIsWeb, Uri? page}) {
  final location = page ?? Uri.base;
  final underApp = location.path == '/app' || location.path.startsWith('/app/');
  return isWeb && underApp ? location.origin : apiBaseUrl;
}
