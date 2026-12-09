// Kept for Flutter 3.24.5 support. Switch to material_ui when everyone is on 3.47+.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:urfunfarming_mobile/theme.dart';
import 'package:urfunfarming_mobile/widgets/app_button.dart';
import 'package:urfunfarming_mobile/widgets/form_section.dart';

class GardensFormLayout extends StatelessWidget {
  const GardensFormLayout({
    super.key,
    required this.backLabel,
    required this.title,
    required this.subtitle,
    required this.submitLabel,
    required this.saving,
    required this.onSave,
    required this.fields,
    this.errorMessage,
  });

  final String backLabel;
  final String title;
  final String subtitle;
  final String submitLabel;
  final bool saving;
  final VoidCallback onSave;
  final List<Widget> fields;
  final String? errorMessage;

  @override
  Widget build(BuildContext context) {
    void cancel() => Navigator.of(context).maybePop(false);
    final message = errorMessage;
    return PopScope(
      canPop: !saving,
      child: Scaffold(
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 820),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final wide = constraints.maxWidth >= 640;
                  final inset = wide ? 40.0 : 20.0;
                  return ListView(
                    padding: EdgeInsets.fromLTRB(inset, 12, inset, 24),
                    children: [
                      Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: TextButton.icon(
                          onPressed: saving ? null : cancel,
                          style: TextButton.styleFrom(
                            foregroundColor: AppColors.forest,
                            padding: EdgeInsets.zero,
                            minimumSize: const Size(0, 44),
                          ),
                          icon: const Icon(Icons.arrow_back, size: 18),
                          label: Text(backLabel),
                        ),
                      ),
                      Semantics(
                        header: true,
                        child: Text(title,
                            style:
                                AppText.h1.copyWith(fontSize: wide ? 44 : 32)),
                      ),
                      const SizedBox(height: 10),
                      Text(subtitle,
                          style: AppText.body.copyWith(color: AppColors.muted)),
                      const SizedBox(height: 28),
                      FormSection(
                        children: [
                          ...fields,
                          if (message != null)
                            Semantics(
                              liveRegion: true,
                              child: Text(message,
                                  style: AppText.small
                                      .copyWith(color: AppColors.danger)),
                            ),
                          Wrap(
                            spacing: 12,
                            runSpacing: 8,
                            children: [
                              AppButton(
                                label: saving ? 'Saving…' : submitLabel,
                                onPressed: saving ? null : onSave,
                              ),
                              AppButton(
                                label: 'Cancel',
                                onPressed: saving ? null : cancel,
                                style: AppButtonStyle.outline,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class GardensFormCheckbox extends StatelessWidget {
  const GardensFormCheckbox({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final bool value;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    final change = onChanged;
    return Material(
      type: MaterialType.transparency,
      child: CheckboxListTile(
        value: value,
        onChanged:
            change == null ? null : (checked) => change(checked ?? false),
        controlAffinity: ListTileControlAffinity.leading,
        contentPadding: EdgeInsets.zero,
        title: Text(label, style: AppText.label),
      ),
    );
  }
}

String? gardensFieldLengthError(String value, int limit,
    {String? requiredMessage}) {
  if (value.isEmpty) return requiredMessage;
  if (value.runes.length > limit) return 'Use at most $limit characters.';
  return null;
}
