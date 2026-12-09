import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:urfunfarming_mobile/auth/auth_api.dart';
import 'package:urfunfarming_mobile/forum/forms/forum_form_data.dart';
import 'package:urfunfarming_mobile/forum/forms/reply_form_data.dart';
import 'package:urfunfarming_mobile/forum/models/forum_detail.dart';
import 'package:urfunfarming_mobile/forum/models/forum_topic.dart';
import 'package:urfunfarming_mobile/forum/models/paged_forums.dart';
import 'package:urfunfarming_mobile/forum/models/reply.dart';
import 'package:urfunfarming_mobile/forum/models/vote_result.dart';
import 'package:urfunfarming_mobile/marketplace/market_api.dart';

/// Forum calls. Uses the marketplace's session, like AuthApi and JournalApi,
/// so one log in counts for the whole app.
class ForumApi {
  ForumApi(this.market);

  final MarketApi market;

  bool get isLoggedIn => market.session != null;

  /// The logged-in user's username, to tell which posts and replies are theirs.
  Future<String> username() async => (await AuthApi(market).me()).username;

  /// The topic choices. Open to everyone.
  Future<List<ForumTopic>> topics() async =>
      ForumTopic.listFromJson(_json(await _send('GET', '/api/forum/topics/')));

  /// One page of posts (10 per page). Visitors get titles only. A token the
  /// server no longer knows is forgotten and the list is fetched as a visitor.
  Future<PagedForums> list({
    String query = '',
    String topic = '',
    String show = '',
    String sort = 'newest',
    int page = 1,
  }) async {
    final params = {
      if (query.trim().isNotEmpty) 'q': query.trim(),
      if (topic.isNotEmpty) 'topic': topic,
      if (show.isNotEmpty) 'show': show,
      if (sort != 'newest') 'sort': sort,
      'page': '$page',
    };
    final token = market.session?.token;
    var response =
        await _send('GET', '/api/forum/', token: token, query: params);
    if (response.statusCode == 401 && token != null) {
      if (market.session?.token == token) market.session = null;
      response = await _send('GET', '/api/forum/', query: params);
    }
    return PagedForums.fromJson(_json(response));
  }

  /// A post with its replies. [sort] is best, oldest or newest.
  Future<ForumDetail> detail(int id, {String sort = 'best'}) async {
    final response = await _authed('GET', '/api/forum/$id/',
        query: {if (sort != 'best') 'sort': sort});
    return ForumDetail.fromJson(_json(response));
  }

  /// Throws [FormFailure] when the server turns the form down.
  Future<ForumDetail> createForum(ForumFormData form) async {
    final response = await _authed('POST', '/api/forum/',
        body: form.toFields(), file: form.image);
    return ForumDetail.fromJson(_json(response));
  }

  Future<ForumDetail> updateForum(int id, ForumFormData form) async {
    final response = await _authed('PUT', '/api/forum/$id/',
        body: form.toFields(), file: form.image);
    return ForumDetail.fromJson(_json(response));
  }

  Future<void> deleteForum(int id) async {
    final response = await _authed('DELETE', '/api/forum/$id/');
    if (response.statusCode != 204) _json(response);
  }

  Future<VoteResult> toggleVote(int id) async =>
      VoteResult.fromJson(_json(await _authed('POST', '/api/forum/$id/vote/')));

  /// Returns the new value of is_answered.
  Future<bool> toggleAnswered(int id) async {
    final body = _json(await _authed('POST', '/api/forum/$id/answered/'));
    return body['is_answered'] as bool;
  }

  Future<Reply> createReply(int forumId, ReplyFormData form) async {
    final response = await _authed('POST', '/api/forum/$forumId/replies/',
        body: form.toJson());
    return Reply.fromJson(_json(response));
  }

  Future<Reply> updateReply(int id, ReplyFormData form) async {
    final response =
        await _authed('PUT', '/api/forum/replies/$id/', body: form.toJson());
    return Reply.fromJson(_json(response));
  }

