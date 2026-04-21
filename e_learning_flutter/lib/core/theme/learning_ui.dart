import 'package:flutter/material.dart';

class LearningPalette {
  static const Color blue = Color(0xFF4255FF);
  static const Color dark = Color(0xFF2E3856);
  static const Color gray = Color(0xFF939BB4);
  static const Color background = Color(0xFFF6F7FB);
  static const Color border = Color(0xFFECEEF5);
  static const Color yellow = Color(0xFFFFCD1F);
  static const Color gold = Color(0xFFC8970A);
  static const Color success = Color(0xFF1DB954);
  static const Color danger = Color(0xFFFF6B6B);
  static const Color cyan = Color(0xFF26C6DA);
  static const Color muted = Color(0xFFECECF0);
  static const Color mutedForeground = Color(0xFF717182);
  static const Color accent = Color(0xFFE9EBEF);
}

double normalizeProgress(num value) {
  final raw = value.toDouble();
  if (raw <= 0) {
    return 0;
  }
  if (raw > 1) {
    return (raw / 100).clamp(0.0, 1.0);
  }
  return raw.clamp(0.0, 1.0);
}

int progressPercent(num value) => (normalizeProgress(value) * 100).round();

String initialsFor(String value) {
  final parts = value
      .trim()
      .split(RegExp(r'\s+'))
      .where((part) => part.isNotEmpty);
  final safeParts = parts.toList();
  if (safeParts.isEmpty) {
    return 'U';
  }
  if (safeParts.length == 1) {
    return safeParts.first.characters.first.toUpperCase();
  }
  return '${safeParts.first.characters.first}${safeParts.last.characters.first}'
      .toUpperCase();
}

class LearningDecorations {
  static const List<BoxShadow> softShadow = [
    BoxShadow(
      color: Color.fromRGBO(46, 56, 86, 0.06),
      blurRadius: 16,
      offset: Offset(0, 6),
    ),
  ];

  static BoxDecoration card({
    Color color = Colors.white,
    double radius = 24,
    bool showShadow = false,
    Color? borderColor,
  }) {
    return BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(radius),
      border: borderColor == null ? null : Border.all(color: borderColor),
      boxShadow: showShadow ? softShadow : null,
    );
  }
}

class LearningUi {
  static Widget sectionHeader({
    required String title,
    String? actionLabel,
    VoidCallback? onAction,
  }) {
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w900,
              color: LearningPalette.dark,
            ),
          ),
        ),
        if (actionLabel != null && onAction != null)
          TextButton(
            onPressed: onAction,
            style: TextButton.styleFrom(
              foregroundColor: LearningPalette.blue,
              padding: EdgeInsets.zero,
              minimumSize: const Size(0, 0),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: Text(
              actionLabel,
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
          ),
      ],
    );
  }

  static Widget pill({
    required String text,
    required Color background,
    required Color foreground,
    IconData? icon,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 12, color: foreground),
            const SizedBox(width: 4),
          ],
          Text(
            text,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: foreground,
            ),
          ),
        ],
      ),
    );
  }

  static Widget progressBar({
    required double value,
    required Color color,
    double height = 8,
    Color trackColor = LearningPalette.border,
  }) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(999),
      child: LinearProgressIndicator(
        minHeight: height,
        value: value.clamp(0.0, 1.0),
        backgroundColor: trackColor,
        valueColor: AlwaysStoppedAnimation<Color>(color),
      ),
    );
  }
}
