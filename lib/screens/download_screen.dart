import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/bn.dart';
import '../core/theme.dart';
import '../models/models.dart';
import '../services/audio_cache.dart';
import '../services/prefs.dart';
import '../services/quran_service.dart';
import '../services/remote.dart';
import '../widgets/common.dart';

/// একাধিক সূরার তিলাওয়াত একসাথে বেছে অফলাইনের জন্য নামানোর স্ক্রিন।
class DownloadScreen extends StatefulWidget {
  const DownloadScreen({super.key});
  @override
  State<DownloadScreen> createState() => _DownloadScreenState();
}

class _DownloadScreenState extends State<DownloadScreen> {
  final _cache = AudioCache.instance;
  final Set<int> _sel = {};
  final Set<int> _done = {};
  final Set<int> _have = {}; // আগে থেকেই ফোনে জমা সূরা
  final Set<int> _failed = {};
  String _q = '';
  bool _running = false;
  bool _stop = false;
  int? _current;
  int _total = 0;
  int _finished = 0;

  @override
  void initState() {
    super.initState();
    _cache.addListener(_tick);
    _loadHave();
  }

  /// এই ক্বারীর যেসব সূরা ফোনে পুরোপুরি জমা আছে
  Future<void> _loadHave() async {
    final rn = _reciterName();
    final man = await _cache.stored();
    final have = <int>{};
    for (final e in man.entries) {
      final n = int.tryParse(e.key.split('_').first);
      if (n == null || e.key != '${n}_$rn') continue;
      if (await _cache.isComplete(e.value)) have.add(n);
    }
    if (!mounted) return;
    setState(() {
      _have
        ..clear()
        ..addAll(have);
      _done.removeWhere((n) => !have.contains(n));
    });
  }

