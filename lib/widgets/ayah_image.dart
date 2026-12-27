import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import '../core/bn.dart';
import '../core/theme.dart';

/// আয়াতের সুন্দর ছবি বানিয়ে শেয়ার করার শিট: তিনটি ডিজাইন থেকে বেছে নেওয়া যায়।
Future<void> showAyahImageSheet(
  BuildContext context, {
  required String surahName,
  required int surah,
  required int ayah,
  required String arabic,
  required String translation,
}) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => _AyahImageSheet(surahName: surahName, surah: surah, ayah: ayah, arabic: arabic, translation: translation),
  );
}

class _AyahImageSheet extends StatefulWidget {
  const _AyahImageSheet({required this.surahName, required this.surah, required this.ayah, required this.arabic, required this.translation});
  final String surahName, arabic, translation;
  final int surah, ayah;
  @override
  State<_AyahImageSheet> createState() => _AyahImageSheetState();
}

class _AyahImageSheetState extends State<_AyahImageSheet> {
  final _key = GlobalKey();
  int _theme = 0;
  bool _busy = false;

  Future<void> _share() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final b = _key.currentContext!.findRenderObject() as RenderRepaintBoundary;
      final img = await b.toImage(pixelRatio: 3);
      final bd = await img.toByteData(format: ui.ImageByteFormat.png);
      final dir = await getTemporaryDirectory();
      final f = File('${dir.path}/ayah_${DateTime.now().millisecondsSinceEpoch}.png');
      await f.writeAsBytes(bd!.buffer.asUint8List(), flush: true);
      await Share.shareXFiles([XFile(f.path)], text: 'সূরা ${widget.surahName} ${bn(widget.surah)}:${bn(widget.ayah)} • ${AppInfo.shareLine}');
    } catch (_) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('ছবি বানানো যায়নি। আবার চেষ্টা করুন।')));
    }
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final names = ['পান্না', 'মধ্যরাত', 'আইভরি', 'রাজকীয়'];
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Text('আয়াতের ছবি', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17)),
          const SizedBox(height: 12),
          Center(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: RepaintBoundary(
                key: _key,
                child: _AyahPoster(theme: _theme, surahName: widget.surahName, surah: widget.surah, ayah: widget.ayah, arabic: widget.arabic, translation: widget.translation),
              ),
            ),
          ),
          const SizedBox(height: 14),
          Wrap(alignment: WrapAlignment.center, children: [
            for (var i = 0; i < 4; i++)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: ChoiceChip(label: Text(names[i]), selected: _theme == i, onSelected: (_) => setState(() => _theme = i)),
              ),
          ]),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              style: FilledButton.styleFrom(backgroundColor: Brand.gold, foregroundColor: Brand.night, padding: const EdgeInsets.symmetric(vertical: 14)),
              onPressed: _busy ? null : _share,
              icon: _busy ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.share_rounded),
              label: const Text('ছবি শেয়ার করুন'),
            ),
          ),
        ]),
      ),
    );
  }
}

/// ইসলামি জ্যামিতিক নকশা: আট-কোনা তারার জালি (হালকা)
class _PatternPainter extends CustomPainter {
  _PatternPainter(this.color);
  final Color color;
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.9;
    const step = 46.0;
    const r = 15.0;
    for (var y = 0.0; y < size.height + step; y += step) {
      for (var x = 0.0; x < size.width + step; x += step) {
        for (final off in [Offset.zero, const Offset(step / 2, step / 2)]) {
          final c = Offset(x, y) + off;
          final a = Path();
          final b = Path();
          for (var k = 0; k < 4; k++) {
            final ang = k * math.pi / 2;
            final pa = c + Offset(r * math.cos(ang), r * math.sin(ang));
            final pb = c + Offset(r * math.cos(ang + 0.785398), r * math.sin(ang + 0.785398));
            k == 0 ? a.moveTo(pa.dx, pa.dy) : a.lineTo(pa.dx, pa.dy);
            k == 0 ? b.moveTo(pb.dx, pb.dy) : b.lineTo(pb.dx, pb.dy);
          }
          a.close();
          b.close();
          canvas.drawPath(a, paint);
          canvas.drawPath(b, paint);
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => false;
}

/// দ্বিস্তর সোনালি ফ্রেম, কোণায় অলংকরণসহ
class _FramePainter extends CustomPainter {
  _FramePainter(this.color);
  final Color color;
  @override
  void paint(Canvas canvas, Size size) {
    final outer = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2;
    final inner = Paint()
      ..color = color.withOpacity(0.55)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.9;
    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(10, 10, size.width - 20, size.height - 20), const Radius.circular(22)), outer);
    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(18, 18, size.width - 36, size.height - 36), const Radius.circular(16)), inner);
    final dot = Paint()..color = color;
    for (final o in [
      const Offset(10, 10),
      Offset(size.width - 10, 10),
      Offset(10, size.height - 10),
      Offset(size.width - 10, size.height - 10),
    ]) {
      canvas.drawCircle(o, 5, dot);
      canvas.drawCircle(o, 9, inner);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => false;
}

class _Gold extends StatelessWidget {
  const _Gold({required this.child, this.colors});
  final Widget child;
  final List<Color>? colors;
  @override
  Widget build(BuildContext context) => ShaderMask(
        blendMode: BlendMode.srcIn,
        shaderCallback: (r) => LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: colors ?? const [Color(0xFFF6E3A1), Color(0xFFD4A94C), Color(0xFFB8862B), Color(0xFFF1D78A)],
        ).createShader(r),
        child: child,
      );
}

