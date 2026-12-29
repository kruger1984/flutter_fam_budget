import 'package:flutter/material.dart';

/// A form field that opens a picker. Shows the chosen value with its badge, so it is recognized without reading.
class PickerField extends StatelessWidget {
  const PickerField({
    super.key,
    required this.label,
    required this.placeholder,
    required this.onTap,
    this.badge,
    this.title,
    this.details,
    this.helper,
    this.validator,
  });

  static const badgeSize = 32.0;

  final String label;

  /// Shown while nothing is chosen.
  final String placeholder;
  final Widget? badge;
  final String? title;
  final String? details;
  final String? helper;

  /// The value lives in the parent, so the validator reads it from there.
  final String? Function()? validator;

  /// Returns true when the value has changed. Without it the field is disabled.
  final Future<bool> Function()? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final secondaryStyle = theme.textTheme.bodyMedium?.copyWith(color: colors.onSurfaceVariant);

    return FormField<void>(
      validator: (_) => validator?.call(),
      builder: (field) => MergeSemantics(
        child: Semantics(
          button: true,
          child: InkWell(
            borderRadius: BorderRadius.circular(4),
            onTap: onTap == null
                ? null
                : () async {
                    if (await onTap!() && field.mounted) field.didChange(null);
                  },
            child: InputDecorator(
              decoration: InputDecoration(
                labelText: label,
                helperText: helper,
                helperMaxLines: 3,
                errorText: field.errorText,
                errorMaxLines: 3,
                enabled: onTap != null,
                border: const OutlineInputBorder(),
                floatingLabelBehavior: FloatingLabelBehavior.always,
                contentPadding: const EdgeInsets.all(12),
              ),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: badgeSize),
                child: Row(
                  children: [
                    if (title != null && badge != null) ...[badge!, const SizedBox(width: 12)],
                    Expanded(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title ?? placeholder,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodyLarge?.copyWith(color: title == null ? colors.onSurfaceVariant : null),
                          ),
                          if (title != null && details != null)
                            Text(details!, maxLines: 2, overflow: TextOverflow.ellipsis, style: secondaryStyle),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Icon(Icons.arrow_drop_down, color: colors.onSurfaceVariant),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Takes the place of a field that cannot be filled in yet: says why and offers the next step.
class FieldNotice extends StatelessWidget {
  const FieldNotice({super.key, required this.label, required this.message, this.actionLabel, this.onAction, this.isLoading = false});

  final String label;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return InputDecorator(
      decoration: InputDecoration(
        labelText: label,
        border: const OutlineInputBorder(),
        floatingLabelBehavior: FloatingLabelBehavior.always,
        contentPadding: const EdgeInsets.all(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(message, style: theme.textTheme.bodyLarge?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
          if (isLoading) const Padding(padding: EdgeInsets.only(top: 8), child: LinearProgressIndicator()),
          if (actionLabel != null)
            TextButton(
              onPressed: onAction,
              style: TextButton.styleFrom(padding: EdgeInsets.zero, minimumSize: const Size(48, 48)),
              child: Text(actionLabel!),
            ),
        ],
      ),
    );
  }
}
