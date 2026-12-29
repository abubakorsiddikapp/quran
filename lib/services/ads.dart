import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import '../core/theme.dart';
import 'remote.dart';

/// অ্যাপের যেসব জায়গায় অ্যাড বসানো যায় — এডমিন প্যানেল থেকে প্রতিটির ধরন বদলানো যায়।
const kAdSlotKeys = <String>[
  'tab_home', 'tab_quran', 'tab_hadith', 'tab_qa', 'tab_more',
  'home_top', 'home_mid', 'home_bottom',
  'quran_inline', 'reader_top', 'reader_bottom',
  'hub_top', 'hub_bottom',
  'prayer_bottom', 'tasbih_bottom', 'hajj_bottom', 'zakat_bottom', 'calendar_bottom',
];

class AdsService {
  static bool ready = false;
  static int _opens = 0;
  static InterstitialAd? _inter;
  static DateTime? _lastInter;
  static DateTime? _pausedAt, _lastAppOpen;
  static AppOpenAd? _appOpen;
  static DateTime? adFreeUntil;
  static final ValueNotifier<int> tick = ValueNotifier<int>(0);
  static RemoteHub? _hub;
  static _Life? _life;

  static bool get adFree => adFreeUntil != null && DateTime.now().isBefore(adFreeUntil!);

  static Future<void> init([RemoteHub? hub]) async {
    _hub = hub;
    try {
      final p = await SharedPreferences.getInstance();
      final ms = p.getInt('adFreeUntil') ?? 0;
      if (ms > DateTime.now().millisecondsSinceEpoch) adFreeUntil = DateTime.fromMillisecondsSinceEpoch(ms);
    } catch (_) {}
    try {
      await MobileAds.instance.initialize();
      ready = true;
      _life ??= _Life();
      WidgetsBinding.instance.addObserver(_life!);
      tick.value++;
    } catch (_) {}
  }

  static Map<String, dynamic> _ads(RemoteHub hub) => hub.sub('ads');
  static int _int(dynamic v, int d) => v is num ? v.toInt() : (int.tryParse('${v ?? ''}') ?? d);

  /// একটি স্লটের সেটিং: type = off | banner | rect | native | native_large | house
  static Map<String, dynamic> slotCfg(RemoteHub hub, String key) {
    final ads = _ads(hub);
    final slots = ads['slots'];
    if (slots is Map && slots[key] is Map) {
      final m = slots[key] as Map;
      return {'type': '${m['type'] ?? 'off'}', 'every': _int(m['every'], 0)};
    }
    if (key.startsWith('tab_')) {
      final screens = ((ads['screens'] as List?) ?? []).cast<dynamic>();
      return {'type': screens.contains(key.substring(4)) ? 'banner' : 'off', 'every': 0};
    }
    return {'type': 'off', 'every': 0};
  }

  /// তালিকার ভেতরে কত আইটেম পরপর অ্যাড (০ = দেখাবে না)
  static int inlineEvery(RemoteHub hub, String slot) {
    if (adFree || _ads(hub)['enabled'] != true) return 0;
    final c = slotCfg(hub, slot);
    if (c['type'] == 'off') return 0;
    final e = c['every'] as int;
    return e <= 0 ? 8 : e;
  }

  static int inlineCount(int total, int every) => every <= 0 ? total : total + total ~/ every;
  static bool isInlineAd(int i, int every) => every > 0 && (i + 1) % (every + 1) == 0;
  static int inlineItem(int i, int every) => every <= 0 ? i : i - (i + 1) ~/ (every + 1);

