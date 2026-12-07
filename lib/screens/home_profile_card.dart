import 'dart:ui' show PathMetric;
// Kept for Flutter 3.24.5 support. Switch to material_ui when everyone is on 3.47+.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:urfunfarming_mobile/auth/auth_api.dart';
import 'package:urfunfarming_mobile/marketplace/market_api.dart';
import 'package:urfunfarming_mobile/theme.dart';
import 'package:urfunfarming_mobile/widgets/profile_menu.dart';

/// Figma: Home / Profile card, the website's home-profile card. Who is
/// logged in, their roles, area and join date; a dashed chip adds the
/// missing role on the profile page.
class HomeProfileCard extends StatefulWidget {
  const HomeProfileCard({
    super.key,
    required this.user,
    required this.onOpenProfile,
    this.api,
    this.onSessionCheck,
  });

  /// What the shell already knows; shown until the profile loads.
  final AuthUser user;
  final VoidCallback onOpenProfile;

  /// Loads the area and join date; without it the card shows [user] only.
  final MarketApi? api;

  /// Called when the load fails; it may have found the session over.
  final VoidCallback? onSessionCheck;

  @override
  State<HomeProfileCard> createState() => _HomeProfileCardState();
}

class _HomeProfileCardState extends State<HomeProfileCard> {
  AccountProfile? _profile;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final api = widget.api;
    if (api == null) return;
    try {
      final profile = await AuthApi(api).profile();
      if (mounted) setState(() => _profile = profile);
    } on MarketFailure {
      // The card still shows the name and roles.
      widget.onSessionCheck?.call();
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final profile = _profile;
    final user = profile?.user ?? widget.user;
    final since = profile?.memberSince;
    final details = [
      user.roles,
      profile?.place ?? '',
      if (since != null) 'Member since ${monthYear(since)}',
    ].where((part) => part.isNotEmpty).join(' · ');
    final initials = initialsOf(user.displayName);
    return Semantics(
      container: true,
      label: 'Your profile',
      child: Container(
        // The chips' 44 px tap areas add 6.5 px below; Figma's 20 px stays.
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 13.5),
        decoration: BoxDecoration(
          color: colors.surfaceContainerLowest,
          borderRadius: BorderRadius.circular(AppRadii.lg),
          border: Border.all(color: colors.outlineVariant),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                ExcludeSemantics(
                  child: Container(
                    width: 56,
                    height: 56,
                    alignment: Alignment.center,
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: colors.primary,
                      shape: BoxShape.circle,
                    ),
                    // FittedBox cannot lay out empty text on Flutter 3.24.5.
                    child: initials.isEmpty
                        ? null
                        : FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              initials,
                              style: AppText.h3.copyWith(
                                color: colors.onSurface,
                              ),
                            ),
                          ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        user.username.isEmpty
                            ? user.displayName
                            : '${user.displayName} · @${user.username}',
                        style: AppText.h3.copyWith(color: colors.onSurface),
                      ),
                      if (details.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          details,
                          style: AppText.small.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
            // Figma's 14 px, less the tap area's 6.5 px above the chips.
            const SizedBox(height: 7.5),
            Wrap(
              spacing: 8,
              children: [
                if (user.isGrower)
                  const _RoleChip('Grower')
                else
                  _AddRoleChip('+ Add grower', onTap: widget.onOpenProfile),
                if (user.isBuyer)
                  const _RoleChip('Buyer')
                else
                  _AddRoleChip('+ Add buyer', onTap: widget.onOpenProfile),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// "Oct 2026", as the website's date:"M Y".
String monthYear(DateTime date) {
  const months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', //
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];
  return '${months[date.month - 1]} ${date.year}';
}

/// Figma: Role chip / Role.
class _RoleChip extends StatelessWidget {
  const _RoleChip(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return ConstrainedBox(
      // At least 44 px, like the add chip; taller with large text.
      constraints: const BoxConstraints(minHeight: 44),
      // Only as wide as the chip, so chips share a row.
      child: Center(
        widthFactor: 1,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: ShapeDecoration(
            color: colors.secondaryContainer,
            shape: const StadiumBorder(),
          ),
          child: Text(
            label,
            style: AppText.labelSmall.copyWith(color: colors.onSurface),
          ),
        ),
      ),
    );
  }
}

/// Figma: Role chip / Add. Dashed, and opens the profile's roles.
class _AddRoleChip extends StatelessWidget {
  const _AddRoleChip(this.label, {required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Semantics(
      button: true,
      child: InkWell(
        onTap: onTap,
        customBorder: const StadiumBorder(),
        // The whole 44 px row is the tap area, not only the 31 px chip.
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 44),
          child: Center(
            widthFactor: 1,
            child: CustomPaint(
              painter: const _DashedStadium(AppColors.field),
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10.5, vertical: 6),
                child: Text(
                  label,
                  style: AppText.labelSmall
                      .copyWith(color: colors.onSurfaceVariant),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// A 1.5 px dashed outline (4 on, 3 off) inside a stadium.
class _DashedStadium extends CustomPainter {
  const _DashedStadium(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    const width = 1.5;
    final rect = (Offset.zero & size).deflate(width / 2);
    final outline = Path()
      ..addRRect(RRect.fromRectAndRadius(rect, Radius.circular(rect.height)));
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = width;
    for (final PathMetric metric in outline.computeMetrics()) {
      for (var d = 0.0; d < metric.length; d += 7) {
        canvas.drawPath(metric.extractPath(d, d + 4), paint);
      }
    }
  }

  @override
  bool shouldRepaint(_DashedStadium old) => old.color != color;
}
