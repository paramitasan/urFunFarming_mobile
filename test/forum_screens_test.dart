import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:urfunfarming_mobile/forum/forms/forum_form_data.dart';
import 'package:urfunfarming_mobile/forum/forms/reply_form_data.dart';
import 'package:urfunfarming_mobile/forum/forum_api.dart';
import 'package:urfunfarming_mobile/forum/models/forum.dart';
import 'package:urfunfarming_mobile/forum/models/forum_detail.dart';
import 'package:urfunfarming_mobile/forum/models/forum_topic.dart';
import 'package:urfunfarming_mobile/forum/models/reply.dart';
import 'package:urfunfarming_mobile/forum/screens/forum_detail_screen.dart';
import 'package:urfunfarming_mobile/forum/screens/forum_form_screen.dart';
import 'package:urfunfarming_mobile/forum/screens/forum_page.dart';
import 'package:urfunfarming_mobile/forum/widgets/forum_style.dart';
import 'package:urfunfarming_mobile/marketplace/market_api.dart';
import 'package:urfunfarming_mobile/theme.dart';

const _topicsPayload = {
  'topics': [
    {'value': 'plant_care', 'label': 'Plant care'},
    {'value': 'seedlings', 'label': 'Seedlings'},
  ],
};

const _visitorPost = {
  'id': 1,
  'title': 'Yellow basil leaves',
  'topic': 'plant_care',
  'topic_label': 'Plant care',
  'is_answered': false,
  'vote_count': 3,
  'reply_count': 1,
};

const _memberPost = {
  ..._visitorPost,
  'description': 'Lower leaves are turning yellow after repotting.',
  'image': 'https://example.com/basil.jpg',
  'author': {
    'username': 'alice',
    'display_name': 'Alice Green',
    'initials': 'AG',
  },
  'created_at': '2026-12-06T09:41:00+07:00',
  'is_edited': false,
  'user_voted': false,
};

http.Response _ok(Object data, {int status = 200}) => http.Response(
      jsonEncode(data),
      status,
      headers: {'content-type': 'application/json; charset=utf-8'},
    );

Widget _wrap(Widget child) => MaterialApp(
      theme: appTheme(),
      home: Scaffold(body: child),
    );

