import 'package:flutter_test/flutter_test.dart';
import 'package:urfunfarming_mobile/forum/forms/forum_form_data.dart';
import 'package:urfunfarming_mobile/forum/forms/reply_form_data.dart';
import 'package:urfunfarming_mobile/forum/models/forum.dart';
import 'package:urfunfarming_mobile/forum/models/forum_detail.dart';
import 'package:urfunfarming_mobile/forum/models/paged_forums.dart';
import 'package:urfunfarming_mobile/forum/widgets/forum_style.dart';

const visitorJson = {
  'id': 1,
  'title': 'Yellow basil',
  'topic': 'plant_care',
  'topic_label': 'Plant care',
  'is_answered': false,
  'vote_count': 3,
  'reply_count': 2,
};

const authorJson = {
  'username': 'alice',
  'display_name': 'Alice Green',
  'initials': 'AG'
};

final memberJson = {
  ...visitorJson,
  'description': 'Any tips?',
  'image': null,
  'author': authorJson,
  'created_at': '2026-12-06T09:41:00+07:00',
  'is_edited': true,
  'user_voted': true,
};

void main() {
  group('Forum.fromJson', () {
    test('visitor view has no member fields', () {
      final forum = Forum.fromJson(visitorJson);
      expect(forum.isMemberView, isFalse);
      expect(forum.description, isNull);
      expect(forum.hasVoted, isFalse);
      expect(forum.isOwnedBy('alice'), isFalse);
    });

    test('member view reads author, vote and edited flag', () {
      final forum = Forum.fromJson(memberJson);
      expect(forum.isMemberView, isTrue);
      expect(forum.isOwnedBy('alice'), isTrue);
      expect(forum.isOwnedBy('bob'), isFalse);
      expect(forum.hasVoted, isTrue);
      expect(forum.isEdited, isTrue);
    });

    test('copyWith changes only what it is given', () {
      final forum =
          Forum.fromJson(memberJson).copyWith(voteCount: 4, userVoted: false);
      expect((forum.voteCount, forum.hasVoted, forum.title),
          (4, false, 'Yellow basil'));
    });
  });

  test('PagedForums knows if there is a next page', () {
    final page = PagedForums.fromJson({
      'count': 11,
      'page': 1,
      'num_pages': 2,
      'results': [visitorJson],
    });
    expect(page.hasNext, isTrue);
    expect(page.results.single.id, 1);
  });

  test('ForumDetail reads the post and its replies', () {
    final detail = ForumDetail.fromJson({
      ...memberJson,
      'updated_at': '2026-12-06T09:45:00+07:00',
      'replies': [
        {
          'id': 5,
          'body': 'Water less',
          'author': authorJson,
          'created_at': '2026-12-06T10:00:00+07:00',
          'updated_at': '2026-12-06T10:00:00+07:00',
          'is_edited': false,
          'vote_count': 1,
          'user_voted': false,
        },
      ],
    });
    expect(detail.forum.title, 'Yellow basil');
    expect(detail.replies.single.body, 'Water less');
    expect(detail.replies.single.isOwnedBy('alice'), isTrue);
  });

  group('form messages match the website', () {
    test('post form', () {
      expect(ForumFormData.validateTitle('  '), 'Title can’t be empty');
      expect(
          ForumFormData.validateDescription(''), 'Description can’t be empty');
      expect(ForumFormData.validateTopic(null), 'Select a topic');
      expect(ForumFormData.validateTitle('ok'), isNull);
      expect(ForumFormData.validateTitle('x' * 301), isNotNull);
      expect(
          ForumFormData(title: 'a', description: 'b', topic: 'other')
              .validate(),
          isEmpty);
    });

    test('toFields trims and only sends remove_image when it applies', () {
      final form = ForumFormData(
          title: ' a ', description: ' b ', topic: 'other', removeImage: true);
      expect(form.toFields(), {
        'title': 'a',
        'description': 'b',
        'topic': 'other',
        'remove_image': 'true'
      });
    });

    test('reply form', () {
      expect(ReplyFormData.validateBody('   '), 'Answer can’t be empty');
      expect(ReplyFormData.validateBody('x' * 3001), isNotNull);
      expect(ReplyFormData(body: ' hi ').toJson(), {'body': 'hi'});
    });
  });

  test('timeAgo', () {
    DateTime ago(Duration d) => DateTime.now().subtract(d);
    expect(timeAgo(ago(const Duration(seconds: 10))), 'just now');
    expect(timeAgo(ago(const Duration(minutes: 4, seconds: 5))), '4 mins ago');
    expect(timeAgo(ago(const Duration(hours: 1, minutes: 5))), '1 h ago');
    expect(timeAgo(ago(const Duration(days: 2, hours: 1))), '2 days ago');
  });
}