class _AyahPoster extends StatelessWidget {
  const _AyahPoster({required this.theme, required this.surahName, required this.surah, required this.ayah, required this.arabic, required this.translation});
  final int theme, surah, ayah;
  final String surahName, arabic, translation;

  @override
  Widget build(BuildContext context) {
    late final BoxDecoration deco;
    late final Color arColor, textColor, line;
    List<Color>? goldColors;
    switch (theme) {
      case 1: // মধ্যরাত
        deco = const BoxDecoration(gradient: RadialGradient(center: Alignment(0, -0.6), radius: 1.3, colors: [Color(0xFF1A2D4A), Color(0xFF0A1424), Color(0xFF050B16)]));
        arColor = const Color(0xFFFFF6DC);
        textColor = const Color(0xFFD7DEEA);
        line = const Color(0xFFD4A94C);
        break;
      case 2: // আইভরি
        deco = const BoxDecoration(gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFFFFFBF0), Color(0xFFF4E6C6)]));
        arColor = const Color(0xFF0B3B30);
        textColor = const Color(0xFF3C4A44);
        line = const Color(0xFFA9802A);
        goldColors = const [Color(0xFFC79A3A), Color(0xFF9A7418), Color(0xFFB8862B)];
        break;
      case 3: // রাজকীয় বারগান্ডি
        deco = const BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFF5A0F23), Color(0xFF3B0A18), Color(0xFF220510)]));
        arColor = const Color(0xFFFFF3DC);
        textColor = const Color(0xFFEBD9D2);
        line = const Color(0xFFD9B05A);
        break;
      default: // রাজকীয় পান্না
        deco = const BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFF0E6B57), Color(0xFF0B4D3F), Color(0xFF062E25)]));
        arColor = Colors.white;
        textColor = const Color(0xFFE3EEE9);
        line = const Color(0xFFD4A94C);
    }
    final long = arabic.length > 220;
    final arSize = long ? 20.0 : (arabic.length > 120 ? 24.0 : 30.0);
    final trSize = translation.length > 300 ? 13.0 : 15.0;
    return Container(
      width: 360,
      decoration: deco,
      child: Stack(children: [
        Positioned.fill(child: CustomPaint(painter: _PatternPainter(line.withOpacity(0.10)))),
        Positioned.fill(child: CustomPaint(painter: _FramePainter(line))),
        Padding(
          padding: const EdgeInsets.fromLTRB(36, 40, 36, 34),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            // মাথায় চাঁদ-তারা
            _Gold(colors: goldColors, child: const Icon(Icons.nightlight_round, size: 34, color: Colors.white)),
            const SizedBox(height: 6),
            const _Orn(),
            const SizedBox(height: 12),
            const SizedBox(height: 4),
            Text(arabic, textAlign: TextAlign.center, textDirection: TextDirection.rtl, style: arabicStyle(arSize, color: arColor).copyWith(height: 2.05)),
            const SizedBox(height: 14),
            const _Orn(),
            const SizedBox(height: 14),
            Text(translation, textAlign: TextAlign.center, style: TextStyle(color: textColor, fontSize: trSize, height: 1.8, fontWeight: FontWeight.w500)),
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(30),
                border: Border.all(color: line, width: 1.3),
                color: line.withOpacity(0.10),
              ),
              child: _Gold(
                colors: goldColors,
                child: Text('সূরা $surahName • ${bn(surah)}:${bn(ayah)}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 14, letterSpacing: .3)),
              ),
            ),
            const SizedBox(height: 16),
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              ClipRRect(borderRadius: BorderRadius.circular(10), child: Image.asset('assets/icon/cover.png', width: 40, height: 40, fit: BoxFit.cover)),
              const SizedBox(width: 10),
              Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                Text('App এর নাম :', style: TextStyle(color: textColor.withOpacity(0.6), fontSize: 10.5, height: 1.1)),
                const SizedBox(height: 2),
                _Gold(colors: goldColors, child: const Text(AppInfo.name, style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 16, height: 1.1))),
              ]),
            ]),
          ]),
        ),
      ]),
    );
  }
}

/// সোনালি অলংকরণ-রেখা (মাঝে হীরা)
class _Orn extends StatelessWidget {
  const _Orn();
  @override
  Widget build(BuildContext context) => Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        _Gold(child: Container(width: 70, height: 1.4, color: Colors.white)),
        const SizedBox(width: 8),
        _Gold(child: Transform.rotate(angle: 0.785398, child: Container(width: 8, height: 8, color: Colors.white))),
        const SizedBox(width: 8),
        _Gold(child: Container(width: 70, height: 1.4, color: Colors.white)),
      ]);
}
