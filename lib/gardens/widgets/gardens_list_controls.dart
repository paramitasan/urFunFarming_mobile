// Kept for Flutter 3.24.5 support. Switch to material_ui when everyone is on 3.47+.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:urfunfarming_mobile/theme.dart';

class GardensSearchField extends StatelessWidget {
  const GardensSearchField({
    super.key,
    required this.controller,
    required this.label,
    required this.onChanged,
    required this.onSubmitted,
  });

  final TextEditingController controller;
  final String label;
  final ValueChanged<String> onChanged;
  final ValueChanged<String> onSubmitted;

  @override
  Widget build(BuildContext context) {
    const radius = BorderRadius.all(Radius.circular(AppRadii.md));
    return TextField(
      controller: controller,
      onChanged: onChanged,
      onSubmitted: onSubmitted,
      textInputAction: TextInputAction.search,
      maxLength: 100,
      decoration: InputDecoration(
        labelText: label,
        counterText: '',
        prefixIcon: const Icon(Icons.search, color: AppColors.muted),
        filled: true,
        fillColor: AppColors.surface,
        border: const OutlineInputBorder(borderRadius: radius),
        enabledBorder: const OutlineInputBorder(
          borderRadius: radius,
          borderSide: BorderSide(color: AppColors.field),
        ),
      ),
    );
  }
}

class GardensFilterPanel extends StatelessWidget {
  const GardensFilterPanel({
    super.key,
    required this.expanded,
    required this.onToggle,
    required this.onReset,
    required this.child,
  });

  final bool expanded;
  final VoidCallback onToggle;
  final VoidCallback onReset;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadii.lg),
        border: Border.all(color: AppColors.border),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 12,
              children: [
                const Text('Filters', style: AppText.h3),
                Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 4,
                  children: [
                    OutlinedButton(
                      onPressed: onToggle,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.forest,
                        side: const BorderSide(color: AppColors.border),
                      ),
                      child: Text(expanded ? 'Hide filters' : 'Show filters'),
                    ),
                    TextButton(
                      onPressed: onReset,
                      style: TextButton.styleFrom(
                          foregroundColor: AppColors.forest),
                      child: const Text(
                        'Reset',
                        style: TextStyle(decoration: TextDecoration.underline),
                      ),
                    ),
                  ],
                ),
              ],
            ),
            if (expanded)
              Padding(
                  padding: const EdgeInsets.only(top: 4, bottom: 8),
                  child: child),
          ],
        ),
      ),
    );
  }
}

class GardensSortToolbar extends StatelessWidget {
  const GardensSortToolbar({
    super.key,
    required this.countLabel,
    this.subtitle,
    required this.sortLabel,
    required this.sort,
    required this.options,
    required this.onChanged,
  });

  final String countLabel;
  final String? subtitle;
  final String sortLabel;
  final String sort;
  final Map<String, String> options;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final description = subtitle;
    final heading = description == null
        ? Text(countLabel, style: AppText.h3)
        : Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(countLabel, style: AppText.h3),
              const SizedBox(height: 4),
              Text(description,
                  style: AppText.small.copyWith(color: AppColors.muted)),
            ],
          );
    final dropdown = GardensSelect(
      label: sortLabel,
      value: sort,
      options: options,
      onChanged: onChanged,
    );
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth >= 540) {
          return Row(
            children: [
              Expanded(child: heading),
              const SizedBox(width: 16),
              SizedBox(width: 200, child: dropdown),
            ],
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [heading, const SizedBox(height: 8), dropdown],
        );
      },
    );
  }
}

class GardensSelect extends StatelessWidget {
  const GardensSelect({
    super.key,
    required this.label,
    required this.value,
    required this.options,
    required this.onChanged,
  });

  final String label;
  final String value;
  final Map<String, String> options;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: label,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppRadii.md),
          border: Border.all(color: AppColors.field),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: value,
              isExpanded: true,
              borderRadius: BorderRadius.circular(AppRadii.md),
              style: Theme.of(context)
                  .textTheme
                  .bodyLarge
                  ?.copyWith(color: AppColors.forest),
              items: [
                for (final option in options.entries)
                  DropdownMenuItem(
                    value: option.key,
                    child: Text(option.value, overflow: TextOverflow.ellipsis),
                  ),
              ],
              onChanged: (selection) {
                if (selection != null && selection != value) {
                  onChanged(selection);
                }
              },
            ),
          ),
        ),
      ),
    );
  }
}

class GardensListMessage extends StatelessWidget {
  const GardensListMessage(
      {super.key, required this.title, required this.message, this.action});

  final String title;
  final String message;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadii.lg),
        border: Border.all(color: AppColors.border),
      ),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            Text(title, textAlign: TextAlign.center, style: AppText.h3),
            const SizedBox(height: 8),
            Text(message,
                textAlign: TextAlign.center,
                style: AppText.small.copyWith(color: AppColors.muted)),
            if (action != null) ...[const SizedBox(height: 12), action!],
          ],
        ),
      ),
    );
  }
}
