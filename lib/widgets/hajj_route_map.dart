import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import '../core/bn.dart';
import '../core/theme.dart';

/// হজ্বের যাত্রাপথের ধাপ (মক্কা → মিনা → আরাফাত → মুযদালিফা → মিনা → মক্কা)।
class HajjPlace {
  const HajjPlace(this.name, this.sub, this.emoji, this.text, this.x, this.y);
  final String name, sub, emoji, text;
  final double x, y;
}

class HajjLeg {
  const HajjLeg(this.from, this.to, this.no, this.mapLabel, this.day, this.text, this.cx, this.cy, this.top);
  final int from, to, no;
  final String mapLabel, day, text;
  final double cx, cy;
  final bool top;
}

const kHajjPlaces = <HajjPlace>[
  HajjPlace('মক্কা', 'শুরু ও শেষ', '🕋', 'হজ্বের শুরু ও শেষ। ওমরাহ, তাওয়াফে ইফাযা ও বিদায়ী তাওয়াফ মক্কায় হয়।', 0.12, 0.42),
  HajjPlace('মিনা', '৮ ও ১০–১২', '⛺', '৮ জিলহজ্ব মিনায় যান, আবার ১০–১২ জিলহজ্ব মিনায় থাকেন। এখানেই তিন জামারায় কংকর নিক্ষেপ।', 0.37, 0.42),
  HajjPlace('মুযদালিফা', '৯-এর রাত', '🌙', '৯ জিলহজ্ব রাতে মাগরিব-এশা একসাথে পড়া, খোলা আকাশের নিচে রাত্রিযাপন ও কংকর সংগ্রহ।', 0.63, 0.42),
  HajjPlace('আরাফাত', '৯ জিলহজ্ব', '⛰️', 'হজ্বের প্রধান রুকন — উকূফে আরাফা। সূর্যাস্ত পর্যন্ত দোয়া, যিকির ও তালবিয়া।', 0.88, 0.42),
];

const kHajjLegs = <HajjLeg>[
  HajjLeg(0, 1, 1, '৮ জিলহজ্ব সকালে', '৮ জিলহজ্ব (সকাল)', 'ইহরাম অবস্থায় সকালে মিনায় গমন — জোহর থেকে ফজর পর্যন্ত ৫ ওয়াক্ত নামাজ ও রাত্রিযাপন (তারবিয়ার দিন)।', 0.245, 0.04, true),
  HajjLeg(1, 3, 2, '৯ ফজরের পর', '৯ জিলহজ্ব (সকাল)', 'ফজরের পর আরাফাতের উদ্দেশে রওনা — সূর্যাস্ত পর্যন্ত উকূফে আরাফা: হজ্বের প্রধান রুকন, দোয়া ও তালবিয়া।', 0.625, -0.12, true),
  HajjLeg(3, 2, 3, '৯ সূর্যাস্তের পর', '৯ জিলহজ্ব (সূর্যাস্তের পর)', 'সূর্যাস্তের পর আরাফাত ছেড়ে মুযদালিফায় যান — মাগরিব-এশা একসাথে পড়া, রাত্রিযাপন ও কংকর সংগ্রহ।', 0.755, 0.95, false),
  HajjLeg(2, 1, 4, '১০ ফজরের পর', '১০ জিলহজ্ব (ঈদের দিন)', 'ফজরের পর মুযদালিফায় উকূফ করে মিনায় ফেরা — বড় জামারায় কংকর, কুরবানী ও মাথা মুণ্ডন।', 0.5, 0.95, false),
  HajjLeg(1, 0, 5, 'বিদায়ী তাওয়াফ', '১২/১৩ জিলহজ্ব', 'মিনার কাজ শেষে মক্কায় ফিরে বিদায়ী তাওয়াফ — মক্কা ছাড়ার আগে শেষ কাজ। (তাওয়াফে ইফাযা ১০–১২ তারিখের মধ্যে করতে হয়।)', 0.245, 1.0, false),
];

class _Geo {
  _Geo(this.size) {
    r = math.min(26.0, size.width * 0.075);
    for (final p in kHajjPlaces) {
      nodes.add(Offset(p.x * size.width, p.y * size.height));
    }
    for (final l in kHajjLegs) {
      final a = nodes[l.from], b = nodes[l.to];
      final c = Offset(l.cx * size.width, l.cy * size.height);
      final path = Path()
        ..moveTo(a.dx, a.dy)
        ..quadraticBezierTo(c.dx, c.dy, b.dx, b.dy);
      paths.add(path);
      final m = path.computeMetrics().first;
      metrics.add(m);
      badges.add(m.getTangentForOffset(m.length * 0.5)!.position);
    }
  }
  final Size size;
  late final double r;
  final nodes = <Offset>[];
  final paths = <Path>[];
  final metrics = <ui.PathMetric>[];
  final badges = <Offset>[];

