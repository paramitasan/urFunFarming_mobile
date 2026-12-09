import 'package:flutter/material.dart';
import 'package:urfunfarming_mobile/forum/widgets/forum_style.dart';

class AuthorAvatar extends StatelessWidget {
  const AuthorAvatar({super.key, required this.initials, this.size = 40});

  final String initials;
  final double size;

  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: const BoxDecoration(
            color: ForumColors.avatar, shape: BoxShape.circle),
        child: Text(initials,
            style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w600,
                fontSize: size * 0.38)),
      );
}

class TopicChip extends StatelessWidget {
  const TopicChip(this.label, {super.key});

  final String label;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: ForumColors.chip,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: ForumColors.border),
        ),
        child: Text(label,
            style: const TextStyle(
                color: ForumColors.ink,
                fontWeight: FontWeight.w600,
                fontSize: 13)),
      );
}

class AnsweredBadge extends StatelessWidget {
  const AnsweredBadge({super.key});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: ForumColors.chip,
          borderRadius: BorderRadius.circular(20),
        ),
        child: const Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(Icons.check_circle_outline, size: 16, color: ForumColors.ink),
          SizedBox(width: 6),
          Text('Answered',
              style: TextStyle(
                  color: ForumColors.ink,
                  fontWeight: FontWeight.w600,
                  fontSize: 13)),
        ]),
      );
}

/// Upvote pill: arrow and count. Filled green when the user has voted.
class VoteButton extends StatelessWidget {
  const VoteButton(
      {super.key,
      required this.count,
      required this.voted,
      required this.onTap});

  final int count;
  final bool voted;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final color = voted ? Colors.white : ForumColors.ink;
    return Semantics(
      button: true,
      label: voted ? 'Remove upvote' : 'Upvote',
      child: Material(
        color: voted ? ForumColors.accent : ForumColors.background,
        shape: const StadiumBorder(),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Icon(Icons.arrow_upward, size: 18, color: color),
              const SizedBox(width: 6),
              Text('$count',
                  style: TextStyle(
                      color: color, fontWeight: FontWeight.w600, fontSize: 14)),
            ]),
          ),
        ),
      ),
    );
  }
}

/// Green filled or outlined pill button.
class ForumButton extends StatelessWidget {
  const ForumButton(
    this.label, {
    super.key,
    this.onPressed,
    this.outlined = false,
    this.color = ForumColors.accent,
    this.expand = true,
    this.loading = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool outlined;
  final Color color;
  final bool expand;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final size = expand ? const Size.fromHeight(50) : const Size(0, 44);
    final padding = EdgeInsets.symmetric(horizontal: expand ? 16 : 22);
    final text = loading
        ? const SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(strokeWidth: 2.5))
        : Text(label,
            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15));
    final onTap = loading ? null : onPressed;
    if (outlined) {
      return OutlinedButton(
        onPressed: onTap,
        style: OutlinedButton.styleFrom(
          minimumSize: size,
          padding: padding,
          foregroundColor: ForumColors.ink,
          side: const BorderSide(color: ForumColors.ink, width: 1.5),
          shape: const StadiumBorder(),
        ),
        child: text,
      );
    }
    return FilledButton(
      onPressed: onTap,
      style: FilledButton.styleFrom(
        minimumSize: size,
        padding: padding,
        backgroundColor: color,
        foregroundColor: Colors.white,
        disabledBackgroundColor: Color.lerp(color, Colors.white, 0.6) ?? color,
        disabledForegroundColor: Colors.white,
        shape: const StadiumBorder(),
      ),
      child: text,
    );
  }
}

class BackLink extends StatelessWidget {
  const BackLink(this.label, {super.key, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Align(
        alignment: Alignment.centerLeft,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(8),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              const Icon(Icons.arrow_back, size: 20, color: ForumColors.ink),
              const SizedBox(width: 8),
              Text(label,
                  style: const TextStyle(
                      color: ForumColors.ink,
                      fontWeight: FontWeight.w600,
                      fontSize: 16)),
            ]),
          ),
        ),
      );
}

/// A dropdown with the same box look as the text fields.
class ForumDropdown<T> extends StatelessWidget {
  const ForumDropdown({
    super.key,
    required this.items,
    required this.onChanged,
    this.value,
    this.hint,
    this.errorText,
  });

  final Map<T, String> items; // value -> label
  final T? value;
  final ValueChanged<T?>? onChanged;
  final String? hint;
  final String? errorText;

