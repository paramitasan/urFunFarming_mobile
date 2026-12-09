import '../models/reply.dart';

/// Values of the "Your answer" form, same rules and messages as Django's ReplyForm.
class ReplyFormData {
  static const bodyMaxLength = 3000;

  String body;

  ReplyFormData({this.body = ''});

  /// Pre-fills the edit form.
  factory ReplyFormData.fromReply(Reply reply) =>
      ReplyFormData(body: reply.body);

  static String? validateBody(String? value) {
    final text = (value ?? '').trim();
    if (text.isEmpty) return 'Answer can’t be empty';
    if (text.length > bodyMaxLength) {
      return 'Answer must be $bodyMaxLength characters or fewer.';
    }
    return null;
  }

  /// Message for the body field, or null when valid.
  String? validate() => validateBody(body);

  /// JSON body for POST /replies/ and PUT /replies/<id>/
  Map<String, String> toJson() => {'body': body.trim()};
}
