import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:urfunfarming_mobile/auth/auth_api.dart';
import 'package:urfunfarming_mobile/forum/forms/forum_form_data.dart';
import 'package:urfunfarming_mobile/forum/forms/reply_form_data.dart';
import 'package:urfunfarming_mobile/forum/forum_api.dart';
import 'package:urfunfarming_mobile/marketplace/market_api.dart';

const _authorJson = {
  'username': 'alice',
  'display_name': 'Alice Green',
  'initials': 'AG',
};

const _replyJson = {
  'id': 5,
  'body': 'Water less',
  'author': _authorJson,
  'created_at': '2026-12-06T10:00:00+07:00',
  'updated_at': '2026-12-06T10:00:00+07:00',
  'is_edited': false,
  'vote_count': 1,
  'user_voted': false,
};

const _postJson = {
  'id': 1,
  'title': 'Yellow basil',
  'topic': 'plant_care',
  'topic_label': 'Plant care',
  'is_answered': false,
  'vote_count': 3,
  'reply_count': 1,
  'description': 'Any tips?',
  'image': null,
  'author': _authorJson,
  'created_at': '2026-12-06T09:41:00+07:00',
  'is_edited': false,
  'user_voted': false,
};

final _detailJson = {
  ..._postJson,
  'updated_at': '2026-12-06T09:45:00+07:00',
  'replies': [_replyJson],
};

http.Response _jsonResponse(Object body, {int status = 200}) => http.Response(
      jsonEncode(body),
      status,
      headers: {'content-type': 'application/json; charset=utf-8'},
    );

ForumApi _buildApi(
  Future<http.Response> Function(http.Request) handler, {
  MarketSession? session,
}) {
  final market = MarketApi(
    Uri.parse('https://example.com'),
    MockClient(handler),
    session: session,
  );
  return ForumApi(market);
}

