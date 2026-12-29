import '../data/translit_juz30.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:just_audio/just_audio.dart';
import 'package:provider/provider.dart';
import 'package:scrollable_positioned_list/scrollable_positioned_list.dart';
import 'package:share_plus/share_plus.dart';
import '../core/bn.dart';
import '../core/theme.dart';
import '../models/models.dart';
import '../services/ads.dart';
import '../services/audio_cache.dart';
import '../services/audio_controller.dart';
import '../services/boot.dart';
import '../services/prefs.dart';
import '../services/quran_service.dart';
import '../services/remote.dart';
import '../widgets/ayah_image.dart';
import '../widgets/common.dart';
import '../widgets/text_block.dart';
import '../widgets/mini_player.dart';
import 'download_screen.dart';
import 'surah_alarm_screen.dart';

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
  Map<int, List<List<int>>>? _segs;
  bool _segTried = false;
  String? _segFor;

  Future<void> _loadSegs() async {
    if (_segTried) return;
    _segTried = true;
    _segFor = context.read<AppSettings>().reciter;
    try {
      final qc = await _q.qcFor(widget.surah, context.read<AppSettings>().reciter);
      if (mounted && qc != null) setState(() => _segs = qc.segs);
    } catch (_) {}
  }
  String? _error;
  int _pending = 1;
  int _lastAudioIdx = -1;
  bool _wasActive = false;
  bool _advanced = false;
  Timer? _debounce;
  bool _wbwTried = false;
  List<String>? _translit;
  bool _tlTried = false;
  String? _tlError;
  List<String>? _alt;
  bool _altTried = false;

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
      _loadTranslit();
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'সূরাটি লোড করা যায়নি। ইন্টারনেট সংযোগ দেখে আবার চেষ্টা করুন।\n(একবার লোড হলে পরে অফলাইনেও পড়া যাবে।)');
      }
    }
  }

  Future<void> _loadAlt() async {
    if (_altTried || _ayahs == null) return;
    _altTried = true;
    try {
      final base = (context.read<RemoteHub>().sub('wbw')['baseUrl'] ?? 'https://api.quran.com/api/v4') as String;
      final r = await _q.loadTranslationById(widget.surah, 161, _ayahs!.length, base);
      if (mounted) setState(() => _alt = r);
    } catch (_) {
      // না পেলে মুহিউদ্দীন খানের অনুবাদই দেখানো হবে
    }
  }

  Future<void> _loadTranslit() async {
    // অ্যাপে বিল্ট-ইন উচ্চারণ থাকলে (৩০তম পারা) সেটাই দেখানো হয়; না থাকলে এডমিনের দেওয়া লিংক
    final built = _ayahs == null ? null : builtinTranslit(widget.surah, _ayahs!.length);
    if (built != null) {
      if (mounted) setState(() => _translit = built);
      return;
    }
    final cfg = context.read<RemoteHub>().sub('translit');
    if (cfg['enabled'] != true || _translit != null || _tlTried || _ayahs == null) return;
    _tlTried = true;
    try {
      final t = await _q.loadTranslit(widget.surah, _ayahs!.length, cfg);
      if (mounted) setState(() => _translit = t);
    } catch (e) {
      // উচ্চারণ না পেলে অংশটি লুকানো থাকবে; কারণ হেডারে ছোট করে দেখানো হয়
      if (mounted) setState(() => _tlError = e.toString().replaceAll('Exception: ', ''));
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
      if (!mounted) return;
      final au = context.read<AudioController>();
      // তিলাওয়াত চললে (যেকোনো সূরার) অডিওই "সর্বশেষ পঠিত" ঠিক করে; পেজের নিজে-নিজে স্ক্রল তা বদলায় না
      if (au.playing || DateTime.now().difference(au.lastActivity).inSeconds < 5) return;
      context.read<AppSettings>().setLastRead(widget.surah, _pending);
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
      String? bis;
      if (widget.surah != 1 && widget.surah != 9) {
        // সূরা ফাতিহার ১ম আয়াতই বিসমিল্লাহ — একই ক্বারীর সেই অডিও শুরুতে বাজানো হয়
        try {
          bis = (await _q.loadAudio(1, s.reciter)).first;
        } catch (_) {}
      }
      final hub = context.read<RemoteHub>();
      var reciterName = '';
      for (final r in hub.reciters) {
        if (r.id == s.reciter) reciterName = r.name;
      }
      // সূরা ফাতিহা শুরুর আগে আউযুবিল্লাহর অডিও (এডমিন প্যানেলে লিংক দিলে)
      final ist = '${hub.config['isteadhaAudio'] ?? ''}'.trim();
      if (widget.surah == 1 && zeroIndex == 0 && ist.isNotEmpty) bis = ist;
      await audio.playSurah(widget.surah, urls,
          start: zeroIndex, bismillahUrl: bis, surahName: meta.bn, reciterName: reciterName);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('অডিও লোড করা যায়নি। ইন্টারনেট দেখুন।')),
        );
      }
    }
  }

  /// এই সূরার তিলাওয়াত অফলাইনের জন্য নামানো — হেডারের বাটন থেকে
  void _openDownloadSheet() {
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 22),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              const IconBadge(Icons.download_for_offline_rounded, size: 40, gold: true),
              const SizedBox(width: 12),
              Expanded(child: Text('সূরা ${meta.bn} — অফলাইন', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800))),
            ]),
            const SizedBox(height: 10),
            Text('নির্বাচিত ক্বারীর পুরো তিলাওয়াত ফোনে জমা থাকবে, ইন্টারনেট ছাড়াই শুনতে পারবেন। সূরার লেখা একবার লোড হলে অফলাইনেও পড়া যায়।', style: TextStyle(fontSize: 13, color: ctx.softText, height: 1.5)),
            const SizedBox(height: 10),
            Center(child: _OfflineButton(surah: widget.surah, onDark: false)),
            const Divider(height: 26),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () {
                  Navigator.pop(ctx);
                  Navigator.push(context, MaterialPageRoute(builder: (_) => const DownloadScreen()));
                },
                icon: const Icon(Icons.library_add_check_rounded),
                label: const Text('একাধিক সূরা একসাথে নামান'),
              ),
            ),
          ]),
        ),
      ),
    );
  }

  /// লেখার আকার ও ফন্ট
  void _openTextPanel() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => Consumer<AppSettings>(
        builder: (ctx, st, _) => SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(18, 0, 18, 20),
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                const IconBadge(Icons.text_fields_rounded, size: 38, gold: true),
                const SizedBox(width: 10),
                const Expanded(child: Text('পাঠের সেটিংস', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800))),
                TextButton(onPressed: () => st.arabicSize = 44, child: const Text('ডিফল্ট ৪৪')),
              ]),
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  color: ctx.cardColor,
                  border: Border.all(color: Brand.gold.withOpacity(0.55)),
                ),
                child: Text('بِسْمِ ٱللَّهِ ٱلرَّحْمَٰنِ ٱلرَّحِيمِ', textAlign: TextAlign.center, textDirection: TextDirection.rtl, style: arabicStyle(st.arabicSize).copyWith(height: 1.8)),
              ),
              const SizedBox(height: 10),
              Row(children: [
                IconButton.filledTonal(tooltip: 'ছোট', onPressed: () => st.arabicSize = st.arabicSize - 2, icon: const Icon(Icons.text_decrease_rounded)),
                Expanded(
                  child: Slider(
                    value: st.arabicSize.clamp(22.0, 52.0).toDouble(),
                    min: 22,
                    max: 52,
                    divisions: 15,
                    label: bn(st.arabicSize.round()),
                    onChanged: (v) => st.arabicSize = v,
                  ),
                ),
                IconButton.filledTonal(tooltip: 'বড়', onPressed: () => st.arabicSize = st.arabicSize + 2, icon: const Icon(Icons.text_increase_rounded)),
                SizedBox(width: 34, child: Text(bn(st.arabicSize.round()), textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w800))),
              ]),
              const SizedBox(height: 6),
              Text('আরবি ফন্ট', style: TextStyle(fontWeight: FontWeight.w800, color: ctx.accent)),
              const SizedBox(height: 8),
              Wrap(spacing: 8, runSpacing: 8, children: [
                for (final o in ArabicFonts.options)
                  ChoiceChip(
                    label: Text(o.$2),
                    selected: st.arabicFont == o.$1,
                    onSelected: (_) => st.arabicFont = o.$1,
                  ),
              ]),
              const SizedBox(height: 4),
              Text('প্রথমবার নতুন ফন্ট নামাতে ইন্টারনেট লাগতে পারে।', style: TextStyle(fontSize: 12, color: ctx.softText)),
            ]),
          ),
        ),
      ),
    );
  }

  void _pickFont() {
    final st = context.read<AppSettings>();
    showModalBottomSheet(
      context: context,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 20),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('আরবি লেখার ফন্ট', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
            const SizedBox(height: 4),
            for (final o in ArabicFonts.options)
              ListTile(
                contentPadding: EdgeInsets.zero,
                onTap: () {
                  st.arabicFont = o.$1;
                  Navigator.pop(ctx);
                },
                leading: Icon(st.arabicFont == o.$1 ? Icons.radio_button_checked_rounded : Icons.radio_button_off_rounded),
                title: Text(o.$2, style: const TextStyle(fontWeight: FontWeight.w700)),
                subtitle: Text(o.$3),
              ),
            const Text('প্রথমবার নতুন ফন্ট নামাতে ইন্টারনেট লাগতে পারে।', style: TextStyle(fontSize: 12)),
          ]),
        ),
      ),
    );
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

    if (audio.isActive(widget.surah)) _wasActive = true;
    // এই সূরার তিলাওয়াত শেষ হয়ে অডিও পরের সূরায় গেলে পেজও পরের সূরায় চলে যাবে
    if (_wasActive && !_advanced && audio.surah == widget.surah + 1 && widget.surah < 114) {
      _advanced = true;
      final next = widget.surah + 1;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        if (ModalRoute.of(context)?.isCurrent != true) return;
        Navigator.of(context).pushReplacement(PageRouteBuilder(
          transitionDuration: const Duration(milliseconds: 350),
          pageBuilder: (_, __, ___) => ReaderScreen(surah: next),
          transitionsBuilder: (_, a, __, child) => FadeTransition(opacity: a, child: child),
        ));
      });
    }
    if (audio.isActive(widget.surah) && audio.index != _lastAudioIdx) {
      _lastAudioIdx = audio.index;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _scroll.isAttached) {
          _scroll.scrollTo(index: audio.index + 1, duration: const Duration(milliseconds: 450), alignment: 0.03);
        }
      });
    }
    if (_ayahs != null && wbwOn && s.showWords && _words == null) _loadWords();
    if (_segTried && _segFor != s.reciter) {
      _segTried = false;
      _segs = null;
    }
    if (_ayahs != null && s.readMode == 'word' && !_segTried) _loadSegs();
    if (_ayahs != null && s.trSource == 'taisirul' && _alt == null && !_altTried) _loadAlt();

    return Scaffold(
      appBar: AppBar(
        leadingWidth: 44,
        titleSpacing: 2,
        title: FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('সূরা ${meta.bn}', maxLines: 1, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
              Text('${meta.meccan ? 'মাক্কী' : 'মাদানী'} • ${bn(meta.ayahs)} আয়াত', maxLines: 1, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: context.softText)),
            ],
          ),
        ),
        actions: [
          for (final a in [
            (Icons.text_fields_rounded, 'লেখা ও ফন্ট', _openTextPanel, false),
            (Icons.download_for_offline_rounded, 'অফলাইন ডাউনলোড', _openDownloadSheet, false),
            (Icons.headphones_rounded, 'ক্বারী', _pickReciter, false),
            (Icons.alarm_add_rounded, 'এই সুরার অ্যালার্ম', () => Navigator.push(context, MaterialPageRoute(builder: (_) => SurahAlarmScreen(initialSurah: widget.surah))), true),
          ])
            IconButton(
              tooltip: a.$2,
              onPressed: a.$3,
              iconSize: 22,
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minWidth: 36, minHeight: 40),
              icon: Icon(a.$1, color: a.$4 ? Brand.gold : null),
            ),
          const SizedBox(width: 4),
        ],
      ),
      bottomNavigationBar: const Column(mainAxisSize: MainAxisSize.min, children: [MiniPlayer(openOnTap: false), AdSlot(slot: 'reader_bottom', sticky: true, safeBottom: true)]),
      body: Column(
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: Row(
              children: [
                for (final m in const [['ayah', 'আয়াত'], ['word', 'শব্দ'], ['page', 'পাঠ']])
                  Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: ChoiceChip(
                      label: Text(m[1]),
                      selected: s.readMode == m[0],
                      onSelected: (_) => s.readMode = m[0],
                    ),
                  ),
                const SizedBox(width: 4),
                if (wbwOn)
                  FilterChip(
                    label: const Text('শব্দার্থ'),
                    selected: s.showWords,
                    onSelected: (v) => s.showWords = v,
                  ),
                const SizedBox(width: 8),
                if (_translit != null)
                  FilterChip(
                    label: const Text('উচ্চারণ'),
                    selected: s.showTranslit,
                    onSelected: (v) => s.showTranslit = v,
                  ),
                const SizedBox(width: 8),
                FilterChip(
                  label: const Text('অনুবাদ'),
                  selected: s.showTranslation,
                  onSelected: (v) => s.showTranslation = v,
                ),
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

    if (s.readMode == 'page') {
      final spans = <InlineSpan>[];
      for (final a in ayahs) {
        spans.add(TextSpan(text: '${a.ar} '));
        spans.add(TextSpan(
          text: '\uFD3F${_arDigits(a.n)}\uFD3E ',
          style: const TextStyle(color: Brand.goldDeep, fontWeight: FontWeight.w700),
        ));
      }
      return ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        children: [
          _header(context, audio),
          Container(
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 20),
            decoration: BoxDecoration(
              color: context.cardColor,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: Brand.gold.withAlpha(90)),
            ),
            child: Text.rich(
              TextSpan(children: spans),
              textDirection: TextDirection.rtl,
              textAlign: TextAlign.justify,
              style: arabicStyle(s.arabicSize).copyWith(height: 2.3),
            ),
          ),
        ],
      );
    }

    final list = ScrollablePositionedList.builder(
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
            segs: _segs?[a.n],
            altText: (s.trSource == 'taisirul' && _alt != null && i - 1 < _alt!.length) ? _alt![i - 1] : null,
            translit: (_translit != null && i - 1 < _translit!.length && s.showTranslit && _translit![i - 1].isNotEmpty) ? _translit![i - 1] : null,
            highlighted: playingThis,
            playing: playingThis && audio.playing,
            wordMode: s.readMode == 'word',
            player: audio.player,
            onPlay: () => _play(i - 1),
          ),
        );
      },
    );
    return Stack(children: [
      list,
      Positioned.fill(
        child: _FastScroller(
          itemCount: ayahs.length + 1,
          positions: _positions,
          onJump: (i) => _scroll.jumpTo(index: i),
        ),
      ),
    ]);
  }

  Widget _header(BuildContext context, AudioController audio) {
    final showBis = widget.surah != 1 && widget.surah != 9;
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: Brand.heroGradient,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: (audio.isActive(widget.surah) && audio.index < 0) ? Brand.gold : Colors.transparent, width: 2),
      ),
      child: Column(
        children: [
          Text(meta.ar, style: arabicStyle(34, color: Brand.gold).copyWith(height: 1.4)),
          Text('সূরা ${meta.bn} — ${meta.meaning}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 16)),
          const SizedBox(height: 4),
          Text('${bn(meta.ayahs)} আয়াত • ${meta.meccan ? 'মাক্কী' : 'মাদানী'}', style: const TextStyle(color: Color(0xFFDCE8E3), fontSize: 12)),
          if (widget.surah == 1) ...[
            const Divider(color: Colors.white24, height: 24),
            Text('أَعُوذُ بِاللَّهِ مِنَ الشَّيْطَانِ الرَّجِيمِ',
                textDirection: TextDirection.rtl, style: arabicStyle(26, color: Colors.white).copyWith(height: 1.6)),
            const SizedBox(height: 4),
            const Text('আমি বিতাড়িত শয়তান থেকে আল্লাহর কাছে আশ্রয় চাই।',
                textAlign: TextAlign.center, style: TextStyle(color: Colors.white70, fontSize: 13)),
          ],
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
          const SizedBox(height: 8),
          const SpeedButton(),
          const SizedBox(height: 4),
          _OfflineButton(surah: widget.surah),
          const AdSlot(slot: 'reader_top'),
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
    this.segs,
    this.translit,
    this.altText,
    required this.highlighted,
    required this.playing,
    required this.wordMode,
    required this.player,
    required this.onPlay,
  });
  final bool wordMode;
  final AudioPlayer player;
  final int surah;
  final SurahMeta meta;
  final Ayah ayah;
  final List<WbwWord>? words;
  final List<List<int>>? segs;
  final String? translit;
  final String? altText;
  final bool highlighted, playing;
  final VoidCallback onPlay;

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppSettings>();
    final marked = s.isBookmarked(surah, ayah.n);
    final shareText = '${ayah.ar}\n\n${altText ?? ayah.bn}\n\n— সূরা ${meta.bn} ${bn(surah)}:${bn(ayah.n)}\n${AppInfo.shareLine}';
    return Container(
      decoration: BoxDecoration(
        color: context.cardColor,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: highlighted ? Brand.gold : Brand.hairline, width: highlighted ? 2 : 1),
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
              IconButton(
                onPressed: () => showModalBottomSheet(
                  context: context,
                  showDragHandle: true,
                  builder: (ctx) => SafeArea(
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                      ListTile(
                        leading: const IconBadge(Icons.notes_rounded, size: 40),
                        title: const Text('লেখা শেয়ার', style: TextStyle(fontWeight: FontWeight.w700)),
                        onTap: () {
                          Navigator.pop(ctx);
                          Share.share(shareText);
                        },
                      ),
                      ListTile(
                        leading: const IconBadge(Icons.image_rounded, size: 40, gold: true),
                        title: const Text('সুন্দর ছবি বানিয়ে শেয়ার', style: TextStyle(fontWeight: FontWeight.w700)),
                        subtitle: const Text('তিনটি ডিজাইন থেকে বেছে নিন'),
                        onTap: () {
                          Navigator.pop(ctx);
                          showAyahImageSheet(context, surahName: meta.bn, surah: surah, ayah: ayah.n, arabic: ayah.ar, translation: altText ?? ayah.bn);
                        },
                      ),
                    ]),
                  ),
                ),
                icon: const Icon(Icons.share_rounded, size: 20),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (wordMode || (words != null && words!.isNotEmpty))
            _wordsView(context, s)
          else
            Align(
              alignment: Alignment.centerRight,
              child: Text(ayah.ar, textDirection: TextDirection.rtl, textAlign: TextAlign.right, style: arabicStyle(s.arabicSize)),
            ),
          if (translit != null && translit!.trim().isNotEmpty) ...[
            const SizedBox(height: 12),
            TextBlock(
              label: 'উচ্চারণ',
              icon: Icons.record_voice_over_rounded,
              accent: context.isDark ? const Color(0xFF5EE0C0) : const Color(0xFF0B7A66),
              text: translit!.trim(),
              italic: true,
              fontSize: 16,
            ),
          ],
          if (s.showTranslation) ...[
            const SizedBox(height: 10),
            TextBlock(
              label: 'অনুবাদ',
              icon: Icons.translate_rounded,
              accent: context.isDark ? Brand.gold : Brand.goldDeep,
              text: altText ?? ayah.bn,
              fontSize: 16.5,
            ),
          ],
        ],
      ),
    );
  }

  /// শব্দ ধরে দেখানো; তিলাওয়াত চলার সময় (শব্দ-মোডে) বর্তমান শব্দ হাইলাইট হয়।
  /// সময়: আয়াতের অডিও-দৈর্ঘ্য শব্দের অক্ষর-সংখ্যা অনুপাতে ভাগ করা হয় (আনুমানিক)।
  Widget _wordsView(BuildContext context, AppSettings s) {
    final tokens = <String>[];
    final meanings = <String>[];
    if (words != null && words!.isNotEmpty) {
      for (final w in words!) {
        tokens.add(w.ar);
        meanings.add(w.meaning);
      }
    } else {
      for (final t in ayah.ar.split(RegExp(r'\s+'))) {
        if (t.trim().isEmpty) continue;
        tokens.add(t);
        meanings.add('');
      }
    }
    final showMeaning = words != null && words!.isNotEmpty && s.showWords;

    Widget make(int active) => Directionality(
          textDirection: TextDirection.rtl,
          child: Wrap(
            alignment: WrapAlignment.center,
            spacing: 10,
            runSpacing: 10,
            children: [
              for (var i = 0; i < tokens.length; i++)
                AnimatedContainer(
                  duration: const Duration(milliseconds: 60),
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: i == active ? Brand.gold.withAlpha(110) : Colors.transparent,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(tokens[i], style: arabicStyle(s.arabicSize * (showMeaning ? 0.78 : 0.95)).copyWith(height: 1.7)),
                      if (showMeaning) Text(meanings[i], style: TextStyle(fontSize: 11.5, color: context.softText)),
                    ],
                  ),
                ),
            ],
          ),
        );

    if (!(wordMode && highlighted && playing)) return make(-1);
    final weights = [for (final t in tokens) _weight(t)];
    final total = weights.fold<int>(0, (a, b) => a + b);
    return StreamBuilder<Duration>(
      stream: player.createPositionStream(minPeriod: const Duration(milliseconds: 30), maxPeriod: const Duration(milliseconds: 60)),
      builder: (context, snap) {
        final d = player.duration;
        // আসল শব্দ-সময় (Quran.com) থাকলে সেটাই; অডিও-দৈর্ঘ্য না মিললে আন্দাজি পদ্ধতি
        if (d != null && segs != null && segs!.isNotEmpty) {
          final lastEnd = segs!.last[2];
          final maxW = segs!.fold<int>(0, (m, e) => e[0] > m ? e[0] : m);
          final fits = d.inMilliseconds >= lastEnd - 250 &&
              d.inMilliseconds <= lastEnd + 1800 &&
              maxW <= tokens.length + 1 &&
              maxW >= tokens.length - 1;
          if (fits) {
            final pos = (snap.data ?? Duration.zero).inMilliseconds + 40;
            var wi = -1;
            for (final e in segs!) {
              if (e[1] <= pos) {
                wi = e[0] - 1;
              } else {
                break;
              }
            }
            if (wi >= tokens.length) wi = tokens.length - 1;
            return make(wi);
          }
        }
        if (d == null || d.inMilliseconds == 0 || total == 0) return make(-1);
        // সামান্য এগিয়ে ধরা (+১২০ms) এবং শেষের নীরবতা (~৩৫০ms) বাদ — যাতে হাইলাইট পিছিয়ে না পড়ে
        final spoken = (d.inMilliseconds - 350).clamp(300, d.inMilliseconds);
        final frac = (((snap.data ?? Duration.zero).inMilliseconds + 120) / spoken).clamp(0.0, 0.999);
        final target = frac * total;
        var acc = 0;
        var idx = tokens.length - 1;
        for (var i = 0; i < weights.length; i++) {
          acc += weights[i];
          if (target < acc) {
            idx = i;
            break;
          }
        }
        return make(idx);
      },
    );
  }

  static int _weight(String t) {
    // হরকত/চিহ্ন বাদ দিয়ে শুধু অক্ষর গোনা
    var n = 0;
    for (final r in t.runes) {
      final skip = (r >= 0x064B && r <= 0x065F) || r == 0x0670 || (r >= 0x06D6 && r <= 0x06ED);
      if (!skip) n++;
    }
    return n < 1 ? 1 : n;
  }
}