  /// নিজস্ব (হাউস) বিজ্ঞাপনের তালিকা, এই স্লটের জন্য প্রযোজ্য ও চালু ও মেয়াদ থাকা
  static List<Map<String, dynamic>> houseFor(RemoteHub hub, String slot) {
    final l = _ads(hub)['houseList'];
    if (l is! List) return [];
    final now = DateTime.now();
    final out = <Map<String, dynamic>>[];
    for (final e in l) {
      if (e is! Map) continue;
      final m = Map<String, dynamic>.from(e);
      if (m['active'] == false) continue;
      final until = DateTime.tryParse('${m['until'] ?? ''}');
      if (until != null && now.isAfter(until.add(const Duration(days: 1)))) continue;
      final slots = '${m['slots'] ?? ''}'.split(RegExp(r'[,\s]+')).where((x) => x.isNotEmpty).toList();
      if (slots.isNotEmpty && !slots.contains('all') && !slots.contains(slot)) continue;
      if ('${m['title'] ?? ''}'.isEmpty && '${m['imageUrl'] ?? ''}'.isEmpty) continue;
      out.add(m);
    }
    return out;
  }

  // ---------- ফুলস্ক্রিন (Interstitial) ----------
  static void preloadInterstitial(RemoteHub hub) {
    final ads = _ads(hub);
    if (!ready || ads['enabled'] != true || adFree || _inter != null) return;
    InterstitialAd.load(
      adUnitId: '${ads['interstitialUnitId'] ?? testInterstitial}',
      request: const AdRequest(),
      adLoadCallback: InterstitialAdLoadCallback(onAdLoaded: (ad) => _inter = ad, onAdFailedToLoad: (_) {}),
    );
  }

  /// সূরা খোলার সময় — প্রতি N বার (এডমিন ঠিক করে), দুইবারের মাঝে ন্যূনতম বিরতি মেনে।
  static void maybeInterstitial(RemoteHub hub) {
    final ads = _ads(hub);
    if (!ready || ads['enabled'] != true || adFree) return;
    final every = _int(ads['interstitialEvery'], 0);
    if (every <= 0) return;
    _opens++;
    if (_opens <= _int(ads['interstitialSkipFirst'], 0)) {
      preloadInterstitial(hub);
      return;
    }
    if (_opens % every != 0) {
      preloadInterstitial(hub);
      return;
    }
    final gap = _int(ads['interstitialMinGapSec'], 90);
    if (_lastInter != null && DateTime.now().difference(_lastInter!).inSeconds < gap) return;
    final ad = _inter;
    if (ad == null) {
      preloadInterstitial(hub);
      return;
    }
    _inter = null;
    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (a) {
        a.dispose();
        preloadInterstitial(hub);
      },
      onAdFailedToShowFullScreenContent: (a, e) {
        a.dispose();
        preloadInterstitial(hub);
      },
    );
    _lastInter = DateTime.now();
    ad.show();
  }

  // ---------- অ্যাপ ওপেন অ্যাড ----------
  static void _loadAppOpen(RemoteHub hub) {
    final ads = _ads(hub);
    if (_appOpen != null) return;
    AppOpenAd.load(
      adUnitId: '${ads['appOpenUnitId'] ?? testAppOpen}',
      request: const AdRequest(),
      adLoadCallback: AppOpenAdLoadCallback(onAdLoaded: (ad) => _appOpen = ad, onAdFailedToLoad: (_) {}),
    );
  }

  static void _onResumed() {
    final hub = _hub;
    if (hub == null || !ready || adFree) return;
    final ads = _ads(hub);
    if (ads['enabled'] != true || ads['appOpenEnabled'] != true) return;
    final away = _pausedAt == null ? 0 : DateTime.now().difference(_pausedAt!).inSeconds;
    final cool = _int(ads['appOpenCooldownMin'], 30);
    final okCool = _lastAppOpen == null || DateTime.now().difference(_lastAppOpen!).inMinutes >= cool;
    final ad = _appOpen;
    // অনুমতি-ডায়ালগ/ছোট বিরতিতে দেখাবে না: অন্তত ২০ সেকেন্ড ব্যাকগ্রাউন্ডে থাকলে
    if (ad != null && away >= 20 && okCool) {
      _appOpen = null;
      _lastAppOpen = DateTime.now();
      ad.fullScreenContentCallback = FullScreenContentCallback(
        onAdDismissedFullScreenContent: (a) {
          a.dispose();
          _loadAppOpen(hub);
        },
        onAdFailedToShowFullScreenContent: (a, e) {
          a.dispose();
          _loadAppOpen(hub);
        },
      );
      ad.show();
    } else {
      _loadAppOpen(hub);
    }
  }

  // ---------- রিওয়ার্ডেড: ভিডিও দেখে বিজ্ঞাপনমুক্ত ----------
  static Future<void> _grant(int minutes) async {
    adFreeUntil = DateTime.now().add(Duration(minutes: minutes));
    tick.value++;
    try {
      final p = await SharedPreferences.getInstance();
      await p.setInt('adFreeUntil', adFreeUntil!.millisecondsSinceEpoch);
    } catch (_) {}
  }

  static Future<void> showAdFreeSheet(BuildContext context, RemoteHub hub) async {
    final ads = _ads(hub);
    final minutes = _int(ads['adFreeMinutes'], 30);
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (c) => _AdFreeSheet(hub: hub, minutes: minutes),
    );
  }

  static Future<bool> _watchRewarded(RemoteHub hub, int minutes) {
    final done = Completer<bool>();
    final ads = _ads(hub);
    RewardedAd.load(
      adUnitId: '${ads['rewardedUnitId'] ?? testRewarded}',
      request: const AdRequest(),
      rewardedAdLoadCallback: RewardedAdLoadCallback(
        onAdLoaded: (ad) {
          var earned = false;
          ad.fullScreenContentCallback = FullScreenContentCallback(
            onAdDismissedFullScreenContent: (a) {
              a.dispose();
              if (!done.isCompleted) done.complete(earned);
            },
            onAdFailedToShowFullScreenContent: (a, e) {
              a.dispose();
              if (!done.isCompleted) done.complete(false);
            },
          );
          ad.show(onUserEarnedReward: (_, __) {
            earned = true;
            _grant(minutes);
          });
        },
        onAdFailedToLoad: (_) {
          if (!done.isCompleted) done.complete(false);
        },
      ),
    );
    return done.future;
  }
}

