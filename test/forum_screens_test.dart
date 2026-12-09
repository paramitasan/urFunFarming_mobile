import 'dart:async';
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
import 'package:urfunfarming_mobile/forum/widgets/reply_card.dart';
import 'package:urfunfarming_mobile/marketplace/market_api.dart';
import 'package:urfunfarming_mobile/theme.dart';

const _transparentPng = <int>[
  0x89,
  0x50,
  0x4E,
  0x47,
  0x0D,
  0x0A,
  0x1A,
  0x0A,
  0x00,
  0x00,
  0x00,
  0x0D,
  0x49,
  0x48,
  0x44,
  0x52,
  0x00,
  0x00,
  0x00,
  0x01,
  0x00,
  0x00,
  0x00,
  0x01,
  0x08,
  0x06,
  0x00,
  0x00,
  0x00,
  0x1F,
  0x15,
  0xC4,
  0x89,
  0x00,
  0x00,
  0x00,
  0x0A,
  0x49,
  0x44,
  0x41,
  0x54,
  0x78,
  0x9C,
  0x63,
  0x00,
  0x01,
  0x00,
  0x00,
  0x05,
  0x00,
  0x01,
  0x0D,
  0x0A,
  0x2D,
  0xB4,
  0x00,
  0x00,
  0x00,
  0x00,
  0x49,
  0x45,
  0x4E,
  0x44,
  0xAE,
  0x42,
  0x60,
  0x82,
];

class _FakeImageHttpOverrides extends HttpOverrides {
  @override
  HttpClient createHttpClient(SecurityContext? context) => _FakeHttpClient();
}

class _FakeHttpClient implements HttpClient {
  @override
  bool autoUncompress = true;

