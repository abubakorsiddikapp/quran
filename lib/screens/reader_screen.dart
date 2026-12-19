import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:scrollable_positioned_list/scrollable_positioned_list.dart';
import 'package:share_plus/share_plus.dart';
import '../core/bn.dart';
import '../core/theme.dart';
import '../models/models.dart';
import '../services/ads.dart';
import '../services/audio_controller.dart';
import '../services/boot.dart';
import '../services/prefs.dart';
import '../services/quran_service.dart';
import '../services/remote.dart';
import '../widgets/common.dart';

class ReaderScreen extends StatefulWidget {
  const ReaderScreen({super.key, required this.surah, this.ayah});
  final int surah;
  final int? ayah;
  @override
  State<ReaderScreen> createState() => _ReaderScreenState();
}

class _ReaderScreenState extends State<ReaderScreen> {
  final _scroll = ItemScrollController();
  final _positions = ItemPositionsListener.create();
  final _q = QuranService.instance;
  late final SurahMeta meta = _q.surah(widget.surah);

  List<Ayah>? _ayahs;
  List<List<WbwWord>>? _words;
  String? _error;
  int _pending = 1;
  int _lastAudioIdx = -1;
  Timer? _debounce;
  bool _wbwTried = false;

  @override
  void initState() {
    super.initState();
    _positions.itemPositions.addListener(_onPos);
    _load();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) AdsService.maybeInterstitial(context.read<RemoteHub>());
    });
    Boot.track('reads');
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _positions.itemPositions.removeListener(_onPos);
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _error = null);
    try {
      final a = await _q.loadText(widget.surah);
      if (!mounted) return;
      setState(() => _ayahs = a);
      _loadWords();
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'সূরাটি লোড করা যায়নি। ইন্টারনেট সংযোগ দেখে আবার চেষ্টা করুন।\n(একবার লোড হলে পরে অফলাইনেও পড়া যাবে।)');
      }
    }
  }

  Future<void> _loadWords() async {
    final hub = context.read<RemoteHub>();
    final s = context.read<AppSettings>();
    final cfg = hub.sub('wbw');
    if (cfg['enabled'] != true || !s.showWords || _words != null || _wbwTried) return;
    _wbwTried = true;
    try {
      final w = await _q.loadWords(widget.surah, cfg);
      if (mounted) setState(() => _words = w);
    } catch (_) {
      // শব্দার্থ না পেলে নীরবে শুধু আরবি + অনুবাদ দেখানো হবে
    }
  }

  void _onPos() {
    final pos = _positions.itemPositions.value;
    if (pos.isEmpty) return;
    final vis = pos.where((p) => p.itemTrailingEdge > 0.05).toList();
    if (vis.isEmpty) return;
    final first = vis.reduce((a, b) => a.index < b.index ? a : b).index;
    _pending = first == 0 ? 1 : first;
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 700), () {
      if (mounted) context.read<AppSettings>().setLastRead(widget.surah, _pending);
    });
  }

  Future<void> _play(int zeroIndex) async {
    final audio = context.read<AudioController>();
    final s = context.read<AppSettings>();
    if (audio.isActive(widget.surah) && audio.index == zeroIndex) {
      await audio.toggle();
      return;
    }
    try {
      final urls = await _q.loadAudio(widget.surah, s.reciter);
      await audio.playSurah(widget.surah, urls, start: zeroIndex);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('অডিও লোড করা যায়নি। ইন্টারনেট দেখুন।')),
        );
      }
    }
  }

  void _pickReciter() {
    final hub = context.read<RemoteHub>();
    final s = context.read<AppSettings>();
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 0, 20, 8),
              child: Text('ক্বারী বাছাই করুন', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
            ),
            for (final r in hub.reciters)
              ListTile(
                title: Text(r.name),
                trailing: s.reciter == r.id ? Icon(Icons.check_circle_rounded, color: ctx.accent) : null,
                onTap: () {
                  s.reciter = r.id;
                  context.read<AudioController>().stop();
                  Navigator.pop(ctx);
                },
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppSettings>();
    final hub = context.watch<RemoteHub>();
    final audio = context.watch<AudioController>();
    final wbwOn = hub.sub('wbw')['enabled'] == true;

    if (audio.isActive(widget.surah) && audio.index != _lastAudioIdx) {
      _lastAudioIdx = audio.index;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _scroll.isAttached) {
          _scroll.scrollTo(index: audio.index + 1, duration: const Duration(milliseconds: 450), alignment: 0.03);
        }
      });
    }
    if (_ayahs != null && wbwOn && s.showWords && _words == null) _loadWords();

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('সূরা ${meta.bn}', style: const TextStyle(fontSize: 18)),
            Text('${meta.meccan ? 'মাক্কী' : 'মাদানী'} • ${bn(meta.ayahs)} আয়াত • ${meta.ar}',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w400, color: context.softText)),
          ],
        ),
        actions: [
          IconButton(tooltip: 'ক্বারী', onPressed: _pickReciter, icon: const Icon(Icons.headphones_rounded)),
        ],
      ),
      body: Column(
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: Row(
              children: [
                if (wbwOn)
                  FilterChip(
                    label: const Text('শব্দার্থ'),
                    selected: s.showWords,
                    onSelected: (v) => s.showWords = v,
                  ),
                const SizedBox(width: 8),
                FilterChip(
                  label: const Text('অনুবাদ'),
                  selected: s.showTranslation,
                  onSelected: (v) => s.showTranslation = v,
                ),
                const SizedBox(width: 8),
                ActionChip(label: const Text('A-'), onPressed: () => s.arabicSize = s.arabicSize - 2),
                const SizedBox(width: 8),
                ActionChip(label: const Text('A+'), onPressed: () => s.arabicSize = s.arabicSize + 2),
              ],
            ),
          ),
          Expanded(child: _body(context, s, audio)),
        ],
      ),
    );
  }

  Widget _body(BuildContext context, AppSettings s, AudioController audio) {
    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.wifi_off_rounded, size: 52),
              const SizedBox(height: 12),
              Text(_error!, textAlign: TextAlign.center, style: const TextStyle(height: 1.6)),
              const SizedBox(height: 16),
              FilledButton(onPressed: _load, child: const Text('আবার চেষ্টা করুন')),
            ],
          ),
        ),
      );
    }
    if (_ayahs == null) return const Center(child: CircularProgressIndicator());
    final ayahs = _ayahs!;
    final start = (widget.ayah ?? 1).clamp(1, ayahs.length);

    return ScrollablePositionedList.builder(
      itemScrollController: _scroll,
      itemPositionsListener: _positions,
      initialScrollIndex: widget.ayah == null ? 0 : start,
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      itemCount: ayahs.length + 1,
      itemBuilder: (context, i) {
        if (i == 0) return _header(context, audio);
        final a = ayahs[i - 1];
        final playingThis = audio.isActive(widget.surah) && audio.index == i - 1;
        final words = (_words != null && i - 1 < _words!.length && s.showWords) ? _words![i - 1] : null;
        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: _AyahCard(
            surah: widget.surah,
            meta: meta,
            ayah: a,
            words: words,
            highlighted: playingThis,
            playing: playingThis && audio.playing,
            onPlay: () => _play(i - 1),
          ),
        );
      },
    );
  }

  Widget _header(BuildContext context, AudioController audio) {
    final showBis = widget.surah != 1 && widget.surah != 9;
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(gradient: Brand.heroGradient, borderRadius: BorderRadius.circular(24)),
      child: Column(
        children: [
          Text(meta.ar, style: arabicStyle(34, color: Brand.gold).copyWith(height: 1.4)),
          Text('সূরা ${meta.bn} — ${meta.meaning}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 16)),
          const SizedBox(height: 4),
          Text('${bn(meta.ayahs)} আয়াত • ${meta.meccan ? 'মাক্কী' : 'মাদানী'}', style: const TextStyle(color: Colors.white60, fontSize: 12)),
          if (showBis) ...[
            const Divider(color: Colors.white24, height: 24),
            Text(_q.bismillah ?? QuranService.bismillahFallback,
                textDirection: TextDirection.rtl, style: arabicStyle(26, color: Colors.white).copyWith(height: 1.6)),
          ],
          const SizedBox(height: 10),
          FilledButton.icon(
            style: FilledButton.styleFrom(backgroundColor: Brand.gold, foregroundColor: Brand.night),
            onPressed: () => _play(0),
            icon: const Icon(Icons.play_arrow_rounded),
            label: const Text('পুরো সূরা শুনুন'),
          ),
        ],
      ),
    );
  }
}