class _Life with WidgetsBindingObserver {
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) {
      AdsService._pausedAt = DateTime.now();
    } else if (state == AppLifecycleState.resumed) {
      AdsService._onResumed();
    }
  }
}

class _AdFreeSheet extends StatefulWidget {
  const _AdFreeSheet({required this.hub, required this.minutes});
  final RemoteHub hub;
  final int minutes;
  @override
  State<_AdFreeSheet> createState() => _AdFreeSheetState();
}

class _AdFreeSheetState extends State<_AdFreeSheet> {
  bool _busy = false;
  String _msg = '';

  Future<void> _go() async {
    setState(() {
      _busy = true;
      _msg = '';
    });
    final ok = await AdsService._watchRewarded(widget.hub, widget.minutes);
    if (!mounted) return;
    if (ok) {
      Navigator.pop(context);
    } else {
      setState(() {
        _busy = false;
        _msg = 'এখন ভিডিও পাওয়া যায়নি বা সম্পূর্ণ দেখা হয়নি। একটু পরে আবার চেষ্টা করুন।';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.all(12),
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(26),
        color: context.isDark ? const Color(0xFF0F2E25) : Colors.white,
        border: Border.all(color: Brand.gold.withAlpha(150)),
      ),
      child: SafeArea(
        top: false,
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(width: 42, height: 4, decoration: BoxDecoration(color: Brand.gold.withAlpha(120), borderRadius: BorderRadius.circular(4))),
          const SizedBox(height: 16),
          Container(
            width: 64,
            height: 64,
            decoration: const BoxDecoration(shape: BoxShape.circle, gradient: Brand.goldGradient),
            child: const Icon(Icons.workspace_premium_rounded, size: 34, color: Brand.night),
          ),
          const SizedBox(height: 12),
          const Text('বিজ্ঞাপন ছাড়া ব্যবহার করুন', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
          const SizedBox(height: 6),
          Text('একটি ছোট ভিডিও বিজ্ঞাপন শেষ পর্যন্ত দেখলে পরের ${widget.minutes} মিনিট অ্যাপে কোনো বিজ্ঞাপন আসবে না। এই বিজ্ঞাপনের আয় থেকেই অ্যাপটি বিনামূল্যে চালু আছে — আপনার সহযোগিতার জন্য ধন্যবাদ।',
              textAlign: TextAlign.center, style: TextStyle(height: 1.5, color: context.softText)),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              style: FilledButton.styleFrom(backgroundColor: Brand.gold, foregroundColor: Brand.night, padding: const EdgeInsets.symmetric(vertical: 14)),
              onPressed: _busy ? null : _go,
              icon: _busy ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Brand.night)) : const Icon(Icons.play_circle_fill_rounded),
              label: Text(_busy ? 'ভিডিও লোড হচ্ছে...' : 'ভিডিও দেখুন', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
            ),
          ),
          if (_msg.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 10), child: Text(_msg, textAlign: TextAlign.center, style: const TextStyle(color: Color(0xFFE57373), fontSize: 12.5))),
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('এখন না')),
        ]),
      ),
    );
  }
}

