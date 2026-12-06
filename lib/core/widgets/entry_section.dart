import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_dimensions.dart';
import 'app_card.dart';

/// Text-first reading layout for a journal or thought reflection.
class EntrySection extends StatelessWidget {
  const EntrySection({
    super.key,
    required this.title,
    required this.body,
    this.highlight = false,
  });

  final String title;
  final String body;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final section = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text(
            title,
            style: text.titleSmall?.copyWith(
              color: context.mindspaceColors.primary,
            ),
          ),
        ),
        const SizedBox(height: AppDimensions.xs),
        SelectableText(body, style: text.bodyLarge),
      ],
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: AppDimensions.xxl),
      child: highlight
          ? AppCard(variant: AppCardVariant.accent, child: section)
          : section,
    );
  }
}
