import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/bn.dart';
import '../core/theme.dart';
import '../services/quran_service.dart';
import '../services/translit_store.dart';

/// প্রথমবার খুললে দরকারি ডেটা (উচ্চারণ ও কুরআনের টেক্সট) নিজে থেকে নামিয়ে নেয়,
/// যাতে প্লে স্টোর থেকে অ্যাপ নামানোর সাইজ কম থাকে। নেট না থাকলে "পরে করব" দিয়ে ঢোকা যায়।
class DataGate extends StatefulWidget {
  const DataGate({super.key, required this.child});
  final Widget child;
  @override
  State<DataGate> createState() => _DataGateState();
}

class _DataGateState extends State<DataGate> {
  static const _doneKey = 'data_setup_done_v1';
  bool _checking = true;
  bool _pass = false;
  bool _running = false;
  bool _failed = false;
  bool _skip = false;
  int _step = 0; // 1 = উচ্চারণ, 2 = কুরআনের টেক্সট
  int _quranDone = 0;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    bool done = false;
    try {
      final p = await SharedPreferences.getInstance();
      done = p.getBool(_doneKey) ?? false;
    } catch (_) {}
    final have = await TranslitStore.instance.loadLocal();
    if (!mounted) return;
    if (done || have) {
      // পেছনে চুপচাপ নতুন সংস্করণ দেখে নেওয়া
      TranslitStore.instance.refreshIfOld();
      setState(() {
        _pass = true;
        _checking = false;
      });
      return;
    }
    setState(() => _checking = false);
    _start();
  }

  Future<void> _markDone() async {
    try {
      final p = await SharedPreferences.getInstance();
      await p.setBool(_doneKey, true);
    } catch (_) {}
  }

  Future<void> _start() async {
    if (_running) return;
    setState(() {
      _running = true;
      _failed = false;
      _skip = false;
      _step = 1;
    });
    var ok = await TranslitStore.instance.download();
    if (!mounted) return;
    if (ok && !_skip) {
      setState(() {
        _step = 2;
        _quranDone = 0;
      });
      try {
        ok = await QuranService.instance.downloadAll((d) {
          if (mounted) setState(() => _quranDone = d);
        }, cancelled: () => _skip);
      } catch (_) {
        ok = false;
      }
    }
    if (!mounted) return;
    if (_skip) return;
    if (ok) {
      await _markDone();
      if (mounted) setState(() => _pass = true);
    } else {
      setState(() {
        _running = false;
        _failed = true;
      });
    }
  }

  Future<void> _later() async {
    _skip = true;
    await _markDone();
    if (mounted) setState(() => _pass = true);
  }

  @override
  Widget build(BuildContext context) {
    if (_pass) return widget.child;
    if (_checking) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final p = _step == 2 ? _quranDone / 114 : null;
    Widget row(int n, String t, String sub) {
      final done = _step > n || (n == 2 && _quranDone >= 114);
      final active = _step == n && _running;
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 7),
        child: Row(children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(shape: BoxShape.circle, color: done ? Brand.gold : Colors.white12, border: Border.all(color: Brand.gold.withOpacity(0.6))),
            child: Center(
              child: done
                  ? const Icon(Icons.check_rounded, color: Brand.night, size: 20)
                  : active
                      ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2.5, color: Brand.gold))
                      : Text(bn(n), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(t, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 15.5)),
              Text(sub, style: const TextStyle(color: Colors.white70, fontSize: 12.5)),
            ]),
          ),
        ]),
      );
    }

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(gradient: Brand.heroGradient),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 28),
            child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              const Icon(Icons.cloud_download_rounded, size: 72, color: Brand.gold),
              const SizedBox(height: 18),
              const Text('প্রথমবারের প্রস্তুতি', style: TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w800)),
              const SizedBox(height: 8),
              const Text(
                'অ্যাপ হালকা রাখতে দরকারি ডেটা এখন একবার নামিয়ে নেওয়া হচ্ছে। এরপর ইন্টারনেট ছাড়াই পড়তে পারবেন।',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white70, fontSize: 14.5, height: 1.6),
              ),
              const SizedBox(height: 22),
              row(1, 'বাংলা উচ্চারণ', 'সব সূরার উচ্চারণ'),
              row(2, 'কুরআনের টেক্সট', _step == 2 ? '${bn(_quranDone)} / ${bn(114)} সূরা' : '১১৪টি সূরা'),
              const SizedBox(height: 14),
              if (_running)
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(value: p, minHeight: 8, color: Brand.gold, backgroundColor: Colors.white24),
                ),
              if (_failed) ...[
                const Text('ডাউনলোড সম্পন্ন হয়নি। ইন্টারনেট দেখে আবার চেষ্টা করুন।', textAlign: TextAlign.center, style: TextStyle(color: Colors.white, fontSize: 14)),
                const SizedBox(height: 12),
                FilledButton.icon(
                  style: FilledButton.styleFrom(backgroundColor: Brand.gold, foregroundColor: Brand.night),
                  onPressed: _start,
                  icon: const Icon(Icons.refresh_rounded),
                  label: const Text('আবার চেষ্টা করুন'),
                ),
              ],
              const SizedBox(height: 10),
              TextButton(
                onPressed: _later,
                child: const Text('পরে করব', style: TextStyle(color: Colors.white70)),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}
