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
        color: dark ? null : context.cardColor,
        gradient: dark
            ? const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFF16302A), Color(0xFF0D1B16)])
            : null,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: dark ? const Color(0x47D4A94C) : const Color(0x33D4A94C)),
        boxShadow: dark
            ? const [BoxShadow(color: Color(0x66000000), blurRadius: 18, offset: Offset(0, 8))]
            : const [BoxShadow(color: Color(0x1A0B4D3F), blurRadius: 22, offset: Offset(0, 8))],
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
            Container(
              width: 4,
              height: 18,
              margin: const EdgeInsets.only(right: 8),
              decoration: BoxDecoration(gradient: Brand.goldGradient, borderRadius: BorderRadius.circular(4)),
            ),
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
        border: Border.all(color: Brand.gold.withAlpha(gold ? 140 : 70)),
      ),
      child: Icon(icon, size: size * 0.5, color: gold ? Brand.goldDeep : context.accent),
    );
  }
}

/// আয়াত/সূরা নম্বরের আট-কোণা তারার ব্যাজ
class AyahBadge extends StatelessWidget {
  const AyahBadge(this.text, {super.key, this.size = 40});
  final String text;
  final double size;
  @override
  Widget build(BuildContext context) => SizedBox(
        width: size,
        height: size,
        child: CustomPaint(
          painter: _StarBadgePainter(),
          child: Center(
            child: Text(text, style: TextStyle(fontSize: size * 0.34, fontWeight: FontWeight.w800, color: context.isDark ? Brand.gold : Brand.goldDeep)),
          ),
        ),
      );
}

class _StarBadgePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width / 2 - 1;
    final path = Path();
    for (var i = 0; i < 16; i++) {
      final a = (math.pi / 8) * i - math.pi / 2;
      final rad = i.isEven ? r : r * 0.80;
      final pt = Offset(c.dx + rad * math.cos(a), c.dy + rad * math.sin(a));
      i == 0 ? path.moveTo(pt.dx, pt.dy) : path.lineTo(pt.dx, pt.dy);
    }
    path.close();
    canvas.drawPath(path, Paint()..color = Brand.gold.withAlpha(34));
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..shader = Brand.goldGradient.createShader(Offset.zero & size),
    );
  }

  @override
  bool shouldRepaint(covariant _StarBadgePainter old) => false;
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