  /// ০–৩ = জায়গা, ৪–৮ = ধাপ ১–৫
  int hit(Offset p) {
    for (var i = 0; i < nodes.length; i++) {
      if ((nodes[i] - p).distance <= r + 12) return i;
    }
    for (var i = 0; i < badges.length; i++) {
      if ((badges[i] - p).distance <= 22) return 4 + i;
    }
    return -1;
  }
}

final _stars = () {
  final rnd = math.Random(11);
  return List.generate(46, (_) => [rnd.nextDouble(), rnd.nextDouble(), rnd.nextDouble(), 0.6 + rnd.nextDouble() * 1.4]);
}();

class HajjRouteMap extends StatefulWidget {
  const HajjRouteMap({super.key});
  @override
  State<HajjRouteMap> createState() => _HajjRouteMapState();
}

class _HajjRouteMapState extends State<HajjRouteMap> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(seconds: 9))..repeat();
  int _sel = -1;

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  Widget _info() {
    if (_sel < 0) {
      return Container(
        key: const ValueKey('hint'),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
        decoration: BoxDecoration(borderRadius: BorderRadius.circular(30), border: Border.all(color: Brand.gold.withAlpha(120)), color: Brand.gold.withAlpha(22)),
        child: const Text('👆 মানচিত্রের পয়েন্টে ট্যাপ করুন বিস্তারিত জানতে', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
      );
    }
    final String title, text, tag;
    if (_sel < 4) {
      final p = kHajjPlaces[_sel];
      title = '${p.emoji}  ${p.name}';
      text = p.text;
      tag = p.sub;
    } else {
      final l = kHajjLegs[_sel - 4];
      title = 'ধাপ ${bn(l.no)}: ${kHajjPlaces[l.from].name} → ${kHajjPlaces[l.to].name}';
      text = l.text;
      tag = l.day;
    }
    return Container(
      key: ValueKey(_sel),
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(borderRadius: BorderRadius.circular(18), color: Brand.gold.withAlpha(24), border: Border.all(color: Brand.gold.withAlpha(140))),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(child: Text(title, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15.5))),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
            decoration: BoxDecoration(borderRadius: BorderRadius.circular(20), color: Brand.gold.withAlpha(50)),
            child: Text(tag, style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700)),
          ),
        ]),
        const SizedBox(height: 6),
        Text(text, style: TextStyle(height: 1.5, fontSize: 13.5, color: context.softText)),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(children: [
      SizedBox(
        height: 270,
        child: LayoutBuilder(builder: (context, c) {
          final geo = _Geo(Size(c.maxWidth, 270));
          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapUp: (d) {
              final h = geo.hit(d.localPosition);
              setState(() => _sel = h == _sel ? -1 : h);
            },
            child: AnimatedBuilder(
              animation: _c,
              builder: (context, _) => CustomPaint(size: Size(c.maxWidth, 270), painter: _MapPainter(geo, _c.value, _sel)),
            ),
          );
        }),
      ),
      const SizedBox(height: 8),
      AnimatedSwitcher(
        duration: const Duration(milliseconds: 280),
        transitionBuilder: (w, a) => FadeTransition(opacity: a, child: SizeTransition(sizeFactor: a, axisAlignment: -1, child: w)),
        child: _info(),
      ),
    ]);
  }
}

class _MapPainter extends CustomPainter {
  _MapPainter(this.g, this.t, this.sel);
  final _Geo g;
  final double t;
  final int sel;

  static const teal = Color(0xFF2EC4A6);
  static const orange = Color(0xFFFF9A4D);

  void _text(Canvas canvas, String s, Offset center, {double size = 12, Color color = Colors.white, FontWeight w = FontWeight.w700}) {
    final tp = TextPainter(text: TextSpan(text: s, style: TextStyle(fontSize: size, color: color, fontWeight: w)), textDirection: TextDirection.ltr, textAlign: TextAlign.center)..layout();
    tp.paint(canvas, center - Offset(tp.width / 2, tp.height / 2));
  }

