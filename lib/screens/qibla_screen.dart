import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_compass/flutter_compass.dart';
import 'package:provider/provider.dart';
import '../core/bn.dart';
import '../core/theme.dart';
import '../services/prayer_service.dart';
import '../widgets/common.dart';

/// কিবলা কম্পাস — ডায়াল ফোনের উল্টো দিকে ঘোরে, কাবার চিহ্ন ডায়ালের কিবলা-দিকে স্থির থাকে।
/// ওপরের সোনালি তীরের নিচে কাবা এলেই আপনি কিবলামুখী।
class QiblaScreen extends StatefulWidget {
  const QiblaScreen({super.key});
  @override
  State<QiblaScreen> createState() => _QiblaScreenState();
}

class _QiblaScreenState extends State<QiblaScreen> {
  StreamSubscription<CompassEvent>? _sub;
  double? _smooth; // অবিচ্ছিন্ন (০/৩৬০ পেরোলে লাফ দেয় না)
  bool _hasSensor = false;
  bool _wasAligned = false;

  @override
  void initState() {
    super.initState();
    final stream = FlutterCompass.events;
    if (stream != null) {
      _sub = stream.listen((e) {
        final h = e.heading;
        if (h == null || !mounted) return;
        setState(() {
          _hasSensor = true;
          if (_smooth == null) {
            _smooth = h;
          } else {
            final d = ((h - _smooth! + 540) % 360) - 180;
            _smooth = _smooth! + d * 0.18;
          }
        });
      }, onError: (_) {});
    }
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.watch<PrayerService>();
    final qibla = p.qiblaDirection;
    final h = _smooth ?? 0.0;
    final diff = ((qibla - h + 540) % 360) - 180;
    final aligned = _hasSensor && diff.abs() < 3;
    if (aligned && !_wasAligned) HapticFeedback.mediumImpact();
    _wasAligned = aligned;

    return Scaffold(
      appBar: AppBar(title: const Text('কিবলা কম্পাস')),
      body: Padding(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
        child: Column(
          children: [
            SoftCard(
              child: Row(
                children: [
                  const IconBadge(Icons.location_on_rounded),
                  const SizedBox(width: 12),
                  Expanded(child: Text(p.place, style: const TextStyle(fontWeight: FontWeight.w700))),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text('${bn(qibla.round())}°', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 20, color: context.accent)),
                      Text('কিবলার দিক', style: TextStyle(fontSize: 11, color: context.softText)),
                    ],
                  ),
                ],
              ),
            ),
            const Spacer(),
            LayoutBuilder(builder: (context, c) {
              final size = math.min(c.maxWidth, 340.0);
              return SizedBox(
                width: size,
                height: size + 26,
                child: Stack(
                  alignment: Alignment.bottomCenter,
                  children: [
                    Positioned(
                      bottom: 0,
                      child: Container(
                        width: size,
                        height: size,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: (aligned ? Brand.gold : Brand.emerald).withOpacity(0.45),
                              blurRadius: aligned ? 40 : 24,
                              spreadRadius: aligned ? 4 : 0,
                            ),
                          ],
                        ),
                        child: Transform.rotate(
                          angle: -h * math.pi / 180,
                          child: CustomPaint(painter: _DialPainter(qibla: qibla, aligned: aligned)),
                        ),
                      ),
                    ),
                    // স্থির সোনালি নির্দেশক (ওপরে)
                    Positioned(
                      top: 0,
                      child: CustomPaint(size: const Size(26, 30), painter: _PointerPainter(aligned: aligned)),
                    ),
                    // মাঝের পাঠ
                    Positioned(
                      bottom: size / 2 - 30,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            _hasSensor ? '${bn(((h % 360) + 360) % 360 ~/ 1)}°' : '--',
                            style: const TextStyle(color: Colors.white, fontSize: 30, fontWeight: FontWeight.w800),
                          ),
                          Text(aligned ? 'কিবলামুখী' : 'আপনার মুখ',
                              style: TextStyle(color: aligned ? Brand.gold : Color(0xFFDCE8E3), fontSize: 12, fontWeight: FontWeight.w700)),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            }),
            const Spacer(),
            AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: aligned ? Brand.gold.withOpacity(0.18) : Colors.transparent,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Text(
                !_hasSensor
                    ? 'কম্পাস সেন্সর পাওয়া যায়নি। উত্তর দিক থেকে ${bn(qibla.round())}° ঘুরলে কিবলা।'
                    : aligned
                        ? 'আপনি কিবলার দিকে মুখ করে আছেন ✓'
                        : 'ফোনটি সমান রেখে ঘুরুন। কাবার চিহ্ন ওপরের তীরের নিচে এলে সেটিই কিবলা।',
                textAlign: TextAlign.center,
                style: TextStyle(color: aligned ? Brand.goldDeep : context.softText, fontWeight: FontWeight.w700, height: 1.5),
              ),
            ),
            const SizedBox(height: 6),
            Text('সঠিক ফলাফলের জন্য ফোনকে ৮ (∞) আকৃতিতে ঘুরিয়ে কম্পাস ক্যালিব্রেট করুন এবং ধাতব বস্তু থেকে দূরে থাকুন।',
                textAlign: TextAlign.center, style: TextStyle(color: context.softText, fontSize: 12, height: 1.5)),
          ],
        ),
      ),
    );
  }
}