/// যেকোনো জায়গায় বসানোর অ্যাড-স্লট। ধরন (ব্যানার/নেটিভ/নিজস্ব...) এডমিন ঠিক করে; বন্ধ থাকলে কোনো জায়গা নেয় না।
class AdSlot extends StatefulWidget {
  const AdSlot({super.key, required this.slot, this.sticky = false, this.safeBottom = false, this.margin});
  final String slot;
  final bool sticky, safeBottom;
  final EdgeInsets? margin;
  @override
  State<AdSlot> createState() => _AdSlotState();
}

class _AdSlotState extends State<AdSlot> {
  bool _failed = false;
  final int _pick = math.Random().nextInt(1 << 20);

  @override
  Widget build(BuildContext context) {
    final hub = context.watch<RemoteHub>();
    return ValueListenableBuilder<int>(
      valueListenable: AdsService.tick,
      builder: (context, _, __) {
        const none = SizedBox.shrink();
        if (AdsService.adFree) return none;
        final ads = hub.sub('ads');
        if (ads['enabled'] != true) return none;
        final cfg = AdsService.slotCfg(hub, widget.slot);
        final type = cfg['type'] as String;
        if (type == 'off') return none;
        final houses = AdsService.houseFor(hub, widget.slot);
        final fallback = ads['houseFallback'] != false && houses.isNotEmpty;
        Widget house() => _HouseBox(item: houses[_pick % houses.length], sticky: widget.sticky, hub: hub);
        Widget child;
        if (type == 'house') {
          child = houses.isEmpty ? none : house();
        } else if (!AdsService.ready || _failed) {
          child = fallback ? house() : none;
        } else if (type == 'native' || type == 'native_large') {
          child = _NativeBox(
            key: ValueKey('n${ads['nativeUnitId']}'),
            unit: '${ads['nativeUnitId'] ?? testNative}',
            large: type == 'native_large',
            sticky: widget.sticky,
            hub: hub,
            onFail: () {
              if (mounted) setState(() => _failed = true);
            },
          );
        } else {
          child = _BannerBox(
            key: ValueKey('b${ads['bannerUnitId']}$type'),
            unit: '${ads['bannerUnitId'] ?? testBanner}',
            rect: type == 'rect',
            sticky: widget.sticky,
            hub: hub,
            onFail: () {
              if (mounted) setState(() => _failed = true);
            },
          );
        }
        final m = widget.margin ?? (widget.sticky ? EdgeInsets.zero : const EdgeInsets.symmetric(vertical: 6));
        if (identical(child, none)) return none;
        return Padding(padding: widget.safeBottom ? m.add(EdgeInsets.only(bottom: MediaQuery.of(context).padding.bottom)) : m, child: child);
      },
    );
  }
}