  Future<void> deleteReply(int id) async {
    final response = await _authed('DELETE', '/api/forum/replies/$id/');
    if (response.statusCode != 204) _json(response);
  }

  Future<VoteResult> toggleReplyVote(int id) async => VoteResult.fromJson(
      _json(await _authed('POST', '/api/forum/replies/$id/vote/')));

  // A call with the saved token. A token the server no longer knows is
  // forgotten, so the app shows a visitor again.
  Future<http.Response> _authed(String method, String path,
      {Json? body, Map<String, String>? query, File? file}) async {
    final token = market.session?.token;
    if (token == null) throw const MarketFailure('Log in first.', 401);
    final response = await _send(method, path,
        token: token, body: body, query: query, file: file);
    if (response.statusCode == 401) {
      if (market.session?.token == token) market.session = null;
      throw const MarketFailure('Your session has ended. Log in again.', 401);
    }
    return response;
  }

  // With a [file] the request is multipart (the post form with a photo);
  // otherwise the body is JSON.
  Future<http.Response> _send(String method, String path,
      {String? token,
      Json? body,
      Map<String, String>? query,
      File? file}) async {
    final url = market.origin.resolve(path);
    final target = query == null ? url : url.replace(queryParameters: query);
    final http.BaseRequest request;
    if (file != null) {
      request = http.MultipartRequest(method, target)
        ..fields.addAll({
          for (final entry in (body ?? const {}).entries)
            entry.key: '${entry.value}',
        })
        ..files.add(await http.MultipartFile.fromPath('image', file.path));
    } else {
      final plain = http.Request(method, target);
      if (body != null) {
        plain.headers['Content-Type'] = 'application/json';
        plain.body = jsonEncode(body);
      }
      request = plain;
    }
    request.followRedirects = false;
    request.headers['Accept'] = 'application/json';
    if (token != null) request.headers['Authorization'] = 'Token $token';
    try {
      return await market.client
          .send(request)
          .then(http.Response.fromStream)
          .timeout(Duration(seconds: file != null ? 60 : 15));
    } on TimeoutException {
      throw const MarketFailure('The server took too long. Try again.');
    } on http.ClientException {
      throw const MarketFailure(
          'Cannot reach the server. Check the connection and retry.');
    }
  }

  Object? _decode(http.Response response) {
    try {
      return jsonDecode(utf8.decode(response.bodyBytes));
    } on FormatException {
      return null;
    }
  }

  // A 400 with {"errors": {field: [messages]}} becomes a FormFailure, so the
  // form can show each message under its field.
  MarketFailure _formFailure(http.Response response) {
    final body = _decode(response);
    final errors = body is Map ? body['errors'] : null;
    if (errors is Map) {
      return FormFailure(
        {
          for (final MapEntry(:key, :value) in errors.entries)
            if (value is List) '$key': [for (final v in value) '$v'],
        },
        response.statusCode,
      );
    }
    return MarketFailure('The server answered HTTP ${response.statusCode}.',
        response.statusCode);
  }

  // The body of a good answer, or a MarketFailure with the server's message:
  // {"errors": {"__all__": [...]}} for 403/404, {"detail": "..."} for 401.
  Json _json(http.Response response) {
    final status = response.statusCode;
    if (status == 400) throw _formFailure(response);
    final body = _decode(response);
    if (status < 200 || status >= 300) {
      String? message;
      if (body is Map) {
        final detail = body['detail'];
        final errors = body['errors'];
        final general = errors is Map ? errors['__all__'] : null;
        if (detail is String) {
          message = detail;
        } else if (general is List && general.isNotEmpty) {
          message = '${general.first}';
        }
      }
      throw MarketFailure(
          message ?? 'The server answered HTTP $status.', status);
    }
    if (body is! Json) {
      throw const MarketFailure('The server did not return the expected JSON.');
    }
    return body;
  }
}