class _AyahCard extends StatelessWidget {
  const _AyahCard({
    required this.surah,
    required this.meta,
    required this.ayah,
    required this.words,
    required this.highlighted,
    required this.playing,
    required this.onPlay,
  });
  final int surah;
  final SurahMeta meta;
  final Ayah ayah;
  final List<WbwWord>? words;
  final bool highlighted, playing;
  final VoidCallback onPlay;

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppSettings>();
    final marked = s.isBookmarked(surah, ayah.n);
    final shareText = '${ayah.ar}\n\n${ayah.bn}\n\n— সূরা ${meta.bn} ${bn(surah)}:${bn(ayah.n)}\n${AppInfo.name}';
    return Container(
      decoration: BoxDecoration(
        color: context.cardColor,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: highlighted ? Brand.gold : (context.isDark ? Colors.white10 : const Color(0x14000000)), width: highlighted ? 2 : 1),
        boxShadow: context.isDark ? null : const [BoxShadow(color: Color(0x0F0B4D3F), blurRadius: 16, offset: Offset(0, 5))],
      ),
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 16),
      child: Column(
        children: [
          Row(
            children: [
              AyahBadge(bn(ayah.n)),
              const SizedBox(width: 10),
              Expanded(child: Text('আয়াত ${bn(surah)}:${bn(ayah.n)}', style: TextStyle(color: context.softText, fontWeight: FontWeight.w600))),
              IconButton.filled(
                style: IconButton.styleFrom(backgroundColor: Brand.gold, foregroundColor: Brand.night),
                onPressed: onPlay,
                icon: Icon(playing ? Icons.pause_rounded : Icons.play_arrow_rounded),
              ),
              IconButton(
                onPressed: () => s.toggleBookmark(surah, ayah.n),
                icon: Icon(marked ? Icons.bookmark_rounded : Icons.bookmark_border_rounded, color: marked ? Brand.goldDeep : null),
              ),
              IconButton(
                onPressed: () {
                  Clipboard.setData(ClipboardData(text: shareText));
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('কপি হয়েছে')));
                },
                icon: const Icon(Icons.copy_rounded, size: 20),
              ),
              IconButton(onPressed: () => Share.share(shareText), icon: const Icon(Icons.share_rounded, size: 20)),
            ],
          ),
          const SizedBox(height: 8),
          if (words != null && words!.isNotEmpty)
            Directionality(
              textDirection: TextDirection.rtl,
              child: Wrap(
                alignment: WrapAlignment.center,
                spacing: 14,
                runSpacing: 10,
                children: [
                  for (final w in words!)
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(w.ar, style: arabicStyle(s.arabicSize * 0.78).copyWith(height: 1.7)),
                        Text(w.meaning, style: TextStyle(fontSize: 11.5, color: context.softText)),
                      ],
                    ),
                ],
              ),
            )
          else
            Align(
              alignment: Alignment.centerRight,
              child: Text(ayah.ar, textDirection: TextDirection.rtl, textAlign: TextAlign.right, style: arabicStyle(s.arabicSize)),
            ),
          if (s.showTranslation) ...[
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Brand.gold.withAlpha(context.isDark ? 22 : 28),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Text(ayah.bn, style: const TextStyle(fontSize: 16, height: 1.7)),
            ),
          ],
        ],
      ),
    );
  }
}
