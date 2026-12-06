import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_dimensions.dart';
import 'app_button.dart';

/// Top app bar with optional circular back button and actions.
class MindspaceAppBar extends StatelessWidget implements PreferredSizeWidget {
  const MindspaceAppBar({
    super.key,
    required this.title,
    this.actions,
    this.showBack = true,
    this.bottom,
  });

  final String title;
  final List<Widget>? actions;
  final bool showBack;
  final PreferredSizeWidget? bottom;

  @override
  Size get preferredSize =>
      Size.fromHeight(kToolbarHeight + (bottom?.preferredSize.height ?? 0));

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.mindspaceColors;
    final canPop = Navigator.of(context).canPop();

    return AppBar(
      automaticallyImplyLeading: false,
      backgroundColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      leadingWidth: (showBack && canPop) ? 64 : null,
      leading: (showBack && canPop)
          ? Padding(
              padding: const EdgeInsets.only(left: AppDimensions.lg),
              child: Center(
                child: AppCircleIconButton(
                  icon: Icons.arrow_back_rounded,
                  size: 40,
                  iconSize: 18,
                  onTap: () => Navigator.of(context).maybePop(),
                  tooltip: 'Back',
                ),
              ),
            )
          : null,
      title: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: AlignmentDirectional.centerStart,
        child: Text(
          title,
          style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w700,
            color: colors.textPrimary,
          ),
        ),
      ),
      actions: actions != null
          ? [...actions!, const SizedBox(width: AppDimensions.sm)]
          : null,
      bottom: bottom,
    );
  }
}