  @override
  void paint(Canvas canvas, Size size) {
    // তারা
    for (final s in _stars) {
      final a = 0.2 + 0.7 * (0.5 + 0.5 * math.sin(2 * math.pi * (t * 3 + s[2])));
      canvas.drawCircle(Offset(s[0] * size.width, s[1] * size.height), s[3], Paint()..color = Colors.white.withAlpha(((a * 0.55) * 255).round()));
    }

    // পথ
    for (var i = 0; i < g.paths.length; i++) {
      final l = kHajjLegs[i];
      final on = sel == 4 + i;
      final col = on ? Brand.gold : teal.withAlpha(((0.75) * 255).round());
      final m = g.metrics[i];
      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = on ? 3 : 2
        ..strokeCap = StrokeCap.round
        ..color = col;
      final off = (t * 65) % 13;
      for (double s = -13 + off; s < m.length; s += 13) {
        final a = math.max(0.0, s), b = math.min<double>(m.length, s + 7);
        if (b > a) canvas.drawPath(m.extractPath(a, b), paint);
      }
      // তীর
      final tg = m.getTangentForOffset(m.length * 0.66)!;
      final ang = math.atan2(tg.vector.dy, tg.vector.dx);
      canvas.save();
      canvas.translate(tg.position.dx, tg.position.dy);
      canvas.rotate(ang);
      canvas.drawPath(Path()..moveTo(8, 0)..lineTo(-6, -6.5)..lineTo(-6, 6.5)..close(), Paint()..color = on ? Brand.gold : orange);
      canvas.restore();
      // ব্যাজ + লেবেল
      final bp = g.badges[i];
      if (on) canvas.drawCircle(bp, 17 + 3 * math.sin(t * 2 * math.pi * 4), Paint()..color = Brand.gold.withAlpha(((0.25) * 255).round()));
      canvas.drawCircle(bp, 11, Paint()..color = Brand.gold);
      _text(canvas, bn(l.no), bp, size: 12, color: Brand.night, w: FontWeight.w900);
      _text(canvas, l.mapLabel, bp + Offset(0, l.top ? -24 : 25), size: 11.5, color: on ? Brand.gold : orange);
    }

    // চলমান আলোকবিন্দু (পুরো যাত্রা)
    final total = g.metrics.fold<double>(0, (a, m) => a + m.length);
    var d = t * total;
    for (final m in g.metrics) {
      if (d <= m.length) {
        final p = m.getTangentForOffset(d)!.position;
        canvas.drawCircle(p, 11, Paint()..color = Brand.gold.withAlpha(((0.35) * 255).round())..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7));
        canvas.drawCircle(p, 4.5, Paint()..color = const Color(0xFFFFE9A8));
        break;
      }
      d -= m.length;
    }

    // জায়গা
    for (var i = 0; i < g.nodes.length; i++) {
      final p = kHajjPlaces[i];
      final c = g.nodes[i];
      final on = sel == i;
      final ring = on ? Brand.gold : (i == 1 ? orange : teal);
      final pulse = 0.5 + 0.5 * math.sin(t * 2 * math.pi * 3 + i);
      canvas.drawCircle(c, g.r + 8 + (on ? 5 * pulse : 2 * pulse), Paint()..color = ring.withAlpha(((on ? 0.22 : 0.1) * 255).round()));
      canvas.drawCircle(c, g.r, Paint()..color = const Color(0xFF0F2E25));
      canvas.drawCircle(c, g.r, Paint()..style = PaintingStyle.stroke..strokeWidth = 3..color = ring);
      _text(canvas, p.emoji, c, size: g.r * 0.95);
      _text(canvas, p.name, c + Offset(0, g.r + 17), size: 13, color: on ? Brand.gold : teal, w: FontWeight.w900);
      _text(canvas, p.sub, c + Offset(0, g.r + 33), size: 11, color: orange);
    }
  }

  @override
  bool shouldRepaint(covariant _MapPainter o) => true;
}

/// "দিন অনুযায়ী যাত্রা-নির্দেশনা" — ধাপে ধাপে ভেসে ওঠা টাইমলাইন।
class HajjTimeline extends StatelessWidget {
  const HajjTimeline({super.key});
  @override
  Widget build(BuildContext context) {
    return Column(children: [
      for (var i = 0; i < kHajjLegs.length; i++) _item(context, i),
    ]);
  }

  Widget _item(BuildContext context, int i) {
    final l = kHajjLegs[i];
    final last = i == kHajjLegs.length - 1;
    final from = kHajjPlaces[l.from], to = kHajjPlaces[l.to];
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: 500 + i * 140),
      curve: Curves.easeOutCubic,
      builder: (context, v, child) => Opacity(opacity: v, child: Transform.translate(offset: Offset(0, (1 - v) * 26), child: child)),
      child: IntrinsicHeight(
        child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Column(children: [
            Container(
              width: 46,
              height: 46,
              alignment: Alignment.center,
              decoration: BoxDecoration(shape: BoxShape.circle, color: const Color(0xFF0F2E25), border: Border.all(color: Brand.gold.withAlpha(160), width: 2)),
              child: Text(to.emoji, style: const TextStyle(fontSize: 22)),
            ),
            if (!last) Expanded(child: Container(width: 2.5, margin: const EdgeInsets.symmetric(vertical: 3), decoration: BoxDecoration(borderRadius: BorderRadius.circular(2), gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Brand.gold.withAlpha(170), Brand.gold.withAlpha(30)])))),
          ]),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: last ? 0 : 18),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
                  decoration: BoxDecoration(borderRadius: BorderRadius.circular(20), color: Brand.gold.withAlpha(30), border: Border.all(color: Brand.gold.withAlpha(110))),
                  child: Text('📅 ${l.day}', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12.5)),
                ),
                const SizedBox(height: 7),
                Text('${from.name}  ➜  ${to.name}', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 17)),
                const SizedBox(height: 4),
                Text(l.text, style: TextStyle(height: 1.5, fontSize: 13.5, color: context.softText)),
              ]),
            ),
          ),
        ]),
      ),
    );
  }
}
