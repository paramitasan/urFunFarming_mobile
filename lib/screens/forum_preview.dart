import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
// Kept for Flutter 3.24.5 support. Switch to material_ui when everyone is on 3.47+.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:urfunfarming_mobile/marketplace/market_api.dart';
import 'package:urfunfarming_mobile/screens/home_visitor.dart';
import 'package:urfunfarming_mobile/theme.dart';

/// A question from the public forum list, with the fields visitors get.
class ForumQuestion {
  const ForumQuestion({
    required this.title,
    required this.topicLabel,
    required this.replyCount,
  });

  final String title;
  final String topicLabel;
  final int replyCount;

  /// "4 answers in Plant care", as the website's landing page says it.
  String get meta =>
      '$replyCount answer${replyCount == 1 ? '' : 's'} in $topicLabel';
}

/// The newest questions from GET /api/forum/, which is open to visitors.
/// Read-only; the forum module itself is a teammate's.
Future<List<ForumQuestion>> newestQuestions(MarketApi api) async {
  final request = http.Request('GET', api.origin.resolve('/api/forum/'))
    ..followRedirects = false
    ..headers['Accept'] = 'application/json';
  final http.Response response;
  try {
    response = await api.client
        .send(request)
        .then(http.Response.fromStream)
        .timeout(const Duration(seconds: 15));
  } on TimeoutException {
    throw const MarketFailure('The server took too long.');
  } on http.ClientException {
    throw const MarketFailure('Cannot reach the server.');
  }
  if (response.statusCode != 200) {
    throw MarketFailure('The server answered HTTP ${response.statusCode}.',
        response.statusCode);
  }
  final Object? body;
  try {
    body = jsonDecode(utf8.decode(response.bodyBytes));
  } on FormatException {
    throw const MarketFailure('The server did not return JSON.');
  }
  final results = body is Map ? body['results'] : null;
  if (results is! List) {
    throw const MarketFailure('The server did not return the expected JSON.');
  }
  return [
    for (final item in results)
      if (item
          case {
            'title': final String title,
            'topic_label': final String topicLabel,
            'reply_count': final int replyCount,
          })
        ForumQuestion(
          title: title,
          topicLabel: topicLabel,
          replyCount: replyCount,
        ),
  ];
}

/// Figma: From the forum. The two newest questions; hidden while loading,
/// with a message on errors or when there are none.
class ForumPreview extends StatefulWidget {
  const ForumPreview({
    super.key,
    required this.api,
    required this.gap,
    required this.onSeeAll,
  });

  final MarketApi api;

  /// Space above the section, left out with it.
  final double gap;
  final VoidCallback onSeeAll;

  static const shown = 2;

  @override
  State<ForumPreview> createState() => _ForumPreviewState();
}

class _ForumPreviewState extends State<ForumPreview> {
  late final Future<List<ForumQuestion>> _questions =
      newestQuestions(widget.api);

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return FutureBuilder<List<ForumQuestion>>(
      future: _questions,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const SizedBox.shrink();
        }
        final questions =
            snapshot.data?.take(ForumPreview.shown).toList() ?? const [];
        if (questions.isEmpty) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SectionHeading(
                title: 'From the forum',
                onSeeAll: widget.onSeeAll,
                gapAbove: widget.gap,
                gapBelow: 10,
              ),
              SectionMessage(snapshot.hasError
                  ? 'Couldn’t load the questions. Try again later.'
                  : 'No questions yet. Be the first to ask.'),
            ],
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SectionHeading(
              title: 'From the forum',
              onSeeAll: widget.onSeeAll,
              gapAbove: widget.gap,
              gapBelow: 10,
            ),
            DecoratedBox(
              decoration: BoxDecoration(
                color: colors.surfaceContainerLowest,
                borderRadius: BorderRadius.circular(AppRadii.lg),
                border: Border.all(color: colors.outlineVariant),
              ),
              child: Padding(
                // Figma's 16/4 inside the 1 px border.
                padding:
                    const EdgeInsets.symmetric(horizontal: 17, vertical: 5),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (var i = 0; i < questions.length; i++) ...[
                      if (i > 0)
                        Divider(
                          height: 1,
                          thickness: 1,
                          color: colors.outlineVariant,
                        ),
                      _QuestionRow(questions[i]),
                    ],
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _QuestionRow extends StatelessWidget {
  const _QuestionRow(this.question);

  final ForumQuestion question;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            question.title,
            style: AppText.label.copyWith(color: colors.onSurface),
          ),
          const SizedBox(height: 2),
          Text(
            question.meta,
            style: AppText.caption.copyWith(color: colors.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}