  @override
  Widget build(BuildContext context) => InputDecorator(
        decoration: forumInputDecoration(errorText: errorText).copyWith(
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 2)),
        child: DropdownButtonHideUnderline(
          child: DropdownButton<T>(
            value: items.containsKey(value) ? value : null,
            isExpanded: true,
            borderRadius: BorderRadius.circular(14),
            dropdownColor: ForumColors.card,
            icon: const Icon(Icons.keyboard_arrow_down, color: ForumColors.ink),
            hint: hint == null
                ? null
                : Text(hint!, style: const TextStyle(color: ForumColors.muted)),
            style: const TextStyle(color: ForumColors.ink, fontSize: 15),
            items: [
              for (final entry in items.entries)
                DropdownMenuItem<T>(value: entry.key, child: Text(entry.value)),
            ],
            onChanged: onChanged,
          ),
        ),
      );
}

class ForumEmptyState extends StatelessWidget {
  const ForumEmptyState(
      {super.key, required this.title, required this.message, this.action});

  final String title;
  final String message;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(24, 40, 24, 32),
        decoration: BoxDecoration(
          color: ForumColors.card,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: ForumColors.border),
        ),
        child: Column(children: [
          Container(
            width: 56,
            height: 56,
            decoration: const BoxDecoration(
                color: ForumColors.chip, shape: BoxShape.circle),
            child: const Icon(Icons.chat_bubble_outline,
                color: ForumColors.avatar),
          ),
          const SizedBox(height: 16),
          Text(title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                  color: ForumColors.ink,
                  fontWeight: FontWeight.w700,
                  fontSize: 18)),
          const SizedBox(height: 8),
          Text(message,
              textAlign: TextAlign.center,
              style: const TextStyle(color: ForumColors.body)),
          if (action != null) ...[const SizedBox(height: 20), action!],
        ]),
      );
}

Future<T?> _showSheet<T>(BuildContext context, WidgetBuilder builder) =>
    showModalBottomSheet<T>(
      context: context,
      backgroundColor: ForumColors.card,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: builder,
    );

/// "Delete this post?" bottom sheet. True when the user confirms.
Future<bool> confirmDelete(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
}) async {
  final result = await _showSheet<bool>(
    context,
    (sheet) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Container(
              width: 48,
              height: 48,
              decoration: const BoxDecoration(
                  color: ForumColors.chip, shape: BoxShape.circle),
              child:
                  const Icon(Icons.delete_outline, color: ForumColors.danger),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title,
                        style: const TextStyle(
                            color: ForumColors.ink,
                            fontWeight: FontWeight.w700,
                            fontSize: 22)),
                    const SizedBox(height: 6),
                    Text(message,
                        style: const TextStyle(color: ForumColors.body)),
                  ]),
            ),
          ]),
          const SizedBox(height: 20),
          ForumButton(confirmLabel,
              color: ForumColors.danger,
              onPressed: () => Navigator.of(sheet).pop(true)),
          const SizedBox(height: 10),
          ForumButton('Cancel',
              outlined: true, onPressed: () => Navigator.of(sheet).pop(false)),
        ]),
      ),
    ),
  );
  return result ?? false;
}

/// "Log in to interact" sheet for visitors.
Future<void> showLoginSheet(
  BuildContext context, {
  VoidCallback? onLogIn,
  VoidCallback? onCreateAccount,
}) =>
    _showSheet<void>(
      context,
      (sheet) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Container(
              width: 56,
              height: 56,
              decoration: const BoxDecoration(
                  color: ForumColors.chip, shape: BoxShape.circle),
              child: const Icon(Icons.person_outline, color: ForumColors.ink),
            ),
            const SizedBox(height: 12),
            const Text('Log in to interact',
                style: TextStyle(
                    color: ForumColors.ink,
                    fontWeight: FontWeight.w700,
                    fontSize: 22)),
            const SizedBox(height: 8),
            const Text(
                'You are browsing as a visitor. Log in or create an account to create forum, add replies, and upvote.',
                textAlign: TextAlign.center,
                style: TextStyle(color: ForumColors.body)),
            const SizedBox(height: 20),
            ForumButton('Log in', onPressed: () {
              Navigator.of(sheet).pop();
              onLogIn?.call();
            }),
            const SizedBox(height: 10),
            ForumButton('Create account', outlined: true, onPressed: () {
              Navigator.of(sheet).pop();
              onCreateAccount?.call();
            }),
            TextButton(
              onPressed: () => Navigator.of(sheet).pop(),
              child: const Text('Keep browsing',
                  style: TextStyle(
                      color: ForumColors.ink, fontWeight: FontWeight.w600)),
            ),
          ]),
        ),
      ),
    );
