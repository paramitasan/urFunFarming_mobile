// Kept for Flutter 3.24.5 support. Switch to material_ui when everyone is on 3.47+.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:urfunfarming_mobile/screens/app_shell.dart';
import 'package:urfunfarming_mobile/widgets/floating_nav_bar.dart';

/// My gardens, Plant journal, Plant care, in a slim bar above the main one.
class GrowerToolsBar extends StatelessWidget {
  const GrowerToolsBar({
    super.key,
    required this.current,
    required this.onSelect,
  });

  final AppDestination current;
  final ValueChanged<AppDestination> onSelect;

  static const _tools = [
    (AppDestination.gardens, 'My gardens', 'assets/icons/tool_gardens.svg'),
    (AppDestination.journal, 'Plant journal', 'assets/icons/tool_journal.svg'),
    (AppDestination.care, 'Plant care', 'assets/icons/tool_care.svg'),
  ];

  @override
  Widget build(BuildContext context) {
    return FloatingNavBar(
      slim: true,
      entries: [
        for (final (destination, label, icon) in _tools)
          NavBarEntry(
            label: label,
            icon: icon,
            selected: destination == current,
            onTap: () => onSelect(destination),
          ),
      ],
    );
  }
}