void main() {
  const memberSession = MarketSession('tok-1', 'Alice Green', true);

  group('Model & Form edge cases', () {
    test('ForumFormData.fromForum, validateImage, and ReplyFormData.fromReply',
        () async {
      final forum = Forum.fromJson(_memberPost);
      final prefilled = ForumFormData.fromForum(forum);
      expect(prefilled.title, 'Yellow basil leaves');
      expect(prefilled.topic, 'plant_care');

      final tempDir = await Directory.systemTemp.createTemp('forum_img_');
      final badExt = File('${tempDir.path}/doc.pdf')..writeAsBytesSync([1, 2]);
      expect(ForumFormData.validateImage(badExt), isNotNull);

      final tooBig = File('${tempDir.path}/huge.jpg');
      final raf = tooBig.openSync(mode: FileMode.write);
      raf.truncateSync(ForumFormData.maxImageBytes + 1);
      raf.closeSync();
      expect(ForumFormData.validateImage(tooBig), isNotNull);

      final validImg = File('${tempDir.path}/ok.webp')
        ..writeAsBytesSync([1, 2, 3]);
      expect(ForumFormData.validateImage(validImg), isNull);
      await tempDir.delete(recursive: true);

      final reply = Reply.fromJson({
        'id': 5,
        'body': 'Initial answer',
        'author': _memberPost['author'],
        'created_at': '2026-12-06T10:00:00+07:00',
        'updated_at': '2026-12-06T10:00:00+07:00',
        'is_edited': false,
        'vote_count': 1,
        'user_voted': false,
      });
      expect(ReplyFormData.fromReply(reply).body, 'Initial answer');
      expect(reply.copyWith(voteCount: 9, userVoted: true).voteCount, 9);

      final detail = ForumDetail(
        forum: forum,
        updatedAt: DateTime.parse('2026-12-06T10:00:00+07:00'),
        replies: [reply],
      );
      expect(detail.copyWith(replies: const []).replies, isEmpty);
    });

    test('timeAgo formats months and years', () {
      DateTime ago(Duration d) => DateTime.now().subtract(d);
      expect(timeAgo(ago(const Duration(days: 65))), '2 months ago');
      expect(timeAgo(ago(const Duration(days: 400))), '1 year ago');
    });
  });

  group('ForumPage visitor permissions', () {
    testWidgets(
        'shows titles only, hides New post FAB, and prompts login on interaction',
        (tester) async {
      var loginTapped = false;
      var registerTapped = false;

      final api = ForumApi(
        MarketApi(
          Uri.parse('https://example.com'),
          MockClient((req) async {
            if (req.url.path == '/api/forum/topics/') return _ok(_topicsPayload);
            return _ok({
              'count': 1,
              'page': 1,
              'num_pages': 1,
              'results': [_visitorPost],
            });
          }),
        ),
      );

      await tester.pumpWidget(_wrap(ForumPage(
        api: api,
        onLogIn: () => loginTapped = true,
        onCreateAccount: () => registerTapped = true,
      )));
      await tester.pumpAndSettle();

      // Visitor sees title and topic, but not member description or New post FAB.
      expect(find.text('Yellow basil leaves'), findsOneWidget);
      expect(find.text('Plant care'), findsOneWidget);
      expect(
        find.text('Lower leaves are turning yellow after repotting.'),
        findsNothing,
      );
      expect(find.text('New post'), findsNothing);

      // Tapping upvote opens the "Log in to interact" sheet.
      await tester.tap(find.bySemanticsLabel('Upvote'));
      await tester.pumpAndSettle();
      expect(find.text('Log in to interact'), findsOneWidget);

      await tester.tap(find.widgetWithText(FilledButton, 'Log in'));
      await tester.pumpAndSettle();
      expect(loginTapped, isTrue);

      // Tapping post title also prompts login and routes to Create account.
      await tester.tap(find.text('Yellow basil leaves'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(OutlinedButton, 'Create account'));
      await tester.pumpAndSettle();
      expect(registerTapped, isTrue);
    });
  });

  group('ForumPage member interactions', () {
    testWidgets(
        'supports search, filter sheet, pagination, voting, and owner menu',
        (tester) async {
      var answered = false;
      var voted = false;
      var votes = 3;
      var posts = [_memberPost];

      final api = ForumApi(
        MarketApi(
          Uri.parse('https://example.com'),
          MockClient((req) async {
            final path = req.url.path;
            if (path == '/api/auth/me/') {
              return _ok({
                'username': 'alice',
                'display_name': 'Alice Green',
                'roles': 'grower',
              });
            }
            if (path == '/api/forum/topics/') return _ok(_topicsPayload);
            if (path == '/api/forum/1/vote/') {
              voted = !voted;
              votes += voted ? 1 : -1;
              return _ok({'count': votes, 'voted': voted});
            }
            if (path == '/api/forum/1/answered/') {
              answered = !answered;
              return _ok({'is_answered': answered});
            }
            if (req.method == 'DELETE' && path == '/api/forum/1/') {
              posts = [];
              return http.Response('', 204);
            }
            if (path == '/api/forum/') {
              final q = req.url.queryParameters['q'];
              if (q == 'missing') {
                return _ok(
                    {'count': 0, 'page': 1, 'num_pages': 1, 'results': []});
              }
              return _ok({
                'count': posts.length,
                'page': int.parse(req.url.queryParameters['page'] ?? '1'),
                'num_pages': posts.isEmpty ? 1 : 2,
                'results': posts
                    .map((p) => {
                          ...p,
                          'is_answered': answered,
                          'vote_count': votes,
                          'user_voted': voted,
                        })
                    .toList(),
              });
            }
            return _ok({}, status: 404);
          }),
          session: memberSession,
        ),
      );

      await tester.pumpWidget(_wrap(ForumPage(api: api)));
      await tester.pumpAndSettle();

      // Member sees author, description, and New post button.
      expect(find.text('Alice Green'), findsOneWidget);
      expect(
        find.text('Lower leaves are turning yellow after repotting.'),
        findsOneWidget,
      );
      expect(find.text('New post'), findsOneWidget);

      // Upvote updates count.
      await tester.tap(find.bySemanticsLabel('Upvote'));
      await tester.pumpAndSettle();
      expect(find.text('4'), findsOneWidget);

      // Owner overflow menu -> mark Answered.
      await tester.tap(find.byTooltip('Post options'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Answered'));
      await tester.pumpAndSettle();
      expect(find.text('Answered'), findsOneWidget);

      // Open Filters sheet and apply a topic filter.
      await tester.tap(find.byTooltip('Filters'));
      await tester.pumpAndSettle();
      expect(find.text('Filters'), findsOneWidget);
      await tester.tap(find.text('Seedlings'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Apply'));
      await tester.pumpAndSettle();

      // Pagination next page button works.
      await tester.tap(find.byTooltip('Next page'));
      await tester.pumpAndSettle();

      // Search with no matches shows empty filtered state and Reset filter restores list.
      await tester.enterText(find.byType(TextField), 'missing');
      await tester.pump(const Duration(milliseconds: 450));
      await tester.pumpAndSettle();
      expect(find.text('No matching discussions'), findsOneWidget);

      await tester.tap(find.text('Reset filter'));
      await tester.pumpAndSettle();
      expect(find.text('Yellow basil leaves'), findsOneWidget);

      // Owner menu -> Delete -> Confirm bottom sheet.
      await tester.tap(find.byTooltip('Post options'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();
      expect(find.text('Delete this post?'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'Delete post'));
      await tester.pumpAndSettle();
      expect(find.text('No discussions yet'), findsOneWidget);
    });
  });

  group('ForumDetailScreen & ForumFormScreen', () {
    testWidgets('posts, edits, votes, and deletes replies on detail screen',
        (tester) async {
      var replies = List.of([
        {
          'id': 5,
          'body': 'Check soil drainage',
          'author': _memberPost['author'],
          'created_at': '2026-12-06T10:00:00+07:00',
          'updated_at': '2026-12-06T10:00:00+07:00',
          'is_edited': false,
          'vote_count': 1,
          'user_voted': false,
        },
      ]);

      final api = ForumApi(
        MarketApi(
          Uri.parse('https://example.com'),
          MockClient((req) async {
            final path = req.url.path;
            if (path == '/api/forum/1/') {
              return _ok({
                ..._memberPost,
                'updated_at': '2026-12-06T09:45:00+07:00',
                'replies': replies,
              });
            }
            if (req.method == 'POST' && path == '/api/forum/1/replies/') {
              final body = jsonDecode(req.body)['body'] as String;
              replies = [
                ...replies,
                {
                  'id': 6,
                  'body': body,
                  'author': _memberPost['author'],
                  'created_at': '2026-12-06T10:05:00+07:00',
                  'updated_at': '2026-12-06T10:05:00+07:00',
                  'is_edited': false,
                  'vote_count': 0,
                  'user_voted': false,
                },
              ];
              return _ok(replies.last, status: 201);
            }
            if (req.method == 'PUT' && path == '/api/forum/replies/5/') {
              final body = jsonDecode(req.body)['body'] as String;
              replies[0] = {...replies[0], 'body': body, 'is_edited': true};
              return _ok(replies[0]);
            }
            if (req.method == 'POST' && path == '/api/forum/replies/5/vote/') {
              replies[0] = {...replies[0], 'vote_count': 2, 'user_voted': true};
              return _ok({'count': 2, 'voted': true});
            }
            if (req.method == 'DELETE' && path == '/api/forum/replies/5/') {
              replies = replies.where((r) => r['id'] != 5).toList();
              return http.Response('', 204);
            }
            return _ok({}, status: 404);
          }),
          session: memberSession,
        ),
      );

      await tester.pumpWidget(_wrap(ForumDetailScreen(
        api: api,
        forumId: 1,
        username: 'alice',
        topics: const [ForumTopic(value: 'plant_care', label: 'Plant care')],
      )));
      await tester.pumpAndSettle();

      expect(find.text('1 answer'), findsOneWidget);
      expect(find.text('Check soil drainage'), findsOneWidget);

      // Post a new answer.
      await tester.enterText(
        find.widgetWithText(TextField, 'Share your thoughts....'),
        'Move to partial shade',
      );
      await tester.pump();
      await tester.tap(find.text('Post answer'));
      await tester.pumpAndSettle();
      expect(find.text('2 answers'), findsOneWidget);
      expect(find.text('Move to partial shade'), findsOneWidget);

      // Vote on first reply.
      await tester.tap(find.bySemanticsLabel('Upvote').at(1));
      await tester.pumpAndSettle();
      expect(find.text('2'), findsOneWidget);

      // Edit existing reply.
      await tester.tap(find.byTooltip('Answer options').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Edit'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.widgetWithText(TextField, 'Check soil drainage'),
        'Check pot drainage holes',
      );
      await tester.pump();
      await tester.tap(find.text('Save changes'));
      await tester.pumpAndSettle();
      expect(find.text('Check pot drainage holes'), findsOneWidget);

      // Delete edited reply.
      await tester.tap(find.byTooltip('Answer options').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Delete reply'));
      await tester.pumpAndSettle();
      expect(find.text('Check pot drainage holes'), findsNothing);
    });

    testWidgets('validates empty fields and submits create & edit post forms',
        (tester) async {
      final api = ForumApi(
        MarketApi(
          Uri.parse('https://example.com'),
          MockClient((req) async {
            return _ok({
              ..._memberPost,
              'updated_at': '2026-12-06T09:45:00+07:00',
              'replies': const [],
            }, status: 201);
          }),
          session: memberSession,
        ),
      );

      const topics = [ForumTopic(value: 'plant_care', label: 'Plant care')];

      // 1. Create mode validation + submission.
      await tester.pumpWidget(
        _wrap(ForumFormScreen(api: api, topics: topics)),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Create post'));
      await tester.pumpAndSettle();
      expect(find.text('Title can’t be empty'), findsOneWidget);
      expect(find.text('Description can’t be empty'), findsOneWidget);
      expect(find.text('Select a topic'), findsOneWidget);

      await tester.enterText(
        find.widgetWithText(TextField, 'Summary of your post'),
        'New basil question',
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'Your question or thoughts'),
        'How often should I prune?',
      );
      await tester.tap(find.text('Select the topic of your post'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Plant care').last);
      await tester.pumpAndSettle();

      await tester.tap(find.text('Create post'));
      await tester.pumpAndSettle();

      // 2. Edit mode prefills existing post and allows removing current image.
      final existing = Forum.fromJson(_memberPost);
      await tester.pumpWidget(
        _wrap(ForumFormScreen(api: api, forum: existing, topics: topics)),
      );
      await tester.pumpAndSettle();

      expect(find.text('Edit Post'), findsOneWidget);
      expect(find.text('Current image'), findsOneWidget);
      await tester.tap(find.byTooltip('Remove image'));
      await tester.pumpAndSettle();
      expect(find.text('Choose a file'), findsOneWidget);
    });
  });
}