import 'package:flutter/material.dart';

import '../theme/app_dimensions.dart';

class SectionHeader extends StatelessWidget {
  const SectionHeader({
    super.key,
    required this.title,
    this.actionLabel,
    this.onAction,
    this.showArrowIcon = false,
  });

  final String title;
  final String? actionLabel;
  final VoidCallback? onAction;
  final bool showArrowIcon;

  @override
  Widget build(BuildContext context) {
    final titleWidget = Semantics(
      header: true,
      child: Text(title, style: Theme.of(context).textTheme.titleLarge),
    );
    final action = onAction;
    final label = actionLabel;
    final Widget? trailing;
    if (action != null && showArrowIcon) {
      trailing = IconButton(
        tooltip: label ?? 'More actions',
        onPressed: action,
        icon: const Icon(
          Icons.arrow_forward_rounded,
          size: AppDimensions.iconSm,
        ),
      );
    } else if (action != null && label != null) {
      trailing = TextButton(
        onPressed: action,
        child: Text(label, textAlign: TextAlign.center),
      );
    } else {
      trailing = null;
    }

    final actionWidget = trailing;
    return Padding(
      padding: EdgeInsets.only(
        bottom: actionWidget == null ? AppDimensions.md : AppDimensions.xs,
      ),
      child: actionWidget == null
          ? titleWidget
          : LayoutBuilder(
              builder: (context, constraints) {
                final scaledSize = MediaQuery.textScalerOf(context).scale(14);
                if (label != null &&
                    !showArrowIcon &&
                    constraints.maxWidth < scaledSize * 17) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [titleWidget, actionWidget],
                  );
                }
                return Row(
                  children: [
                    Expanded(child: titleWidget),
                    const SizedBox(width: AppDimensions.sm),
                    ConstrainedBox(
                      constraints: BoxConstraints(
                        maxWidth: constraints.maxWidth * 0.48,
                      ),
                      child: actionWidget,
                    ),
                  ],
                );
              },
            ),
    );
  }
}