String _arDigits(int n) {
  const d = ['٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩'];
  return n.toString().split('').map((c) => d[int.parse(c)]).join();
}

/// অফলাইনের জন্য সূরার অডিও নামানো / মোছার বোতাম (বাজালে নিজে থেকেও নামে)।
class _OfflineButton extends StatefulWidget {
  const _OfflineButton({required this.surah, this.onDark = true});
  final int surah;
  final bool onDark;
  @override
  State<_OfflineButton> createState() => _OfflineButtonState();
}

class _OfflineButtonState extends State<_OfflineButton> {
  final _cache = AudioCache.instance;
  List<String>? _urls;
  bool _complete = false;
  bool _checking = false;

  @override
  void initState() {
    super.initState();
    _cache.addListener(_refresh);
    _refresh();
  }

  @override
  void dispose() {
    _cache.removeListener(_refresh);
    super.dispose();
  }

  String _reciterName() {
    final s = context.read<AppSettings>();
    for (final r in context.read<RemoteHub>().reciters) {
      if (r.id == s.reciter) return r.name;
    }
    return '';
  }

  String get _key => '${widget.surah}_${_reciterName()}';

  Future<void> _refresh() async {
    if (_checking || !mounted) return;
    _checking = true;
    try {
      final s = context.read<AppSettings>();
      _urls ??= await QuranService.instance.loadAudio(widget.surah, s.reciter);
      final c = await _cache.isComplete(_urls!);
      if (mounted) setState(() => _complete = c);
    } catch (_) {
      // নেট না থাকলে বোতাম দেখানো হবে, চাপলে আবার চেষ্টা হবে
    } finally {
      _checking = false;
    }
  }

