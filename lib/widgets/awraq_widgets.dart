import 'package:flutter/material.dart';

class AwraqColors {
  static const primary = Color(0xFF0B6B4F);
  static const background = Color(0xFFF7F8F7);
  static const text = Color(0xFF202B26);
  static const muted = Color(0xFF78847E);
  static const border = Color(0xFFE9EEEB);
}

class AwraqIcon {
  static IconData fromName(String name) {
    switch (name) {
      case 'lightbulb':
        return Icons.lightbulb_outline_rounded;
      case 'check_circle':
        return Icons.task_alt_rounded;
      case 'book':
        return Icons.menu_book_rounded;
      case 'folder':
        return Icons.folder_outlined;
      case 'work':
        return Icons.work_outline_rounded;
      case 'school':
        return Icons.school_outlined;
      case 'calendar':
        return Icons.calendar_month_rounded;
      case 'star':
        return Icons.star_outline_rounded;
      case 'favorite':
        return Icons.favorite_outline_rounded;
      default:
        return Icons.folder_outlined;
    }
  }
}

class AwraqColor {
  static Color fromHex(String value) {
    try {
      final hex = value.replaceAll('#', '');
      return Color(int.parse('FF$hex', radix: 16));
    } catch (_) {
      return AwraqColors.primary;
    }
  }
}

class AwraqEmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;

  const AwraqEmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 76,
              height: 76,
              decoration: BoxDecoration(
                color: AwraqColors.primary.withValues(alpha: 0.08),
                shape: BoxShape.circle,
              ),
              child: Icon(
                icon,
                size: 35,
                color: AwraqColors.primary,
              ),
            ),
            const SizedBox(height: 20),
            Text(
              title,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: AwraqColors.text,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 13,
                color: AwraqColors.muted,
                height: 1.7,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
