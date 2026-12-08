/// Error from the Django API. Reads {"errors": {...}} (400/403/404) and
/// {"detail": "..."} (401 from DRF). Works for empty or non-JSON bodies too.
class ApiError implements Exception {
  final int statusCode;
  final Map<String, List<String>> fieldErrors; // e.g. {"title": ["Title can’t be empty"]}
  final List<String> generalErrors; // the "__all__" messages and 401 detail

  const ApiError({
    required this.statusCode,
    this.fieldErrors = const {},
    this.generalErrors = const [],
  });

  /// [body] is the decoded JSON, or null if the body was empty or not JSON.
  factory ApiError.fromResponse(int statusCode, dynamic body) {
    final fields = <String, List<String>>{};
    final general = <String>[];

    if (body is Map<String, dynamic>) {
      final errors = body['errors'];
      if (errors is Map<String, dynamic>) {
        errors.forEach((field, messages) {
          final list = (messages as List<dynamic>).map((m) => m.toString()).toList();
          if (field == '__all__') {
            general.addAll(list);
          } else {
            fields[field] = list;
          }
        });
      } else if (body['detail'] is String) {
        general.add(body['detail'] as String);
      }
    }

    return ApiError(statusCode: statusCode, fieldErrors: fields, generalErrors: general);
  }

  bool get isUnauthorized => statusCode == 401;
  bool get isForbidden => statusCode == 403;
  bool get isNotFound => statusCode == 404;

  /// First message for one form field, or null.
  String? firstFor(String field) {
    final messages = fieldErrors[field];
    return (messages == null || messages.isEmpty) ? null : messages.first;
  }

  /// One message that is always safe to show, e.g. in a SnackBar.
  String get message {
    if (generalErrors.isNotEmpty) return generalErrors.first;
    for (final messages in fieldErrors.values) {
      if (messages.isNotEmpty) return messages.first;
    }
    return _fallbackMessage(statusCode);
  }

  @override
  String toString() => 'ApiError($statusCode): $message';
}

String _fallbackMessage(int statusCode) {
  if (statusCode == 401) return 'Please log in to continue.';
  if (statusCode == 403) return 'You are not allowed to do that.';
  if (statusCode == 404) return 'This could not be found.';
  if (statusCode >= 500) return 'Something went wrong on the server. Try again later.';
  return 'Something went wrong. Try again.';
}