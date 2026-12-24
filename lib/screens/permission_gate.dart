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
  bool? notif, loc;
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
    bool n = true, l = true;
    try {
      n = await _an?.areNotificationsEnabled() ?? true;
    } catch (_) {}
    try {
      final p = await Geolocator.checkPermission();
      l = p == LocationPermission.always || p == LocationPermission.whileInUse;
    } catch (_) {}
    if (!mounted) return;
    setState(() {
      notif = n;
      loc = l;
    });
    if (n && l && !passed) {
      passed = true;
      // অনুমতি পাওয়ার পর লোকেশন ও নামাজ/আজানের সময়সূচি নতুন করে বসানো
      final p = context.read<PrayerService>();
      p.refreshLocation();
      p.scheduleAll();
    }
  }

  Future<void> _ask() async {
    setState(() => busy = true);
    try {
      if (notif != true) await _an?.requestNotificationsPermission();
    } catch (_) {}
    try {
      if (loc != true) {
        final p = await Geolocator.checkPermission();
        if (p == LocationPermission.denied) await Geolocator.requestPermission();
      }
    } catch (_) {}
    await _check();
    if (mounted) setState(() => busy = false);
  }

  Future<void> _settings() async {
    await Geolocator.openAppSettings();
  }

  @override
  Widget build(BuildContext context) {
    if (passed) return widget.child;
    if (notif == null) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(gradient: Brand.heroGradient),
        padding: const EdgeInsets.all(28),
        child: SafeArea(
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            const Icon(Icons.verified_user_rounded, size: 72, color: Brand.gold),
            const SizedBox(height: 18),
            const Text('দুটি অনুমতি প্রয়োজন', style: TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w800)),
            const SizedBox(height: 10),
            const Text('সঠিক সময়ে আজান ও নামাজের নোটিফিকেশন দিতে এবং আপনার এলাকার নামাজের সময় ও কিবলা বের করতে এই দুটি অনুমতি লাগবে।',
                textAlign: TextAlign.center, style: TextStyle(color: Colors.white70, fontSize: 15, height: 1.6)),
            const SizedBox(height: 24),
            _row(Icons.notifications_active_rounded, 'নোটিফিকেশন', 'আজান ও নামাজের সময় জানাতে', notif == true),
            const SizedBox(height: 12),
            _row(Icons.location_on_rounded, 'লোকেশন', 'নামাজের সময় ও কিবলার দিক ঠিক করতে', loc == true),
            const SizedBox(height: 28),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                style: FilledButton.styleFrom(backgroundColor: Brand.gold, foregroundColor: Brand.night, padding: const EdgeInsets.symmetric(vertical: 16)),
                onPressed: busy ? null : _ask,
                child: const Text('অনুমতি দিন', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
              ),
            ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: _settings,
              child: const Text('অনুমতির ডায়ালগ না এলে সেটিংসে গিয়ে চালু করুন', style: TextStyle(color: Colors.white70)),
            ),
          ]),
        ),
      ),
    );
  }

  Widget _row(IconData i, String t, String s, bool ok) => Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: Colors.white.withOpacity(0.08), borderRadius: BorderRadius.circular(18), border: Border.all(color: ok ? Brand.gold : Colors.white24)),
        child: Row(children: [
          Icon(i, color: Brand.gold, size: 28),
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(t, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 16)),
              Text(s, style: const TextStyle(color: Colors.white70, fontSize: 12.5)),
            ]),
          ),
          Icon(ok ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded, color: ok ? Brand.gold : Color(0xFF9DB0A8)),
        ]),
      );
}
