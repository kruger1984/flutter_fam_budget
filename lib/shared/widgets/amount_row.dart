import 'package:flutter/material.dart';

/// An icon, a name with details and an amount. The amount moves under the name when they do not fit side by side.
class AmountRow extends StatelessWidget {
  const AmountRow({
    super.key,
    required this.icon,
    this.iconLabel,
    required this.title,
    required this.details,
    required this.amount,
    required this.amountStyle,
    this.time,
    this.borderRadius,
    this.onTap,
  });

  /// Where the text starts: the side padding, the icon and the gap after it.
  static const textInset = _sidePadding + _iconSize + _iconGap;

  static const _sidePadding = 16.0;
  static const _iconSize = 24.0;
  static const _iconGap = 16.0;
  static const _amountGap = 12.0;

  final IconData icon;

  /// Read by a screen reader when the icon says something that the text does not.
  final String? iconLabel;
  final String title;
  final String details;
  final String amount;
  final TextStyle? amountStyle;
  final String? time;
  final BorderRadius? borderRadius;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final secondaryStyle = theme.textTheme.bodyMedium?.copyWith(color: colors.onSurfaceVariant);
    final amountText = Text(
      amount,
      style: amountStyle?.copyWith(fontWeight: FontWeight.w600, fontFeatures: const [FontFeature.tabularFigures()]),
    );

    return InkWell(
      onTap: onTap,
      borderRadius: borderRadius,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: _sidePadding, vertical: 8),
        child: Row(
          children: [
            Icon(icon, size: _iconSize, color: colors.onSurfaceVariant, semanticLabel: iconLabel),
            const SizedBox(width: _iconGap),
            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final isStacked = !_fitsOnOneLine(context, amountText, constraints.maxWidth);
                  final description = Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: theme.textTheme.bodyLarge),
                      Text(
                        [details, if (isStacked) ?time].where((text) => text.isNotEmpty).join(' · '),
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
