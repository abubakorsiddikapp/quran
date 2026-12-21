import 'dart:io';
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
      await Share.shareXFiles([XFile(f.path)], text: 'সূরা ${widget.surahName} ${bn(widget.surah)}:${bn(widget.ayah)} • ${AppInfo.name}');
    } catch (_) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('ছবি বানানো যায়নি। আবার চেষ্টা করুন।')));
    }
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final names = ['পান্না', 'রাত', 'ক্রিম'];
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
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            for (var i = 0; i < 3; i++)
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

class _AyahPoster extends StatelessWidget {
  const _AyahPoster({required this.theme, required this.surahName, required this.surah, required this.ayah, required this.arabic, required this.translation});
  final int theme, surah, ayah;
  final String surahName, arabic, translation;

  @override
  Widget build(BuildContext context) {
    late final BoxDecoration deco;
    late final Color arColor, textColor, accent;
    switch (theme) {
      case 1:
        deco = const BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFF07120E), Color(0xFF14261E)]));
        arColor = Colors.white;
        textColor = Colors.white70;
        accent = Brand.gold;
        break;
      case 2:
        deco = const BoxDecoration(gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFFFAF1E1), Color(0xFFF1E0BC)]));
        arColor = const Color(0xFF0B3B30);
        textColor = const Color(0xFF3C4A44);
        accent = const Color(0xFF9A7418);
        break;
      default:
        deco = const BoxDecoration(gradient: Brand.heroGradient);
        arColor = Colors.white;
        textColor = Colors.white.withOpacity(0.88);
        accent = Brand.gold;
    }
    final long = arabic.length > 220;
    final arSize = long ? 20.0 : (arabic.length > 120 ? 24.0 : 29.0);
    final trSize = translation.length > 300 ? 13.0 : 15.0;
    return Container(
      width: 360,
      padding: const EdgeInsets.fromLTRB(26, 28, 26, 22),
      decoration: deco,
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          Container(width: 34, height: 1.5, color: accent.withOpacity(0.7)),
          const SizedBox(width: 10),
          Icon(Icons.auto_awesome_rounded, color: accent, size: 18),
          const SizedBox(width: 10),
          Container(width: 34, height: 1.5, color: accent.withOpacity(0.7)),
        ]),
        const SizedBox(height: 18),
        Text(arabic, textAlign: TextAlign.center, textDirection: TextDirection.rtl, style: arabicStyle(arSize, color: arColor).copyWith(height: 2.0)),
        const SizedBox(height: 16),
        Text(translation, textAlign: TextAlign.center, style: TextStyle(color: textColor, fontSize: trSize, height: 1.75, fontWeight: FontWeight.w500)),
        const SizedBox(height: 18),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
          decoration: BoxDecoration(border: Border.all(color: accent.withOpacity(0.7)), borderRadius: BorderRadius.circular(20)),
          child: Text('সূরা $surahName • ${bn(surah)}:${bn(ayah)}', style: TextStyle(color: accent, fontWeight: FontWeight.w800, fontSize: 13.5)),
        ),
        const SizedBox(height: 14),
        Text(AppInfo.name, style: TextStyle(color: textColor.withOpacity(0.7), fontSize: 11.5, letterSpacing: .4)),
      ]),
    );
  }
}
