import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:geolocator/geolocator.dart';
import 'package:provider/provider.dart';
import '../core/theme.dart';
import '../services/prayer_service.dart';

/// নোটিফিকেশন ও লোকেশনের অনুমতি না দেওয়া পর্যন্ত অ্যাপের ভেতরে ঢোকা যায় না।
/// (সিস্টেমের ডায়ালগে "Don't allow" বাটন অ্যাপ সরাতে পারে না — তাই অনুমতি না দিলে এই পেজেই থাকতে হবে।)
class PermissionGate extends StatefulWidget {
  const PermissionGate({super.key, required this.child});
  final Widget child;
  @override
  State<PermissionGate> createState() => _PermissionGateState();
}

class _PermissionGateState extends State<PermissionGate> with WidgetsBindingObserver {
  bool? notif, gps, loc;
  bool busy = false;
  bool passed = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _check();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && !passed) _check();
  }

  AndroidFlutterLocalNotificationsPlugin? get _an =>
      FlutterLocalNotificationsPlugin().resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();

  Future<void> _check() async {
    bool n = true, g = true, l = true;
    try {
      n = await _an?.areNotificationsEnabled() ?? true;
    } catch (_) {}
    try {
      g = await Geolocator.isLocationServiceEnabled();
    } catch (_) {}
    try {
      final p = await Geolocator.checkPermission();
      l = p == LocationPermission.always || p == LocationPermission.whileInUse;
    } catch (_) {}
    if (!mounted) return;
    setState(() {
      notif = n;
      gps = g;
      loc = l;
    });
    if (n && g && l && !passed) _pass(refresh: true);
  }

  void _pass({required bool refresh}) {
    passed = true;
    if (refresh) {
      // অনুমতি পাওয়ার পর লোকেশন ও নামাজ/আজানের সময়সূচি নতুন করে বসানো
      final p = context.read<PrayerService>();
      p.refreshLocation();
      p.scheduleAll();
    }
    if (mounted) setState(() {});
  }

  /// ১) নোটিফিকেশন অনুমতি — ডায়ালগ না এলে (বারবার না করে দিলে) সেটিংস খোলে।
  Future<void> _askNotif() async {
    final t = Stopwatch()..start();
    try {
      await _an?.requestNotificationsPermission();
    } catch (_) {}
    final ok = await _an?.areNotificationsEnabled() ?? true;
    if (!ok && t.elapsedMilliseconds < 400) await Geolocator.openAppSettings();
  }

  /// ২) ফোনের লোকেশন (GPS) চালু করা
  Future<void> _askGps() async {
    await Geolocator.openLocationSettings();
  }

  /// ৩) লোকেশনের অনুমতি
  Future<void> _askLoc() async {
    final before = await Geolocator.checkPermission();
    if (before == LocationPermission.deniedForever) {
      await Geolocator.openAppSettings();
      return;
    }
    final t = Stopwatch()..start();
    final after = await Geolocator.requestPermission();
    if (after == LocationPermission.deniedForever || (after == LocationPermission.denied && t.elapsedMilliseconds < 400)) {
      await Geolocator.openAppSettings();
    }
  }

  Future<void> _run(Future<void> Function() f) async {
    if (busy) return;
    setState(() => busy = true);
    try {
      await f();
    } catch (_) {}
    await _check();
    if (mounted) setState(() => busy = false);
  }

  /// হলুদ বাটন: যেটা বাকি আছে সেটার পপআপ — প্রতিবার ট্যাপে আবার আসবে।
  Future<void> _next() async {
    if (notif != true) return _run(_askNotif);
    if (gps != true) return _run(_askGps);
    if (loc != true) return _run(_askLoc);
  }

  int get _done => [notif, gps, loc].where((e) => e == true).length;

  @override
  Widget build(BuildContext context) {
    if (passed) return widget.child;
    if (notif == null) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(gradient: Brand.heroGradient),
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, c) => SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 20),
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: c.maxHeight - 36),
                child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                  const Icon(Icons.verified_user_rounded, size: 64, color: Brand.gold),
                  const SizedBox(height: 14),
                  const Text('তিনটি ধাপ বাকি', style: TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 6),
                  Text('$_done / ৩ সম্পন্ন'.replaceAll('0', '০').replaceAll('1', '১').replaceAll('2', '২').replaceAll('3', '৩'),
                      style: const TextStyle(color: Brand.gold, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 8),
                  const Text('সঠিক সময়ে আজান ও নামাজের নোটিফিকেশন দিতে এবং আপনার এলাকার নামাজের সময় ও কিবলা বের করতে নিচের তিনটি কাজ করুন। প্রতিটি কার্ডে ট্যাপ করলেই হবে।',
                      textAlign: TextAlign.center, style: TextStyle(color: Colors.white70, fontSize: 14.5, height: 1.6)),
                  const SizedBox(height: 18),
                  _row(1, Icons.notifications_active_rounded, 'নোটিফিকেশনের অনুমতি', 'আজান ও নামাজের সময় জানাতে', notif == true, () => _run(_askNotif)),
                  const SizedBox(height: 10),
                  _row(2, Icons.gps_fixed_rounded, 'ফোনের লোকেশন (GPS) চালু করুন', 'সঠিক অবস্থান পেতে ফোনের লোকেশন অন থাকতে হবে', gps == true, () => _run(_askGps)),
                  const SizedBox(height: 10),
                  _row(3, Icons.location_on_rounded, 'লোকেশনের অনুমতি', 'নামাজের সময় ও কিবলার দিক ঠিক করতে', loc == true, () => _run(_askLoc)),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      style: FilledButton.styleFrom(backgroundColor: Brand.gold, foregroundColor: Brand.night, padding: const EdgeInsets.symmetric(vertical: 16), shape: const StadiumBorder()),
                      onPressed: busy ? null : _next,
                      child: const Text('অনুমতি দিন', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: const Color(0xFF3A1F1B).withAlpha(150),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: const Color(0xFFE59A7A).withAlpha(110)),
                    ),
                    child: const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Row(children: [
                        Icon(Icons.warning_amber_rounded, color: Color(0xFFF2B27C), size: 20),
                        SizedBox(width: 8),
                        Text('স্কিপ করলে যে সমস্যাগুলো হবে', style: TextStyle(color: Color(0xFFF2B27C), fontWeight: FontWeight.w800, fontSize: 14)),
                      ]),
                      SizedBox(height: 8),
                      _Bad('আজান ও ওয়াক্তের নোটিফিকেশন আসবে না — নামাজ মিস হতে পারে'),
                      _Bad('আপনার এলাকার সঠিক নামাজের সময় পাবেন না'),
                      _Bad('কিবলার দিক দেখানো যাবে না'),
                    ]),
                  ),
                  const SizedBox(height: 4),
                  TextButton(
                    onPressed: () => _pass(refresh: false),
                    child: const Text('তবুও স্কিপ করুন', style: TextStyle(color: Colors.white60, decoration: TextDecoration.underline, decorationColor: Colors.white38)),
                  ),
                ]),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _row(int n, IconData i, String t, String s, bool ok, VoidCallback onTap) => Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(22),
          onTap: ok ? null : onTap,
          child: Ink(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: ok ? Brand.gold.withAlpha(30) : Colors.white.withAlpha(20),
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: ok ? Brand.gold : Colors.white24, width: ok ? 1.5 : 1),
            ),
            child: Row(children: [
              Icon(i, color: Brand.gold, size: 28),
              const SizedBox(width: 14),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(t, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 15.5)),
                  const SizedBox(height: 2),
                  Text(s, style: const TextStyle(color: Colors.white70, fontSize: 12.5)),
                ]),
              ),
              const SizedBox(width: 8),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 250),
                child: Icon(ok ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded,
                    key: ValueKey(ok), size: 30, color: ok ? Brand.gold : const Color(0xFFB8CBC3)),
              ),
            ]),
          ),
        ),
      );
}

class _Bad extends StatelessWidget {
  const _Bad(this.t);
  final String t;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 5),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Padding(padding: EdgeInsets.only(top: 2), child: Icon(Icons.close_rounded, size: 16, color: Color(0xFFE59A7A))),
          const SizedBox(width: 8),
          Expanded(child: Text(t, style: const TextStyle(color: Colors.white70, fontSize: 13, height: 1.45))),
        ]),
      );
}