  Future<void> _download() async {
    try {
      final s = context.read<AppSettings>();
      _urls ??= await QuranService.instance.loadAudio(widget.surah, s.reciter);
      await _cache.downloadSurah(_key, _urls!);
      await _refresh();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('ডাউনলোড করা যায়নি। ইন্টারনেট দেখুন।')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = _cache.progress[_key];
    if (p != null) {
      return Padding(
        padding: const EdgeInsets.only(top: 6),
        child: Column(
          children: [
            LinearProgressIndicator(value: p, color: Brand.gold, backgroundColor: widget.onDark ? Colors.white24 : Colors.black12, minHeight: 4),
            const SizedBox(height: 2),
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              Text('অডিও নামছে ${bn((p * 100).round())}%', style: TextStyle(color: widget.onDark ? Colors.white70 : context.softText, fontSize: 12)),
              const SizedBox(width: 8),
              TextButton.icon(
                style: TextButton.styleFrom(foregroundColor: Colors.redAccent.shade100, visualDensity: VisualDensity.compact, padding: const EdgeInsets.symmetric(horizontal: 8)),
                onPressed: () => _cache.cancel(_key),
                icon: const Icon(Icons.close_rounded, size: 16),
                label: const Text('বাতিল', style: TextStyle(fontSize: 12)),
              ),
            ]),
          ],
        ),
      );
    }
    if (_complete) {
      return TextButton.icon(
        style: TextButton.styleFrom(foregroundColor: widget.onDark ? Colors.white70 : context.accent),
        onPressed: () async {
          if (_urls != null) await _cache.deleteSurah(_urls!);
          await _refresh();
        },
        icon: const Icon(Icons.download_done_rounded, size: 18, color: Brand.gold),
        label: const Text('অফলাইনে আছে • মুছুন'),
      );
    }
    return TextButton.icon(
      style: TextButton.styleFrom(foregroundColor: widget.onDark ? Colors.white70 : context.accent),
      onPressed: _download,
      icon: const Icon(Icons.download_rounded, size: 18),
      label: const Text('অফলাইনের জন্য ডাউনলোড'),
    );
  }
}


