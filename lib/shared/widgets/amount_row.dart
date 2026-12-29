import 'package:family_budget/shared/widgets/tone_badge.dart';
import 'package:flutter/material.dart';

/// A badge, a name with details and an amount. The amount moves under the name when they do not fit side by side.
class AmountRow extends StatelessWidget {
  const AmountRow({
    super.key,
    required this.badge,
    this.badgeLabel,
    required this.title,
    required this.details,
    required this.amount,
    required this.amountStyle,
    this.time,
    this.name,
    this.nameColor,
    this.color,
    this.secondaryColor,
    this.borderRadius,
    this.onTap,
  });

  /// Where the text starts: the side padding, the badge and the gap after it.
  static const textInset = _sidePadding + ToneBadge.defaultSize + _badgeGap;

  static const _sidePadding = 16.0;
  static const _badgeGap = 12.0;
  static const _amountGap = 12.0;

  final Widget badge;

  /// Read by a screen reader when the row says something only with a sign or a color.
  final String? badgeLabel;
  final String title;
  final String details;
  final String amount;
  final TextStyle? amountStyle;
  final String? time;

  /// Who made the record. Comes before the details in its own color.
  final String? name;
  final Color? nameColor;

  /// Text colors for a surface other than the default one.
  final Color? color;
  final Color? secondaryColor;
  final BorderRadius? borderRadius;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final secondaryStyle = theme.textTheme.bodyMedium?.copyWith(color: secondaryColor ?? colors.onSurfaceVariant);
    final amountText = Text(
      amount,
      style: amountStyle?.copyWith(color: color ?? amountStyle?.color, fontWeight: FontWeight.w600, fontFeatures: const [FontFeature.tabularFigures()]),
    );

    return InkWell(
      onTap: onTap,
      borderRadius: borderRadius,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: _sidePadding, vertical: 8),
        child: Row(
          children: [
            Semantics(label: badgeLabel, child: badge),
            const SizedBox(width: _badgeGap),
            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final isStacked = !_fitsOnOneLine(context, amountText, constraints.maxWidth);
                  final rest = [details, if (isStacked) ?time].where((text) => text.isNotEmpty).join(' · ');
                  final description = Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: theme.textTheme.bodyLarge?.copyWith(color: color)),
                      Text.rich(
                        TextSpan(
                          children: [
                            if (name != null) TextSpan(text: name, style: TextStyle(color: nameColor, fontWeight: FontWeight.w500)),
                            if (name != null && rest.isNotEmpty) const TextSpan(text: ' · '),
                            TextSpan(text: rest),
                          ],
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: secondaryStyle,
                      ),
                    ],
                  );

                  if (isStacked) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [description, const SizedBox(height: 4), amountText],
                    );
                  }
                  return Row(
                    children: [
                      Expanded(child: description),
                      const SizedBox(width: _amountGap),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [amountText, if (time != null) Text(time!, style: secondaryStyle)],
                      ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  bool _fitsOnOneLine(BuildContext context, Text amountText, double maxWidth) {
    final textScaler = MediaQuery.textScalerOf(context);
    final painter = TextPainter(
      text: TextSpan(text: amountText.data, style: amountText.style),
      textDirection: Directionality.of(context),
      textScaler: textScaler,
      maxLines: 1,
    )..layout();
    final amountWidth = painter.width;
    painter.dispose();

    // The name needs room for about a dozen letters to stay recognizable.
    return maxWidth - amountWidth - _amountGap >= textScaler.scale(16) * 7;
  }
}
