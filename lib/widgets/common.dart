import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../core/theme.dart';

/// আট-কোণা তারার জ্যামিতিক নকশা — হিরো কার্ডের ব্যাকগ্রাউন্ডে।
class PatternPainter extends CustomPainter {
  PatternPainter({this.color = Colors.white, this.opacity = 0.07});
  final Color color;
  final double opacity;

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = color.withAlpha((opacity * 255).round())
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    const cell = 58.0;
    for (double y = 0; y < size.height + cell; y += cell) {
      for (double x = 0; x < size.width + cell; x += cell) {
        _star(canvas, Offset(x, y), cell * 0.40, p);
        canvas.drawCircle(Offset(x + cell / 2, y + cell / 2), cell * 0.12, p);
      }
    }
  }

  void _star(Canvas c, Offset o, double r, Paint p) {
    for (var k = 0; k < 2; k++) {
      final path = Path();
      for (var i = 0; i < 4; i++) {
        final a = (math.pi / 2) * i + k * (math.pi / 4) + math.pi / 4;
        final pt = Offset(o.dx + r * math.cos(a), o.dy + r * math.sin(a));
        i == 0 ? path.moveTo(pt.dx, pt.dy) : path.lineTo(pt.dx, pt.dy);
      }
      path.close();
      c.drawPath(path, p);
    }
  }

  @override
  bool shouldRepaint(covariant PatternPainter old) => false;
}

/// সাদা/ডার্ক কার্ড — নরম ছায়া ও পাতলা বর্ডারসহ।
class SoftCard extends StatelessWidget {
  const SoftCard({super.key, required this.child, this.padding = const EdgeInsets.all(16), this.onTap, this.margin, this.accentLeft = false});
  final Widget child;
  final EdgeInsets padding;
  final EdgeInsets? margin;
  final VoidCallback? onTap;
  final bool accentLeft;

  @override
  Widget build(BuildContext context) {
    final dark = context.isDark;
    return Container(
      margin: margin,
      decoration: BoxDecoration(
        color: context.cardColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: dark ? Colors.white10 : const Color(0x14000000)),
        boxShadow: dark
            ? null
            : const [BoxShadow(color: Color(0x0F0B4D3F), blurRadius: 18, offset: Offset(0, 6))],
      ),
      clipBehavior: Clip.antiAlias,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          child: Container(
            decoration: accentLeft
                ? const BoxDecoration(border: Border(left: BorderSide(color: Brand.gold, width: 4)))
                : null,
            padding: padding,
            child: child,
          ),
        ),
      ),
    );
  }
}

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key, this.trailing});
  final String text;
  final Widget? trailing;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(4, 20, 4, 10),
        child: Row(
          children: [
            Expanded(
              child: Text(text, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
            ),
            if (trailing != null) trailing!,
          ],
        ),
      );
}

class IconBadge extends StatelessWidget {
  const IconBadge(this.icon, {super.key, this.size = 46, this.gold = false});
  final IconData icon;
  final double size;
  final bool gold;
  @override
  Widget build(BuildContext context) {
    final dark = context.isDark;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: gold
            ? Brand.gold.withAlpha(45)
            : (dark ? Colors.white10 : Brand.emerald.withAlpha(22)),
      ),
      child: Icon(icon, size: size * 0.5, color: gold ? Brand.goldDeep : context.accent),
    );
  }
}

/// আয়াত নম্বরের অষ্টভুজ ব্যাজ
class AyahBadge extends StatelessWidget {
  const AyahBadge(this.text, {super.key, this.size = 38});
  final String text;
  final double size;
  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: Brand.gold.withAlpha(40),
          borderRadius: BorderRadius.circular(size * 0.3),
          border: Border.all(color: Brand.gold.withAlpha(120)),
        ),
        child: Text(text, style: TextStyle(fontSize: size * 0.36, fontWeight: FontWeight.w800, color: Brand.goldDeep)),
      );
}

class EmptyState extends StatelessWidget {
  const EmptyState(this.icon, this.text, {super.key});
  final IconData icon;
  final String text;
  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 56, color: context.softText),
              const SizedBox(height: 12),
              Text(text, textAlign: TextAlign.center, style: TextStyle(color: context.softText, height: 1.5)),
            ],
          ),
        ),
      );
}