/// দ্রুত স্ক্রলের হ্যান্ডেল: স্ক্রল করলে ফুটে ওঠে, টেনে ধরলে বড় বাবলে আয়াত নম্বর ও অগ্রগতি দেখায়।
class _FastScroller extends StatefulWidget {
  const _FastScroller({required this.itemCount, required this.positions, required this.onJump});
  final int itemCount;
  final ItemPositionsListener positions;
  final void Function(int) onJump;
  @override
  State<_FastScroller> createState() => _FastScrollerState();
}

class _FastScrollerState extends State<_FastScroller> {
  bool _drag = false, _active = false;
  double _f = 0;
  int _last = -1;
  Timer? _idle;

  static const double _h = 64;

  @override
  void initState() {
    super.initState();
    widget.positions.itemPositions.addListener(_onScroll);
  }

  @override
  void dispose() {
    widget.positions.itemPositions.removeListener(_onScroll);
    _idle?.cancel();
    super.dispose();
  }

  void _onScroll() {
    if (!mounted) return;
    if (!_active) setState(() => _active = true);
    _idle?.cancel();
    _idle = Timer(const Duration(milliseconds: 1800), () {
      if (mounted && !_drag) setState(() => _active = false);
    });
  }

  void _move(double nf) {
    final idx = (nf * (widget.itemCount - 1)).round();
    setState(() => _f = nf);
    if (idx != _last) {
      _last = idx;
      HapticFeedback.selectionClick();
      widget.onJump(idx);
    }
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, c) {
      const top = 10.0, bottom = 10.0;
      final trackH = c.maxHeight - top - bottom;
      if (trackH < 160 || widget.itemCount < 8) return const SizedBox.shrink();
      return ValueListenableBuilder<Iterable<ItemPosition>>(
        valueListenable: widget.positions.itemPositions,
        builder: (context, pos, _) {
          var cur = 0;
          if (pos.isNotEmpty) {
            cur = pos.map((e) => e.index).reduce((a, b) => a < b ? a : b);
            if (pos.any((e) => e.index == widget.itemCount - 1)) cur = widget.itemCount - 1;
          }
          final f = _drag ? _f : (widget.itemCount <= 1 ? 0.0 : cur / (widget.itemCount - 1));
          final y = top + f * (trackH - _h);
          final shown = _drag ? _last : cur;
          final total = widget.itemCount - 1;
          final show = _drag || _active;
          return Stack(children: [
            // ট্র্যাক
            Positioned(
              right: 9,
              top: top,
              bottom: bottom,
              width: 3,
              child: AnimatedOpacity(
                duration: const Duration(milliseconds: 250),
                opacity: show ? 1 : 0,
                child: Container(decoration: BoxDecoration(borderRadius: BorderRadius.circular(3), color: Brand.gold.withAlpha(45))),
              ),
            ),
            // বাবল
            Positioned(
              right: 52,
              top: y + _h / 2 - 34,
              child: IgnorePointer(
                child: AnimatedScale(
                  scale: _drag ? 1 : 0.6,
                  alignment: Alignment.centerRight,
                  duration: const Duration(milliseconds: 180),
                  curve: Curves.easeOutBack,
                  child: AnimatedOpacity(
                    duration: const Duration(milliseconds: 150),
                    opacity: _drag ? 1 : 0,
                    child: Container(
                      width: 128,
                      padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
                      decoration: BoxDecoration(
                        color: Brand.night.withAlpha(238),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: Brand.gold, width: 1.5),
                        boxShadow: [BoxShadow(color: Brand.gold.withAlpha(70), blurRadius: 18), const BoxShadow(color: Colors.black54, blurRadius: 10)],
                      ),
                      child: Column(mainAxisSize: MainAxisSize.min, children: [
                        Text(shown <= 0 ? 'শুরু' : bn(shown), style: const TextStyle(color: Brand.gold, fontWeight: FontWeight.w900, fontSize: 30, height: 1.1)),
                        Text(shown <= 0 ? 'সূরার পরিচিতি' : 'আয়াত  •  ${bn(total)} এর মধ্যে', textAlign: TextAlign.center, style: const TextStyle(color: Colors.white70, fontSize: 11)),
                        const SizedBox(height: 7),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: LinearProgressIndicator(value: f, minHeight: 4, color: Brand.gold, backgroundColor: Colors.white12),
                        ),
                      ]),
                    ),
                  ),
                ),
              ),
            ),
            // হ্যান্ডেল
            Positioned(
              right: 0,
              top: y,
              width: 48,
              height: _h,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onVerticalDragStart: (_) {
                  _idle?.cancel();
                  HapticFeedback.mediumImpact();
                  setState(() {
                    _drag = true;
                    _active = true;
                    _f = f;
                    _last = cur;
                  });
                },
                onVerticalDragUpdate: (d) => _move((_f + d.delta.dy / (trackH - _h)).clamp(0.0, 1.0)),
                onVerticalDragEnd: (_) {
                  setState(() => _drag = false);
                  _onScroll();
                },
                onVerticalDragCancel: () {
                  setState(() => _drag = false);
                  _onScroll();
                },
                child: Align(
                  alignment: Alignment.centerRight,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    curve: Curves.easeOutCubic,
                    width: _drag ? 34 : (show ? 26 : 6),
                    height: _drag ? _h : (show ? _h - 8 : _h - 20),
                    margin: EdgeInsets.only(right: show ? 4 : 5),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFFF6D98A), Color(0xFFD9A441)]),
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [BoxShadow(color: Brand.gold.withAlpha(_drag ? 140 : 70), blurRadius: _drag ? 16 : 8), const BoxShadow(color: Colors.black45, blurRadius: 4, offset: Offset(0, 1))],
                    ),
                    child: show
                        ? Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                            const Icon(Icons.keyboard_arrow_up_rounded, size: 18, color: Brand.night),
                            Container(width: 12, height: 2, margin: const EdgeInsets.symmetric(vertical: 1), decoration: BoxDecoration(color: Brand.night.withAlpha(150), borderRadius: BorderRadius.circular(2))),
                            Container(width: 12, height: 2, margin: const EdgeInsets.only(bottom: 1), decoration: BoxDecoration(color: Brand.night.withAlpha(150), borderRadius: BorderRadius.circular(2))),
                            const Icon(Icons.keyboard_arrow_down_rounded, size: 18, color: Brand.night),
                          ])
                        : null,
                  ),
                ),
              ),
            ),
          ]);
        },
      );
    });
  }
}