  @override
  Future<HttpClientRequest> getUrl(Uri url) async => _FakeHttpClientRequest();

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeHttpClientRequest implements HttpClientRequest {
  @override
  HttpHeaders get headers => _FakeHttpHeaders();

  @override
  Future<HttpClientResponse> close() async => _FakeHttpClientResponse();

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeHttpHeaders implements HttpHeaders {
  @override
  void add(String name, Object value, {bool preserveHeaderCase = false}) {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeHttpClientResponse extends Stream<List<int>>
    implements HttpClientResponse {
  @override
  int get statusCode => 200;

  @override
  int get contentLength => _transparentPng.length;

  @override
  HttpClientResponseCompressionState get compressionState =>
      HttpClientResponseCompressionState.notCompressed;

  @override
  StreamSubscription<List<int>> listen(
    void Function(List<int> event)? onData, {
    Function? onError,
    void Function()? onDone,
    bool? cancelOnError,
  }) =>
      Stream<List<int>>.value(_transparentPng).listen(
        onData,
        onError: onError,
        onDone: onDone,
        cancelOnError: cancelOnError,
      );

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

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
  'image': null,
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
      key: UniqueKey(),
      theme: appTheme(),
      home: Scaffold(body: child),
    );

void _usePhoneViewport(WidgetTester tester) {
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 2.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

void main() {
  setUpAll(() {
    HttpOverrides.global = _FakeImageHttpOverrides();
  });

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
      _usePhoneViewport(tester);
      var loginTapped = false;
      var registerTapped = false;

      final api = ForumApi(
        MarketApi(
          Uri.parse('https://example.com'),
          MockClient((req) async {
            if (req.url.path == '/api/forum/topics/') {
              return _ok(_topicsPayload);
            }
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

      expect(find.text('Yellow basil leaves'), findsOneWidget);
      expect(find.text('Plant care'), findsOneWidget);
      expect(
        find.text('Lower leaves are turning yellow after repotting.'),
        findsNothing,
      );
      expect(find.text('New post'), findsNothing);

      await tester.tap(find.bySemanticsLabel(RegExp('Upvote')));
      await tester.pumpAndSettle();
      expect(find.text('Log in to interact'), findsOneWidget);

      await tester.tap(find.widgetWithText(FilledButton, 'Log in'));
      await tester.pumpAndSettle();
      expect(loginTapped, isTrue);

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
      _usePhoneViewport(tester);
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

      expect(find.text('Alice Green'), findsOneWidget);
      expect(
        find.text('Lower leaves are turning yellow after repotting.'),
        findsOneWidget,
      );
      expect(find.text('New post'), findsOneWidget);

      await tester.tap(find.bySemanticsLabel(RegExp('Upvote')));
      await tester.pumpAndSettle();
      expect(find.text('4'), findsOneWidget);

      await tester.tap(find.byTooltip('Post options'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Answered'));
      await tester.pumpAndSettle();
      expect(find.text('Answered'), findsOneWidget);

      await tester.tap(find.byTooltip('Filters'));
      await tester.pumpAndSettle();
      expect(find.text('Filters'), findsOneWidget);
      await tester.tap(find.text('Seedlings'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Apply'));
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Next page'));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), 'missing');
      await tester.pump(const Duration(milliseconds: 450));
      await tester.pumpAndSettle();
      expect(find.text('No matching discussions'), findsOneWidget);

      await tester.tap(find.text('Reset filter'));
      await tester.pumpAndSettle();
      expect(find.text('Yellow basil leaves'), findsOneWidget);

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
    testWidgets('posts new answer and upvotes reply on detail screen',
        (tester) async {
      _usePhoneViewport(tester);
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
            if (req.method == 'POST' && path == '/api/forum/replies/5/vote/') {
              replies[0] = {...replies[0], 'vote_count': 2, 'user_voted': true};
              return _ok({'count': 2, 'voted': true});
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

      expect(find.text('1 answer'), findsNWidgets(2));
      expect(find.text('Check soil drainage'), findsOneWidget);

      await tester.enterText(
        find.widgetWithText(TextField, 'Share your thoughts....'),
        'Move to partial shade',
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Post answer'));
      await tester.pumpAndSettle();

      expect(find.text('2 answers'), findsOneWidget);
      expect(find.text('Move to partial shade'), findsOneWidget);

      await tester.tap(find.descendant(
        of: find.byType(ReplyCard),
        matching: find.bySemanticsLabel(RegExp('Upvote')),
      ));
      await tester.pumpAndSettle();
    });

    testWidgets('edits and deletes own reply on detail screen', (tester) async {
      _usePhoneViewport(tester);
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
            if (req.method == 'PUT' && path == '/api/forum/replies/5/') {
              final body = jsonDecode(req.body)['body'] as String;
              replies[0] = {...replies[0], 'body': body, 'is_edited': true};
              return _ok(replies[0]);
            }
            if (req.method == 'DELETE' && path == '/api/forum/replies/5/') {
              replies = [];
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

      // Open reply overflow menu -> Edit.
      await tester.tap(find.byTooltip('Answer options'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Edit'));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byWidgetPredicate(
          (w) => w is TextField && w.controller?.text == 'Check soil drainage',
        ),
        'Check pot drainage holes',
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save changes'));
      await tester.pumpAndSettle();
      expect(find.text('Check pot drainage holes'), findsOneWidget);

      // Open reply overflow menu -> Delete -> Confirm.
      await tester.tap(find.byTooltip('Answer options'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Delete reply'));
      await tester.pumpAndSettle();
      expect(find.text('Check pot drainage holes'), findsNothing);
      expect(find.text('No answers yet'), findsOneWidget);
    });

    testWidgets('validates empty fields and submits create & edit post forms',
        (tester) async {
      _usePhoneViewport(tester);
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

      await tester.ensureVisible(find.text('Create post'));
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
      await tester.ensureVisible(find.text('Select the topic of your post'));
      await tester.tap(find.text('Select the topic of your post'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Plant care').last);
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Create post'));
      await tester.tap(find.text('Create post'));
      await tester.pumpAndSettle();

      // 2. Edit mode prefills existing post and allows removing current image.
      final existing = Forum.fromJson({
        ..._memberPost,
        'image': 'https://example.com/basil.jpg',
      });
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

  group('ForumPage navigation, filters, pagination & error states', () {
    testWidgets(
        'handles load retry, filter sheet options, pager circles, edit post, and create flow',
        (tester) async {
      _usePhoneViewport(tester);
      var failInitialList = true;
      final queriesSeen = <Uri>[];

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
            if (path == '/api/forum/topics/') {
              return _ok(_topicsPayload);
            }
            if (path == '/api/forum/' && req.method == 'GET') {
              queriesSeen.add(req.url);
              if (failInitialList) {
                failInitialList = false;
                return _ok({'detail': 'Temporary failure'}, status: 500);
              }
              final page = int.parse(req.url.queryParameters['page'] ?? '1');
              return _ok({
                'count': 12,
                'page': page,
                'num_pages': 3,
                'results': [
                  _memberPost,
                  {
                    ..._memberPost,
                    'id': 2,
                    'title': 'Compost tea ratio',
                  },
                ],
              });
            }
            if (path == '/api/forum/' && req.method == 'POST') {
              return _ok({
                ..._memberPost,
                'id': 99,
                'title': 'Created from FAB',
                'updated_at': '2026-12-06T09:45:00+07:00',
                'replies': const [],
              }, status: 201);
            }
            if (path == '/api/forum/1/' && req.method == 'PUT') {
              return _ok({
                ..._memberPost,
                'title': 'Updated basil title',
                'updated_at': '2026-12-06T09:45:00+07:00',
                'replies': const [],
              });
            }
            if (path == '/api/forum/99/') {
              return _ok({
                ..._memberPost,
                'id': 99,
                'title': 'Created from FAB',
                'updated_at': '2026-12-06T09:45:00+07:00',
                'replies': const [],
              });
            }
            return _ok({}, status: 404);
          }),
          session: memberSession,
        ),
      );

      await tester.pumpWidget(_wrap(ForumPage(api: api)));
      await tester.pumpAndSettle();

      // Initial load error -> tap Try again.
      expect(find.text('Try again'), findsOneWidget);
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();
      expect(find.text('Yellow basil leaves'), findsOneWidget);

      // Search via keyboard submit action.
      await tester.enterText(find.byType(TextField), 'basil');
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.pumpAndSettle();
      expect(queriesSeen.last.queryParameters['q'], 'basil');

      // Open filter sheet -> choose All topics, My questions, Sort by, Reset, then Apply.
      await tester.tap(find.byTooltip('Filters'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('My questions'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Newest first'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Oldest first').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Reset filter'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('All topics'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Apply'));
      await tester.pumpAndSettle();

      // Pagination: tap page '2' circle, then Previous page button.
      await tester.tap(find.text('2'));
      await tester.pumpAndSettle();
      expect(queriesSeen.last.queryParameters['page'], '2');

      await tester.tap(find.byTooltip('Previous page'));
      await tester.pumpAndSettle();
      expect(queriesSeen.last.queryParameters['page'], '1');

      // Edit post from ForumPage card menu -> saves and returns.
      await tester.tap(find.byTooltip('Post options').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Edit'));
      await tester.pumpAndSettle();
      expect(find.text('Edit Post'), findsOneWidget);
      await tester.tap(find.text('Save changes'));
      await tester.pumpAndSettle();
      expect(find.text('Yellow basil leaves'), findsOneWidget);

      // Create new post via FAB -> submits and navigates to ForumDetailScreen.
      await tester.tap(find.text('New post'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.widgetWithText(TextField, 'Summary of your post'),
        'Created from FAB',
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'Your question or thoughts'),
        'How to start seedlings?',
      );
      await tester.ensureVisible(find.text('Select the topic of your post'));
      await tester.tap(find.text('Select the topic of your post'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Plant care').last);
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Create post'));
      await tester.tap(find.text('Create post'));
      await tester.pumpAndSettle();

      expect(find.text('Created from FAB'), findsOneWidget);
      await tester.tap(find.text('Back to forum'));
      await tester.pumpAndSettle();
    });
  });
}
