import 'package:flutter/material.dart';

enum LifeCategory {
  physical('Physical Health', Icons.favorite_outline_rounded),
  mental('Mental Wellness', Icons.spa_outlined),
  digital('Digital Discipline', Icons.phone_android_rounded),
  productivity('Career and Productivity', Icons.work_outline_rounded),
  finance('Financial Wellness', Icons.account_balance_wallet_outlined),
  relationships('Relationships and Happiness', Icons.people_outline_rounded),
  development('Personal Development', Icons.auto_stories_outlined);

  const LifeCategory(this.label, this.icon);

  final String label;
  final IconData icon;
}
