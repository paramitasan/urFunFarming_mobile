import 'dart:math' as math;
import 'package:flutter_svg/flutter_svg.dart';
// Kept for Flutter 3.24.5 support. Switch to material_ui when everyone is on 3.47+.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:urfunfarming_mobile/theme.dart';

/// Figma: Pagination. Round buttons under the list: previous, the page
/// numbers and next. 10 journals per page, like on the website.
class JournalPagination extends StatelessWidget {
  const JournalPagination({
    super.key,
    required this.page,
    required this.numPages,
    required this.onPage,
  });

  final int page;
  final int numPages;
  final ValueChanged<int> onPage;

  // At most 5 numbers fit next to the arrows on a phone.
  static const _maxNumbers = 5;

  @override
  Widget build(BuildContext context) {
    // A window of pages around the current one, e.g. 3 4 [5] 6 7.
    final shown = math.min(numPages, _maxNumbers);
    final first = (page - shown ~/ 2).clamp(1, numPages - shown + 1);
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        _PageButton(
          // The down chevron turned a quarter clockwise points left.
          arrowTurns: 1,
          onTap: page > 1 ? () => onPage(page - 1) : null,
        ),
        for (var n = first; n < first + shown; n++) ...[
          const SizedBox(width: 8),
          _PageButton(
            number: n,
            current: n == page,
            onTap: n == page ? null : () => onPage(n),
          ),
        ],
        const SizedBox(width: 8),
        _PageButton(
          arrowTurns: 3,
          onTap: page < numPages ? () => onPage(page + 1) : null,
        ),
      ],
    );
  }
}

/// Figma: Page button. A 40 px circle with a number or an arrow. The
/// arrows fade to 40% on the first and last page.
class _PageButton extends StatelessWidget {
  const _PageButton({
    this.number,
    this.arrowTurns = 0,
    this.current = false,
    this.onTap,
  });

  final int? number;
  final int arrowTurns;
  final bool current;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final isArrow = number == null;
    final button = Material(
      color: current ? AppColors.forest : AppColors.surface,
      shape: CircleBorder(
        side: BorderSide(color: current ? AppColors.forest : AppColors.field),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: SizedBox.square(
          dimension: 40,
          child: Center(
            child: isArrow
                ? RotatedBox(
                    quarterTurns: arrowTurns,
                    child: SvgPicture.asset(
                      'assets/icons/journal_chevron_down.svg',
                      width: 18,
                      height: 18,
                    ),
                  )
                : Text(
                    '$number',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      // core/on-dark in Figma
                      color:
                          current ? const Color(0xFFC9E2C4) : AppColors.forest,
                    ),
                  ),
          ),
        ),
      ),
    );
    // Only the arrows fade; the current page has no tap but stays bright.
    return Semantics(
      button: true,
      label: isArrow
          ? (arrowTurns == 1 ? 'Previous page' : 'Next page')
          : 'Page $number',
      selected: current,
      child: Opacity(
        opacity: isArrow && onTap == null ? 0.4 : 1,
        child: button,
      ),
    );
  }
}
