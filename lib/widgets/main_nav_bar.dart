// Kept for Flutter 3.24.5 support. Switch to material_ui when everyone is on 3.47+.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:urfunfarming_mobile/screens/app_shell.dart';
import 'package:urfunfarming_mobile/widgets/floating_nav_bar.dart';

/// Home, Market, Forum, Explore. Home stays active on the grower tools.
class MainNavBar extends StatelessWidget {
  const MainNavBar({super.key, required this.current, required this.onSelect});

  final AppDestination current;
  final ValueChanged<AppDestination> onSelect;

  static const _tabs = [
    (AppDestination.home, 'Home', 'assets/icons/nav_home.svg'),
    (AppDestination.market, 'Market', 'assets/icons/nav_market.svg'),
    (AppDestination.forum, 'Forum', 'assets/icons/nav_forum.svg'),
    (AppDestination.explore, 'Explore', 'assets/icons/nav_explore.svg'),
  ];

  @override
  Widget build(BuildContext context) {
    final active = current.inHomeSection ? AppDestination.home : current;
    return FloatingNavBar(
      entries: [
        for (final (destination, label, icon) in _tabs)
          NavBarEntry(
            label: label,
            icon: icon,
            selected: destination == active,
            onTap: () => onSelect(destination),
          ),
      ],
    );
  }
}