class _PointerPainter extends CustomPainter {
  _PointerPainter({required this.aligned});
  final bool aligned;
  @override
  void paint(Canvas canvas, Size s) {
    final path = Path()
      ..moveTo(s.width / 2, s.height)
      ..lineTo(0, 0)
      ..lineTo(s.width, 0)
      ..close();
    canvas.drawPath(path, Paint()..color = aligned ? Brand.gold : Brand.goldDeep);
  }

  @override
  bool shouldRepaint(covariant _PointerPainter old) => old.aligned != aligned;
}

/// ডায়াল: সবুজ-সোনালি, ডিগ্রি-দাগ, দিক-অক্ষর ও কিবলার দিকে কাবার চিহ্ন।
class _DialPainter extends CustomPainter {
  _DialPainter({required this.qibla, required this.aligned});
  final double qibla;
  final bool aligned;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width / 2;

    // পটভূমি
    final bg = Paint()
      ..shader = const RadialGradient(colors: [Color(0xFF0E5C4B), Color(0xFF083B30), Color(0xFF041C16)], stops: [0.0, 0.7, 1.0])
          .createShader(Rect.fromCircle(center: c, radius: r));
    canvas.drawCircle(c, r, bg);

    // সোনালি বাইরের রিং
    canvas.drawCircle(
      c,
      r - 3,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5
        ..shader = const LinearGradient(colors: [Color(0xFFF1D58A), Color(0xFFB8862B), Color(0xFFF1D58A)])
            .createShader(Rect.fromCircle(center: c, radius: r)),
    );
    canvas.drawCircle(c, r * 0.62, Paint()..style = PaintingStyle.stroke..strokeWidth = 1..color = Brand.gold.withOpacity(0.35));
    canvas.drawCircle(c, r * 0.34, Paint()..style = PaintingStyle.stroke..strokeWidth = 1..color = Brand.gold.withOpacity(0.25));

    // দাগ
    for (var deg = 0; deg < 360; deg += 5) {
      final major = deg % 30 == 0;
      final a = (deg - 90) * math.pi / 180;
      final len = major ? 14.0 : (deg % 10 == 0 ? 9.0 : 5.0);
      final p1 = c + Offset(math.cos(a), math.sin(a)) * (r - 12);
      final p2 = c + Offset(math.cos(a), math.sin(a)) * (r - 12 - len);
      canvas.drawLine(
        p1,
        p2,
        Paint()
          ..strokeWidth = major ? 2 : 1
          ..color = major ? Brand.gold : Colors.white30,
      );
    }

    // দিক-অক্ষর
    void label(String t, double deg, Color col, double fs) {
      final a = (deg - 90) * math.pi / 180;
      final pos = c + Offset(math.cos(a), math.sin(a)) * (r - 42);
      final tp = TextPainter(
        text: TextSpan(text: t, style: TextStyle(color: col, fontSize: fs, fontWeight: FontWeight.w800)),
        textDirection: TextDirection.ltr,
      )..layout();
      canvas.save();
      canvas.translate(pos.dx, pos.dy);
      canvas.rotate(deg * math.pi / 180);
      tp.paint(canvas, Offset(-tp.width / 2, -tp.height / 2));
      canvas.restore();
    }

    label('উ', 0, Colors.white, 20);
    label('পূ', 90, Colors.white70, 16);
    label('দ', 180, Colors.white70, 16);
    label('প', 270, Colors.white70, 16);

    // কিবলার দিকে রেখা ও কাবা
    final qa = (qibla - 90) * math.pi / 180;
    final dir = Offset(math.cos(qa), math.sin(qa));
    canvas.drawLine(
      c + dir * (r * 0.2),
      c + dir * (r * 0.62),
      Paint()
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round
        ..shader = Brand.goldGradient.createShader(Rect.fromCircle(center: c, radius: r)),
    );
    final kc = c + dir * (r * 0.74);
    canvas.save();
    canvas.translate(kc.dx, kc.dy);
    canvas.rotate(qibla * math.pi / 180);
    // কাবার ঘন কালো ঘন + সোনালি ফিতা
    final box = RRect.fromRectAndRadius(Rect.fromCenter(center: Offset.zero, width: 30, height: 30), const Radius.circular(4));
    canvas.drawShadow(Path()..addRRect(box), Colors.black, 6, true);
    canvas.drawRRect(box, Paint()..color = const Color(0xFF14110F));
    canvas.drawRect(Rect.fromLTWH(-15, -9, 30, 5), Paint()..color = Brand.gold);
    canvas.drawRRect(box, Paint()..style = PaintingStyle.stroke..strokeWidth = 1.5..color = Brand.gold.withOpacity(0.8));
    canvas.restore();

    // কেন্দ্র
    canvas.drawCircle(c, 6, Paint()..color = Brand.gold);
    canvas.drawCircle(c, 3, Paint()..color = Brand.emeraldDeep);
  }

  @override
  bool shouldRepaint(covariant _DialPainter old) => old.qibla != qibla || old.aligned != aligned;
}