void main() {
  const session = MarketSession('tok-123', 'Alice Green', true);

  group('ForumApi read endpoints', () {
    test('topics parses topic list', () async {
      final api = _buildApi((req) async {
        expect(req.url.path, '/api/forum/topics/');
        return _jsonResponse({
          'topics': [
            {'value': 'plant_care', 'label': 'Plant care'},
            {'value': 'other', 'label': 'Other'},
          ],
        });
      });

      final topics = await api.topics();
      expect(topics.map((t) => t.value), ['plant_care', 'other']);
      expect(topics.first.label, 'Plant care');
    });

    test('list passes query parameters and authorization header', () async {
      final api = _buildApi((req) async {
        expect(req.headers['Authorization'], 'Token tok-123');
        expect(req.url.queryParameters, {
          'q': 'basil',
          'topic': 'plant_care',
          'show': 'unanswered',
          'sort': 'answers',
          'page': '2',
        });
        return _jsonResponse({
          'count': 1,
          'page': 2,
          'num_pages': 2,
          'results': [_postJson],
        });
      }, session: session);

      final paged = await api.list(
        query: ' basil ',
        topic: 'plant_care',
        show: 'unanswered',
        sort: 'answers',
        page: 2,
      );
      expect(paged.results.single.title, 'Yellow basil');
      expect(paged.hasNext, isFalse);
    });

    test('list clears expired token on 401 and retries as visitor', () async {
      var calls = 0;
      final api = _buildApi((req) async {
        calls++;
        if (calls == 1) {
          expect(req.headers['Authorization'], 'Token tok-123');
          return _jsonResponse({'detail': 'Invalid token.'}, status: 401);
        }
        expect(req.headers.containsKey('Authorization'), isFalse);
        return _jsonResponse({
          'count': 1,
          'page': 1,
          'num_pages': 1,
          'results': [_postJson],
        });
      }, session: session);

      final paged = await api.list();
      expect(calls, 2);
      expect(api.isLoggedIn, isFalse);
      expect(paged.results, hasLength(1));
    });

    test('detail fetches post with sort param and username calls /api/auth/me/',
        () async {
      final api = _buildApi((req) async {
        if (req.url.path == '/api/auth/me/') {
          return _jsonResponse({
            'username': 'alice',
            'display_name': 'Alice Green',
            'roles': 'grower',
          });
        }
        expect(req.url.path, '/api/forum/1/');
        expect(req.url.queryParameters['sort'], 'oldest');
        return _jsonResponse(_detailJson);
      }, session: session);

      expect(await api.username(), 'alice');
      final detail = await api.detail(1, sort: 'oldest');
      expect(detail.replies.single.id, 5);
    });
  });

  group('ForumApi mutations & multipart upload', () {
    test('createForum sends JSON without file and multipart with file',
        () async {
      final tempDir = await Directory.systemTemp.createTemp('forum_test_');
      final imageFile = File('${tempDir.path}/leaf.png')
        ..writeAsBytesSync([0x89, 0x50, 0x4E, 0x47]);

      final api = _buildApi((req) async {
        // CHANGED: decode bodyBytes with allowMalformed so binary PNG bytes don't throw FormatException
        final bodyText = utf8.decode(req.bodyBytes, allowMalformed: true);
        if (req.headers['content-type']?.startsWith('multipart/form-data') ??
            false) {
          expect(bodyText, contains('name="image"'));
          expect(bodyText, contains('leaf.png'));
        } else {
          expect(jsonDecode(bodyText)['title'], 'No photo');
        }
        return _jsonResponse(_detailJson, status: 201);
      }, session: session);

      await api.createForum(
        ForumFormData(title: 'No photo', description: 'Body', topic: 'other'),
      );
      await api.createForum(
        ForumFormData(
          title: 'With photo',
          description: 'Body',
          topic: 'other',
          image: imageFile,
        ),
      );
      await tempDir.delete(recursive: true);
    });

    test('updateForum, deleteForum, toggleVote, toggleAnswered, and replies',
        () async {
      final api = _buildApi((req) async {
        switch ('${req.method} ${req.url.path}') {
          case 'PUT /api/forum/1/':
            return _jsonResponse(_detailJson);
          case 'DELETE /api/forum/1/':
            return http.Response('', 204);
          case 'POST /api/forum/1/vote/':
            return _jsonResponse({'count': 4, 'voted': true});
          case 'POST /api/forum/1/answered/':
            return _jsonResponse({'is_answered': true});
          case 'POST /api/forum/1/replies/':
            return _jsonResponse(_replyJson, status: 201);
          case 'PUT /api/forum/replies/5/':
            return _jsonResponse(_replyJson);
          case 'DELETE /api/forum/replies/5/':
            return http.Response('', 204);
          case 'POST /api/forum/replies/5/vote/':
            return _jsonResponse({'count': 2, 'voted': true});
          default:
            return _jsonResponse({'detail': 'Not found'}, status: 404);
        }
      }, session: session);

      final updated = await api.updateForum(
        1,
        ForumFormData(title: 'Edit', description: 'Body', topic: 'other'),
      );
      expect(updated.forum.id, 1);

      await api.deleteForum(1);
      final vote = await api.toggleVote(1);
      expect((vote.count, vote.voted), (4, true));
      expect(await api.toggleAnswered(1), isTrue);

      final createdReply =
          await api.createReply(1, ReplyFormData(body: 'Water less'));
      expect(createdReply.id, 5);
      await api.updateReply(5, ReplyFormData(body: 'Water less'));
      await api.deleteReply(5);
      final replyVote = await api.toggleReplyVote(5);
      expect((replyVote.count, replyVote.voted), (2, true));
    });
  });

  group('ForumApi error handling', () {
    test('throws MarketFailure when calling authed endpoint as visitor',
        () async {
      final api = _buildApi((_) async => _jsonResponse({}));
      expect(
        () => api.toggleVote(1),
        throwsA(isA<MarketFailure>().having((e) => e.status, 'status', 401)),
      );
    });

    test('clears session and throws on 401 from authed endpoint', () async {
      final api = _buildApi(
        (_) async => _jsonResponse({'detail': 'Expired'}, status: 401),
        session: session,
      );
      await expectLater(api.deleteForum(1), throwsA(isA<MarketFailure>()));
      expect(api.isLoggedIn, isFalse);
    });

    test('throws FormFailure on HTTP 400 with field errors', () async {
      final api = _buildApi(
        (_) async => _jsonResponse({
          'errors': {
            'title': ['Title is too short'],
          },
        }, status: 400),
        session: session,
      );

      expect(
        () => api.createForum(
          ForumFormData(title: 'a', description: 'b', topic: 'other'),
        ),
        throwsA(
          isA<FormFailure>()
              .having((e) => e['title'], 'title', 'Title is too short'),
        ),
      );
    });

    test('extracts __all__ error, non-JSON body, timeout, and client error',
        () async {
      final forbiddenApi = _buildApi(
        (_) async => _jsonResponse({
          'errors': {
            '__all__': ['Not allowed'],
          },
        }, status: 403),
        session: session,
      );
      await expectLater(
        forbiddenApi.deleteForum(1),
        throwsA(
            isA<MarketFailure>().having((e) => e.message, 'msg', 'Not allowed')),
      );

      final badJsonApi =
          _buildApi((_) async => http.Response('not-json', 200));
      await expectLater(badJsonApi.topics(), throwsA(isA<MarketFailure>()));

      final timeoutApi = _buildApi((_) => throw TimeoutException('slow'));
      await expectLater(timeoutApi.topics(), throwsA(isA<MarketFailure>()));

      final offlineApi =
          _buildApi((_) => throw http.ClientException('offline'));
      await expectLater(offlineApi.topics(), throwsA(isA<MarketFailure>()));
    });
  });
}