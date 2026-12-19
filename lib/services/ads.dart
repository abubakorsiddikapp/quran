import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:provider/provider.dart';
import 'remote.dart';

class AdsService {
  static bool ready = false;
  static int _opens = 0;
  static InterstitialAd? _inter;

  static Future<void> init() async {
    try {
      await MobileAds.instance.initialize();
      ready = true;
    } catch (_) {}
  }

  /// সূরা খোলার সময় প্রতি N বার পর ফুলস্ক্রিন অ্যাড (এডমিন চালু করলে)।
  static void maybeInterstitial(RemoteHub hub) {
    final ads = hub.sub('ads');
    if (!ready || ads['enabled'] != true) return;
    final every = ((ads['interstitialEvery'] ?? 0) as num).toInt();
    if (every <= 0) return;
    _opens++;
    if (_opens % every != 0) return;
    InterstitialAd.load(
      adUnitId: (ads['interstitialUnitId'] ?? testInterstitial) as String,
      request: const AdRequest(),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (ad) {
          _inter = ad;
          ad.fullScreenContentCallback = FullScreenContentCallback(
            onAdDismissedFullScreenContent: (a) {
              a.dispose();
              _inter = null;
            },
            onAdFailedToShowFullScreenContent: (a, e) {
              a.dispose();
              _inter = null;
            },
          );
          ad.show();
        },
        onAdFailedToLoad: (_) {},
      ),
    );
  }
}

/// নির্দিষ্ট স্ক্রিনের নিচে ব্যানার অ্যাড — কোন স্ক্রিনে দেখাবে তা এডমিন ঠিক করে।
class BannerAdWidget extends StatefulWidget {
  const BannerAdWidget({super.key, required this.screen});
  final String screen;

  @override
  State<BannerAdWidget> createState() => _BannerAdWidgetState();
}

class _BannerAdWidgetState extends State<BannerAdWidget> {
  BannerAd? _ad;
  String? _loadedFor;

  void _load(String unit) {
    _ad?.dispose();
    _ad = null;
    _loadedFor = unit;
    final ad = BannerAd(
      adUnitId: unit,
      size: AdSize.banner,
      request: const AdRequest(),
      listener: BannerAdListener(
        onAdLoaded: (a) {
          if (mounted) setState(() => _ad = a as BannerAd);
        },
        onAdFailedToLoad: (a, e) => a.dispose(),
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
    final hub = context.watch<RemoteHub>();
    final ads = hub.sub('ads');
    final screens = ((ads['screens'] as List?) ?? []).cast<dynamic>();
    final on = AdsService.ready && ads['enabled'] == true && screens.contains(widget.screen);
    if (!on) return const SizedBox.shrink();
    final unit = (ads['bannerUnitId'] ?? testBanner) as String;
    if (_loadedFor != unit) {
      _loadedFor = unit;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _load(unit);
      });
    }
    if (_ad == null) return const SizedBox.shrink();
    return SizedBox(
      width: double.infinity,
      height: _ad!.size.height.toDouble(),
      child: Center(child: SizedBox(width: _ad!.size.width.toDouble(), child: AdWidget(ad: _ad!))),
    );
  }
}
