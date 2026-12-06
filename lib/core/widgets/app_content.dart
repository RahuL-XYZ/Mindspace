import 'package:flutter/material.dart';

import '../theme/app_dimensions.dart';

/// Keeps standalone screens inside safe insets and a readable tablet width.
class AppContent extends StatelessWidget {
  const AppContent({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: AppDimensions.contentMaxWidth,
          ),
          child: SizedBox(width: double.infinity, child: child),
        ),
      ),
    );
  }
}
