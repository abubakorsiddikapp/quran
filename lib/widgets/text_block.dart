import 'package:flutter/material.dart';
import '../core/theme.dart';

/// আয়াতের নিচে আলাদা রঙের লেবেলসহ লেখার ব্লক (উচ্চারণ / অনুবাদ)।
class TextBlock extends StatelessWidget {
  const TextBlock({required this.label, required this.icon, required this.accent, required this.text, this.italic = false, this.fontSize = 16});
  final String label, text;
  final IconData icon;
  final Color accent;
  final bool italic;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    final dark = context.isDark;
    return SizedBox(
      width: double.infinity,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(width: 4, color: accent),
              Expanded(
                child: Container(
                  padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.centerLeft,
                      end: Alignment.centerRight,
                      colors: [accent.withAlpha(dark ? 34 : 30), accent.withAlpha(dark ? 12 : 10)],
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(children: [
                        Icon(icon, size: 14, color: accent),
                        const SizedBox(width: 6),
                        Text(label, style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, letterSpacing: .6, color: accent)),
                      ]),
                      const SizedBox(height: 5),
                      Text(
                        text,
                        style: TextStyle(
                          fontSize: fontSize,
                          height: 1.75,
                          fontStyle: italic ? FontStyle.italic : FontStyle.normal,
                          fontWeight: italic ? FontWeight.w600 : FontWeight.w500,
                          color: italic ? accent : null,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