/// অ্যাডের চারপাশের প্রিমিয়াম ফ্রেম: "বিজ্ঞাপন" লেবেল + (চালু থাকলে) "বিজ্ঞাপন সরান" লিংক।
class _Chrome extends StatelessWidget {
  const _Chrome({required this.child, required this.sticky, required this.hub});
  final Widget child;
  final bool sticky;
  final RemoteHub hub;
  @override
  Widget build(BuildContext context) {
    final ads = hub.sub('ads');
    final canRemove = ads['rewardedEnabled'] == true && AdsService.ready;
    final label = '${ads['label'] ?? 'বিজ্ঞাপন'}';
    final head = Row(children: [
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
        decoration: BoxDecoration(borderRadius: BorderRadius.circular(6), color: Brand.gold.withAlpha(36)),
        child: Text(label, style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: context.softText)),
      ),
      const Spacer(),
      if (canRemove)
        GestureDetector(
          onTap: () => AdsService.showAdFreeSheet(context, hub),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(Icons.workspace_premium_rounded, size: 13, color: context.accent),
            const SizedBox(width: 3),
            Text('বিজ্ঞাপন সরান', style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, color: context.accent)),
          ]),
        ),
    ]);
    if (sticky) {
      return Container(
        decoration: BoxDecoration(
          color: Theme.of(context).scaffoldBackgroundColor,
          border: Border(top: BorderSide(color: Brand.gold.withAlpha(70))),
        ),
        padding: const EdgeInsets.fromLTRB(12, 4, 12, 4),
        child: Column(mainAxisSize: MainAxisSize.min, children: [head, const SizedBox(height: 3), Center(child: child)]),
      );
    }
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 4),
      padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        color: context.isDark ? Colors.white.withAlpha(10) : Colors.black.withAlpha(8),
        border: Border.all(color: Brand.gold.withAlpha(60)),
      ),
      child: Column(mainAxisSize: MainAxisSize.min, children: [head, const SizedBox(height: 6), Center(child: child)]),
    );
  }
}

class _BannerBox extends StatefulWidget {
  const _BannerBox({super.key, required this.unit, required this.rect, required this.sticky, required this.hub, required this.onFail});
  final String unit;
  final bool rect, sticky;
  final RemoteHub hub;
  final VoidCallback onFail;
  @override
  State<_BannerBox> createState() => _BannerBoxState();
}

class _BannerBoxState extends State<_BannerBox> {
  BannerAd? _ad;
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    _load(MediaQuery.of(context).size.width);
  }

  Future<void> _load(double screenW) async {
    AdSize size;
    if (widget.rect) {
      size = AdSize.mediumRectangle;
    } else {
      final w = (screenW - (widget.sticky ? 24 : 48)).truncate();
      size = (await AdSize.getCurrentOrientationAnchoredAdaptiveBannerAdSize(w)) ?? AdSize.banner;
    }
    if (!mounted) return;
    final ad = BannerAd(
      adUnitId: widget.unit,
      size: size,
      request: const AdRequest(),
      listener: BannerAdListener(
        onAdLoaded: (a) {
          if (mounted) {
            setState(() => _ad = a as BannerAd);
          } else {
            a.dispose();
          }
        },
        onAdFailedToLoad: (a, e) {
          a.dispose();
          widget.onFail();
        },
      ),
    );
    ad.load();
  }

  @override
  void dispose() {
    _ad?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ad = _ad;
    if (ad == null) return const SizedBox.shrink();
    return _Chrome(
      sticky: widget.sticky,
      hub: widget.hub,
      child: SizedBox(width: ad.size.width.toDouble(), height: ad.size.height.toDouble(), child: AdWidget(ad: ad)),
    );
  }
}

class _NativeBox extends StatefulWidget {
  const _NativeBox({super.key, required this.unit, required this.large, required this.sticky, required this.hub, required this.onFail});
  final String unit;
  final bool large, sticky;
  final RemoteHub hub;
  final VoidCallback onFail;
  @override
  State<_NativeBox> createState() => _NativeBoxState();
}