  Future<bool> _confirm(String title, String text) async {
    final r = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(title),
        content: Text(text),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('না')),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('মুছুন')),
        ],
      ),
    );
    return r == true;
  }

  Future<void> _deleteOne(SurahMeta m) async {
    if (!await _confirm('ডাউনলোড মুছবেন?', 'সূরা ${m.bn}-এর জমা করা তিলাওয়াত ফোন থেকে মুছে যাবে। চাইলে পরে আবার নামাতে পারবেন।')) return;
    await _cache.deleteKey('${m.n}_${_reciterName()}');
    if (!mounted) return;
    setState(() {
      _have.remove(m.n);
      _done.remove(m.n);
    });
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('সূরা ${m.bn}-এর ডাউনলোড মোছা হয়েছে।')));
  }

  Future<void> _deleteAll() async {
    final ns = {..._have, ..._done};
    if (ns.isEmpty) return;
    if (!await _confirm('সব ডাউনলোড মুছবেন?', '${bn(ns.length)}টি সূরার জমা করা তিলাওয়াত ফোন থেকে মুছে যাবে।')) return;
    final rn = _reciterName();
    for (final n in ns) {
      await _cache.deleteKey('${n}_$rn');
    }
    if (!mounted) return;
    setState(() {
      _have.clear();
      _done.clear();
    });
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('সব ডাউনলোড মোছা হয়েছে।')));
  }

  @override
  void dispose() {
    _cache.removeListener(_tick);
    super.dispose();
  }

  void _tick() {
    if (mounted) setState(() {});
  }

  String _reciterName() {
    final s = context.read<AppSettings>();
    for (final r in context.read<RemoteHub>().reciters) {
      if (r.id == s.reciter) return r.name;
    }
    return '';
  }

  Future<void> _start() async {
    if (_sel.isEmpty || _running) return;
    final s = context.read<AppSettings>();
    final rn = _reciterName();
    final queue = (_sel.toList()..sort());
    setState(() {
      _running = true;
      _stop = false;
      _total = queue.length;
      _finished = 0;
      _failed.clear();
    });
    for (final n in queue) {
      if (_stop || !mounted) break;
      setState(() => _current = n);
      try {
        final urls = await QuranService.instance.loadAudio(n, s.reciter);
        await _cache.downloadSurah('${n}_$rn', urls);
        if (await _cache.isComplete(urls)) {
          _done.add(n);
          _sel.remove(n);
        } else if (!_stop) {
          _failed.add(n);
        }
      } catch (_) {
        _failed.add(n);
      }
      if (mounted) setState(() => _finished++);
    }
    if (!mounted) return;
    setState(() {
      _running = false;
      _current = null;
    });
    _loadHave();
    final msg = _stop
        ? 'ডাউনলোড থামানো হয়েছে।'
        : _failed.isEmpty
            ? 'সব নির্বাচিত সূরা ফোনে জমা হয়েছে।'
            : '${bn(_failed.length)}টি সূরা নামেনি। ইন্টারনেট দেখে আবার চাপুন।';
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  void _stopAll() {
    _stop = true;
    if (_current != null) _cache.cancel('${_current}_${_reciterName()}');
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final all = QuranService.instance.surahs;
    final list = all.where((m) {
      if (_q.isEmpty) return true;
      return m.bn.contains(_q) || m.ar.contains(_q) || m.meaning.contains(_q) || m.n.toString() == _q || bn(m.n) == _q;
    }).toList();
    final allSelected = _sel.length == all.length;
    final totalAyahs = _sel.fold<int>(0, (a, n) => a + all[n - 1].ayahs);
    return Scaffold(
      appBar: AppBar(
        title: const Text('অফলাইন ডাউনলোড', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800)),
        actions: [
          if (!_running && (_have.isNotEmpty || _done.isNotEmpty))
            IconButton(tooltip: 'সব ডাউনলোড মুছুন', onPressed: _deleteAll, icon: const Icon(Icons.delete_sweep_rounded)),
          TextButton.icon(
            onPressed: _running
                ? null
                : () => setState(() {
                      if (allSelected) {
                        _sel.clear();
                      } else {
                        _sel
                          ..clear()
                          ..addAll(all.map((m) => m.n));
                      }
                    }),
            icon: Icon(allSelected ? Icons.deselect_rounded : Icons.select_all_rounded, size: 20),
            label: Text(allSelected ? 'বাতিল' : 'সব বাছুন'),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 4, 14, 6),
          child: Column(children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(18),
                gradient: const LinearGradient(colors: [Brand.emeraldSoft, Brand.emerald], begin: Alignment.topLeft, end: Alignment.bottomRight),
                border: Border.all(color: Brand.gold.withOpacity(0.5)),
              ),
              child: Row(children: [
                const Icon(Icons.cloud_download_rounded, color: Brand.gold, size: 30),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'যে সূরাগুলো বাছবেন, নির্বাচিত ক্বারীর পুরো তিলাওয়াত ফোনে জমা হবে। এরপর ইন্টারনেট ছাড়াই শুনতে পারবেন।${_reciterName().isEmpty ? '' : '\nক্বারী: ${_reciterName()}'}',
                    style: const TextStyle(color: Colors.white, fontSize: 12.5, height: 1.5),
                  ),
                ),
              ]),
            ),
            const SizedBox(height: 8),
            TextField(
              onChanged: (v) => setState(() => _q = v.trim()),
              decoration: InputDecoration(
                hintText: 'সূরার নাম বা নম্বর খুঁজুন...',
                prefixIcon: const Icon(Icons.search_rounded),
                isDense: true,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
              ),
            ),
            const SizedBox(height: 6),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(children: [
                _quick('সব মাক্কী', () => all.where((m) => m.meccan).map((m) => m.n)),
                _quick('সব মাদানী', () => all.where((m) => !m.meccan).map((m) => m.n)),
                _quick('৩০তম পারা', () => all.where((m) => m.n >= 78).map((m) => m.n)),
                _quick('ছোট ২০ সূরা', () => all.where((m) => m.n >= 95).map((m) => m.n)),
                _quick('ইয়াসীন-মুলক-কাহাফ', () => [18, 36, 67]),
              ]),
            ),
          ]),
        ),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.fromLTRB(12, 2, 12, 12),
            itemCount: list.length,
            itemBuilder: (_, i) => _tile(list[i]),
          ),
        ),
        _bottomBar(totalAyahs),
      ]),
    );
  }

  Widget _quick(String label, Iterable<int> Function() pick) => Padding(
        padding: const EdgeInsets.only(right: 8),
        child: ActionChip(
          label: Text(label, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
          avatar: const Icon(Icons.playlist_add_check_rounded, size: 18),
          onPressed: _running ? null : () => setState(() => _sel.addAll(pick())),
        ),
      );

  Widget _tile(SurahMeta m) {
    final rn = _reciterName();
    final p = _cache.progress['${m.n}_$rn'];
    final done = _done.contains(m.n) || _have.contains(m.n);
    final failed = _failed.contains(m.n);
    final selected = _sel.contains(m.n);
    Widget trailing;
    if (p != null) {
      trailing = SizedBox(width: 34, height: 34, child: CircularProgressIndicator(value: p, strokeWidth: 3.5, color: Brand.gold, backgroundColor: Colors.black12));
    } else if (done) {
      trailing = IconButton(
        tooltip: 'মুছুন',
        visualDensity: VisualDensity.compact,
        onPressed: _running ? null : () => _deleteOne(m),
        icon: const Icon(Icons.delete_outline_rounded, color: Colors.redAccent),
      );
    } else if (failed) {
      trailing = const Icon(Icons.error_outline_rounded, color: Colors.redAccent);
    } else {
      trailing = Checkbox(value: selected, onChanged: _running ? null : (v) => setState(() => v == true ? _sel.add(m.n) : _sel.remove(m.n)));
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: SoftCard(
        accentLeft: selected,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        onTap: _running || done
            ? null
            : () => setState(() => selected ? _sel.remove(m.n) : _sel.add(m.n)),
        child: Row(children: [
          AyahBadge(bn(m.n)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(m.bn, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15.5)),
              Text(
                done
                    ? 'ফোনে জমা আছে • মুছতে ডানের বাটন চাপুন'
                    : failed
                        ? 'নামেনি, আবার চেষ্টা করুন'
                        : '${m.meaning} • ${bn(m.ayahs)} আয়াত',
                style: TextStyle(color: done ? context.accent : context.softText, fontSize: 12.5, fontWeight: done ? FontWeight.w700 : FontWeight.w400),
              ),
            ]),
          ),
          Text(m.ar, style: arabicStyle(20, color: context.accent).copyWith(height: 1.3)),
          const SizedBox(width: 6),
          trailing,
        ]),
      ),
    );
  }

  Widget _bottomBar(int totalAyahs) {
    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
        decoration: BoxDecoration(
          color: context.cardColor,
          border: const Border(top: BorderSide(color: Brand.hairline)),
        ),
        child: _running
            ? Column(mainAxisSize: MainAxisSize.min, children: [
                LinearProgressIndicator(value: _total == 0 ? null : _finished / _total, color: Brand.gold, backgroundColor: Colors.black12, minHeight: 5),
                const SizedBox(height: 6),
                Row(children: [
                  Expanded(
                    child: Text(
                      'নামছে: ${_current == null ? '' : 'সূরা ${QuranService.instance.surah(_current!).bn}'}  (${bn(_finished)}/${bn(_total)})',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                  TextButton.icon(
                    onPressed: _stop ? null : _stopAll,
                    icon: const Icon(Icons.stop_circle_outlined),
                    label: Text(_stop ? 'থামছে...' : 'থামান'),
                  ),
                ]),
              ])
            : SizedBox(
                width: double.infinity,
                height: 50,
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(backgroundColor: Brand.gold, foregroundColor: Brand.emeraldDeep, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
                  onPressed: _sel.isEmpty ? null : _start,
                  icon: const Icon(Icons.download_rounded),
                  label: Text(
                    _sel.isEmpty ? 'সূরা বাছুন' : 'ডাউনলোড শুরু করুন • ${bn(_sel.length)}টি সূরা (${bn(totalAyahs)} আয়াত)',
                    style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14.5),
                  ),
                ),
              ),
      ),
    );
  }
}