class _NativeBoxState extends State<_NativeBox> {
  NativeAd? _ad;
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    final dark = context.isDark;
    final bg = dark ? const Color(0xFF123A2F) : Colors.white;
    final fg = dark ? Colors.white : const Color(0xFF14231E);
    final soft = dark ? const Color(0xFFDCE8E3) : const Color(0xFF3F4F49);
    final ad = NativeAd(
      adUnitId: widget.unit,
      request: const AdRequest(),
      nativeTemplateStyle: NativeTemplateStyle(
        templateType: widget.large ? TemplateType.medium : TemplateType.small,
        mainBackgroundColor: bg,
        cornerRadius: 14,
        callToActionTextStyle: NativeTemplateTextStyle(textColor: Brand.night, backgroundColor: Brand.gold, style: NativeTemplateFontStyle.bold, size: 14),
        primaryTextStyle: NativeTemplateTextStyle(textColor: fg, style: NativeTemplateFontStyle.bold, size: 15),
        secondaryTextStyle: NativeTemplateTextStyle(textColor: soft, style: NativeTemplateFontStyle.normal, size: 12),
        tertiaryTextStyle: NativeTemplateTextStyle(textColor: soft, style: NativeTemplateFontStyle.normal, size: 12),
      ),
      listener: NativeAdListener(
        onAdLoaded: (a) {
          if (mounted) {
            setState(() => _ad = a as NativeAd);
          } else {
            a.dispose();
          }
        },
        onAdFailedToLoad: (a, e) {
          a.dispose();
          widget.onFail();
        },
      ),
    );
    ad.load();
  }

  @override
  void dispose() {
    _ad?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ad = _ad;
    if (ad == null) return const SizedBox.shrink();
    return _Chrome(
      sticky: widget.sticky,
      hub: widget.hub,
      child: ConstrainedBox(
        constraints: BoxConstraints(minWidth: 280, maxWidth: 420, minHeight: widget.large ? 320 : 90, maxHeight: widget.large ? 400 : 120),
        child: AdWidget(ad: ad),
      ),
    );
  }
}

/// এডমিনের নিজস্ব/প্রচারমূলক বিজ্ঞাপন (ছবি + লেখা + বাটন) — AdMob ছাড়াও বসানো যায়, AdMob না এলে বিকল্প হিসেবেও।
class _HouseBox extends StatelessWidget {
  const _HouseBox({required this.item, required this.sticky, required this.hub});
  final Map<String, dynamic> item;
  final bool sticky;
  final RemoteHub hub;

  Future<void> _open() async {
    final link = '${item['link'] ?? ''}'.trim();
    if (link.isEmpty) return;
    try {
      await launchUrl(Uri.parse(link), mode: LaunchMode.externalApplication);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final img = '${item['imageUrl'] ?? ''}'.trim();
    final title = '${item['title'] ?? ''}';
    final text = '${item['text'] ?? ''}';
    final btn = '${item['button'] ?? ''}'.trim();
    final hasLink = '${item['link'] ?? ''}'.trim().isNotEmpty;
    Widget card = GestureDetector(
      onTap: hasLink ? _open : null,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Container(
          decoration: BoxDecoration(
            gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFF1B5E4D), Color(0xFF0B2A21)]),
            border: Border.all(color: Brand.gold.withAlpha(90)),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            if (img.isNotEmpty && !sticky)
              AspectRatio(
                aspectRatio: 16 / 7,
                child: Image.network(
                  img,
                  fit: BoxFit.cover,
                  loadingBuilder: (c, w, p) => p == null ? w : Container(color: Colors.black12),
                  errorBuilder: (c, e, s) => const SizedBox.shrink(),
                ),
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
              child: Row(children: [
                if (img.isNotEmpty && sticky)
                  Padding(
                    padding: const EdgeInsets.only(right: 10),
                    child: ClipRRect(borderRadius: BorderRadius.circular(10), child: Image.network(img, width: 42, height: 42, fit: BoxFit.cover, errorBuilder: (c, e, s) => const SizedBox.shrink())),
                  ),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    if (title.isNotEmpty) Text(title, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 15)),
                    if (text.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 2), child: Text(text, maxLines: sticky ? 1 : 3, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Color(0xFFDCE8E3), fontSize: 12.5, height: 1.35))),
                  ]),
                ),
                if (btn.isNotEmpty && hasLink) ...[
                  const SizedBox(width: 10),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(borderRadius: BorderRadius.circular(20), color: Brand.gold),
                    child: Text(btn, style: const TextStyle(color: Brand.night, fontWeight: FontWeight.w900, fontSize: 12.5)),
                  ),
                ],
              ]),
            ),
          ]),
        ),
      ),
    );
    return _Chrome(sticky: sticky, hub: hub, child: card);
  }
}
