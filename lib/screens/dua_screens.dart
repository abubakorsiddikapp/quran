import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'dart:math' as math;
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import '../core/bn.dart';
import '../core/theme.dart';
import '../models/models.dart';
import '../services/remote.dart';
import '../widgets/common.dart';
import '../widgets/text_block.dart';
import '../services/quran_service.dart';
import 'dua_data.dart';
import 'reader_screen.dart';

/// এডমিন প্যানেল থেকে যোগ করা আইটেম (feature_items) — বিল্ট-ইন তালিকার সাথে যুক্ত হয়।
Stream<List<Map<String, dynamic>>> _adminItems(BuildContext context, String featureId) {
  final hub = context.read<RemoteHub>();
  if (!hub.enabled) return Stream.value(const []);
  return FirebaseFirestore.instance
      .collection('feature_items')
      .where('featureId', isEqualTo: featureId)
      .snapshots()
      .map((s) {
    final l = s.docs.map((d) => d.data()).where((m) => m['active'] != false).toList()
      ..sort((a, b) => ((a['order'] ?? 0) as num).compareTo((b['order'] ?? 0) as num));
    return l;
  }).handleError((_) {});
}

Widget _searchBox(BuildContext context, String hint, ValueChanged<String> on) => Padding(
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
      child: TextField(
        onChanged: on,
        decoration: InputDecoration(
          hintText: hint,
          prefixIcon: const Icon(Icons.search_rounded),
          filled: true,
          fillColor: context.cardColor,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: BorderSide.none),
        ),
      ),
    );

Widget _actions(BuildContext context, String text) => Row(mainAxisSize: MainAxisSize.min, children: [
      IconButton(
        visualDensity: VisualDensity.compact,
        onPressed: () {
          Clipboard.setData(ClipboardData(text: text));
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('কপি হয়েছে')));
        },
        icon: const Icon(Icons.copy_rounded, size: 19),
      ),
      IconButton(
        visualDensity: VisualDensity.compact,
        onPressed: () => Share.share('$text\n\n${AppInfo.shareLine}'),
        icon: const Icon(Icons.share_rounded, size: 19),
      ),
    ]);

// ───────────────────────── আসমাউল হুসনা ─────────────────────────
const _teal = Color(0xFF5EE0C0);

class AsmaulHusnaScreen extends StatefulWidget {
  const AsmaulHusnaScreen({super.key});
  @override
  State<AsmaulHusnaScreen> createState() => _AsmaulHusnaScreenState();
}

class _AsmaulHusnaScreenState extends State<AsmaulHusnaScreen> {
  String _q = '';
  String _filter = 'all'; // all | done | todo
  final Set<int> _done = {};
  SharedPreferences? _sp;

  @override
  void initState() {
    super.initState();
    SharedPreferences.getInstance().then((p) {
      _sp = p;
      final l = p.getStringList('namesMemorized') ?? const [];
      if (mounted) setState(() => _done.addAll(l.map((e) => int.tryParse(e) ?? 0).where((e) => e > 0)));
    });
  }

  void _toggle(int n) {
    setState(() => _done.contains(n) ? _done.remove(n) : _done.add(n));
    _sp?.setStringList('namesMemorized', _done.map((e) => '$e').toList());
  }

  List<NameItem> _all(List<Map<String, dynamic>> extra) => [
        ...kNames,
        for (final m in extra) NameItem((m['arabic'] ?? '') as String, (m['title'] ?? '') as String, ((m['body'] ?? m['subtitle'] ?? '') as String)),
      ];

  void _open(List<NameItem> all, int number) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _NameSheet(
        all: all,
        start: number,
        isDone: _done.contains,
        onToggle: (n) {
          _toggle(n);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final accent = context.isDark ? _teal : const Color(0xFF0B7A66);
    return Scaffold(
      body: SafeArea(
        child: StreamBuilder<List<Map<String, dynamic>>>(
          stream: _adminItems(context, 'names99'),
          builder: (context, snap) {
            final all = _all(snap.data ?? const []);
            final shown = <(int, NameItem)>[
              for (var i = 0; i < all.length; i++)
                if ((_filter == 'all' || (_filter == 'done') == _done.contains(i + 1)) &&
                    (_q.isEmpty || '${all[i].bn} ${all[i].meaning} ${all[i].ar} ${i + 1} ${bn(i + 1)}'.contains(_q)))
                  (i + 1, all[i]),
            ];
            return Column(children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 6, 16, 0),
                child: Row(children: [
                  IconButton(onPressed: () => Navigator.maybePop(context), icon: const Icon(Icons.arrow_back_rounded)),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      const Text('আসমাউল হুসনা', style: TextStyle(fontSize: 21, fontWeight: FontWeight.w800)),
                      Text('${bn(all.length)}টি নাম • মুখস্থ ${bn(_done.length)}টি', style: TextStyle(fontSize: 12.5, color: context.softText)),
                    ]),
                  ),
                  Text('أسماء الله الحسنى', textDirection: TextDirection.rtl, style: arabicStyle(21, color: context.isDark ? Brand.gold : Brand.goldDeep).copyWith(height: 1.4)),
                ]),
              ),
              _searchBox(context, 'নাম, অর্থ বা নম্বর দিয়ে খুঁজুন...', (v) => setState(() => _q = v.trim())),
              SizedBox(
                height: 42,
                child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 12), children: [
                  for (final f in const [('all', 'সব নাম'), ('done', '✓ মুখস্থ'), ('todo', 'বাকি আছে')])
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(label: Text(f.$2), selected: _filter == f.$1, onSelected: (_) => setState(() => _filter = f.$1)),
                    ),
                ]),
              ),
              Expanded(
                child: shown.isEmpty
                    ? const EmptyState(Icons.search_off_rounded, 'কিছু পাওয়া যায়নি')
                    : GridView.builder(
                        padding: const EdgeInsets.fromLTRB(12, 10, 12, 24),
                        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 2, mainAxisSpacing: 12, crossAxisSpacing: 12, childAspectRatio: 0.98),
                        itemCount: shown.length,
                        itemBuilder: (_, i) {
                          final e = shown[i];
                          final done = _done.contains(e.$1);
                          return InkWell(
                            borderRadius: BorderRadius.circular(26),
                            onTap: () => _open(all, e.$1),
                            child: Container(
                              padding: const EdgeInsets.fromLTRB(10, 10, 10, 12),
                              decoration: BoxDecoration(
                                color: context.cardColor,
                                borderRadius: BorderRadius.circular(26),
                                border: Border.all(color: done ? accent.withOpacity(.7) : Brand.hairline, width: done ? 1.6 : 1),
                              ),
                              child: Column(children: [
                                Row(children: [
                                  _StarBadge(bn(e.$1)),
                                  const Spacer(),
                                  if (done) Icon(Icons.check_circle_rounded, color: accent, size: 22),
                                ]),
                                Expanded(
                                  child: Center(
                                    child: FittedBox(
                                      fit: BoxFit.scaleDown,
                                      child: Text(e.$2.ar, textDirection: TextDirection.rtl, style: arabicStyle(34, color: accent).copyWith(height: 1.5)),
                                    ),
                                  ),
                                ),
                                Text(e.$2.bn, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15.5)),
                                const SizedBox(height: 2),
                                Text(e.$2.meaning, maxLines: 2, textAlign: TextAlign.center, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12, height: 1.35, color: context.softText)),
                              ]),
                            ),
                          );
                        },
                      ),
              ),
            ]);
          },
        ),
      ),
    );
  }
}

/// ৮-কোণা তারা-আকৃতির ক্রমিক নম্বর ব্যাজ
class _StarBadge extends StatelessWidget {
  const _StarBadge(this.text);
  final String text;
  @override
  Widget build(BuildContext context) => SizedBox(
        width: 34,
        height: 34,
        child: CustomPaint(
          painter: _StarPainter(context.isDark ? const Color(0xFF4A3A12) : const Color(0xFFF6E6B8), Brand.gold),
          child: Center(child: Text(text, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: context.isDark ? Brand.gold : Brand.goldDeep))),
        ),
      );
}

class _StarPainter extends CustomPainter {
  _StarPainter(this.fill, this.stroke);
  final Color fill, stroke;
  @override
  void paint(Canvas c, Size s) {
    final cx = s.width / 2, cy = s.height / 2;
    final path = Path();
    for (var i = 0; i < 16; i++) {
      final r = (i.isEven ? 1.0 : 0.80) * s.width / 2;
      final a = -math.pi / 2 + i * math.pi / 8;
      final x = cx + r * math.cos(a), y = cy + r * math.sin(a);
      i == 0 ? path.moveTo(x, y) : path.lineTo(x, y);
    }
    path.close();
    c.drawPath(path, Paint()..color = fill);
    c.drawPath(path, Paint()..color = stroke.withOpacity(.6)..style = PaintingStyle.stroke..strokeWidth = 1);
  }

  @override
  bool shouldRepaint(covariant _StarPainter o) => o.fill != fill || o.stroke != stroke;
}

/// একটি নামের বিস্তারিত — নিচ থেকে ওঠা শিট; আগের/পরের নামে যাওয়া যায়।
class _NameSheet extends StatefulWidget {
  const _NameSheet({required this.all, required this.start, required this.isDone, required this.onToggle});
  final List<NameItem> all;
  final int start;
  final bool Function(int) isDone;
  final void Function(int) onToggle;
  @override
  State<_NameSheet> createState() => _NameSheetState();
}

class _NameSheetState extends State<_NameSheet> {
  late int n = widget.start;

  @override
  Widget build(BuildContext context) {
    final it = widget.all[n - 1];
    final total = widget.all.length;
    final note = n <= kNameNotes.length ? kNameNotes[n - 1] : '';
    final ref = kNameRefs[n];
    final done = widget.isDone(n);
    final accent = context.isDark ? _teal : const Color(0xFF0B7A66);
    final gold = context.isDark ? Brand.gold : Brand.goldDeep;
    final text = '${it.ar}\n${it.bn} — ${it.meaning}${note.isEmpty ? '' : '\n$note'}';
    return DraggableScrollableSheet(
      initialChildSize: .86,
      minChildSize: .5,
      maxChildSize: .95,
      expand: false,
      builder: (ctx, sc) => Container(
        decoration: BoxDecoration(color: context.isDark ? Brand.nightCard : Colors.white, borderRadius: const BorderRadius.vertical(top: Radius.circular(30))),
        clipBehavior: Clip.antiAlias,
        child: ListView(controller: sc, padding: EdgeInsets.zero, children: [
          Container(
            padding: const EdgeInsets.fromLTRB(16, 14, 8, 24),
            decoration: const BoxDecoration(gradient: LinearGradient(colors: [Color(0xFF145C46), Color(0xFF062A20)], begin: Alignment.topLeft, end: Alignment.bottomRight)),
            child: Column(children: [
              Row(children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                  decoration: BoxDecoration(borderRadius: BorderRadius.circular(20), border: Border.all(color: Colors.white30), color: Colors.white10),
                  child: Text('নাম ${bn(n)} / ${bn(total)}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 12.5)),
                ),
                const Spacer(),
                IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.close_rounded, color: Colors.white, size: 28)),
              ]),
              const SizedBox(height: 10),
              Text(it.ar, textDirection: TextDirection.rtl, textAlign: TextAlign.center, style: arabicStyle(54, color: Colors.white).copyWith(height: 1.6)),
              const SizedBox(height: 6),
              Text(it.bn, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800, fontStyle: FontStyle.italic)),
              const SizedBox(height: 6),
              Text(it.meaning, textAlign: TextAlign.center, style: TextStyle(color: Brand.gold, fontSize: 17, fontWeight: FontWeight.w700)),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 18, 18, 24),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              if (note.isNotEmpty) ...[
                Text('ব্যাখ্যা', style: TextStyle(color: accent, fontWeight: FontWeight.w800, fontSize: 13, letterSpacing: .5)),
                const SizedBox(height: 4),
                Text(note, style: const TextStyle(fontSize: 16.5, height: 1.7)),
                const SizedBox(height: 14),
              ],
              if (ref != null)
                Container(
                  padding: const EdgeInsets.fromLTRB(14, 10, 10, 10),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: gold.withOpacity(.55)),
                    color: gold.withOpacity(.08),
                  ),
                  child: Row(children: [
                    Icon(Icons.menu_book_rounded, color: gold),
                    const SizedBox(width: 10),
                    Expanded(child: Text('কুরআনে: সূরা ${QuranService.instance.surah(ref[0]).bn} ${bn(ref[0])}:${bn(ref[1])}', style: const TextStyle(fontWeight: FontWeight.w600))),
                    FilledButton.tonal(
                      onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ReaderScreen(surah: ref[0], ayah: ref[1]))),
                      child: const Text('কুরআনে দেখুন'),
                    ),
                  ]),
                ),
              const SizedBox(height: 14),
              Row(children: [
                Expanded(
                  child: FilledButton.tonalIcon(
                    onPressed: () {
                      widget.onToggle(n);
                      setState(() {});
                    },
                    icon: Icon(done ? Icons.check_circle_rounded : Icons.check_circle_outline_rounded),
                    label: Text(done ? 'মুখস্থ চিহ্ন তুলুন' : 'মুখস্থ হয়েছে চিহ্ন দিন'),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filledTonal(
                  onPressed: () {
                    Clipboard.setData(ClipboardData(text: text));
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('কপি হয়েছে')));
                  },
                  icon: const Icon(Icons.copy_rounded),
                ),
                IconButton.filledTonal(onPressed: () => Share.share('$text\n\n${AppInfo.shareLine}'), icon: const Icon(Icons.share_rounded)),
              ]),
              const SizedBox(height: 10),
              Row(children: [
                Expanded(child: OutlinedButton(onPressed: n > 1 ? () => setState(() => n--) : null, child: const Text('‹ আগের নাম'))),
                const SizedBox(width: 10),
                Expanded(child: FilledButton(onPressed: n < total ? () => setState(() => n++) : null, child: const Text('পরের নাম ›'))),
              ]),
            ]),
          ),
        ]),
      ),
    );
  }
}

// ───────────────────────── দোয়া সমূহ ─────────────────────────
class DuaScreen extends StatefulWidget {
  const DuaScreen({super.key});
  @override
  State<DuaScreen> createState() => _DuaScreenState();
}

class _DuaScreenState extends State<DuaScreen> {
  String _q = '';
  String _cat = 'সব';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('দোয়া সমূহ')),
      body: StreamBuilder<List<Map<String, dynamic>>>(
        stream: _adminItems(context, 'duas'),
        builder: (context, snap) {
          final extra = snap.data ?? const <Map<String, dynamic>>[];
          const adminCat = 'অন্যান্য';
          final all = <DuaItem>[
            ...kDuas,
            for (final m in extra)
              DuaItem((m['category'] ?? adminCat) as String, (m['title'] ?? '') as String, (m['arabic'] ?? '') as String, (m['body'] ?? '') as String, (m['subtitle'] ?? '') as String),
          ];
          final cats = <String>[...kDuaCats, if (all.any((d) => !kDuaCats.contains(d.cat))) adminCat];
          final shown = all.where((d) {
            final c = kDuaCats.contains(d.cat) ? d.cat : adminCat;
            if (_cat != 'সব' && c != _cat) return false;
            return _q.isEmpty || '${d.title} ${d.meaning} ${d.ar} ${d.ref}'.contains(_q);
          }).toList();
          return Column(children: [
            _searchBox(context, 'দোয়া খুঁজুন...', (v) => setState(() => _q = v.trim())),
            SizedBox(
              height: 40,
              child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 12), children: [
                for (final c in ['সব', ...cats])
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(label: Text(c), selected: _cat == c, onSelected: (_) => setState(() => _cat = c)),
                  ),
              ]),
            ),
            Expanded(
              child: shown.isEmpty
                  ? const EmptyState(Icons.search_off_rounded, 'কিছু পাওয়া যায়নি')
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(12, 10, 12, 24),
                      itemCount: shown.length,
                      itemBuilder: (_, i) {
                        final d = shown[i];
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: SoftCard(
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Row(children: [
                                Expanded(child: Text(d.title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15.5))),
                                _actions(context, '${d.title}\n\n${d.ar}\n\n${d.tr.isEmpty ? '' : 'উচ্চারণ: ${d.tr}\n\n'}${d.meaning}${d.ref.isEmpty ? '' : '\n(${d.ref})'}'),
                              ]),
                              if (d.ar.isNotEmpty)
                                Padding(
                                  padding: const EdgeInsets.symmetric(vertical: 6),
                                  child: Align(alignment: Alignment.centerRight, child: Text(d.ar, textDirection: TextDirection.rtl, style: arabicStyle(25))),
                                ),
                              if (d.tr.isNotEmpty) ...[
                                TextBlock(
                                  label: 'উচ্চারণ',
                                  icon: Icons.record_voice_over_rounded,
                                  accent: context.isDark ? const Color(0xFF5EE0C0) : const Color(0xFF0B7A66),
                                  text: d.tr,
                                  italic: true,
                                  fontSize: 15.5,
                                ),
                                const SizedBox(height: 8),
                              ],
                              TextBlock(
                                label: 'অর্থ',
                                icon: Icons.translate_rounded,
                                accent: context.isDark ? Brand.gold : Brand.goldDeep,
                                text: d.meaning,
                                fontSize: 15.5,
                              ),
                              if (d.ref.isNotEmpty) ...[
                                const SizedBox(height: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                  decoration: BoxDecoration(color: Brand.gold.withOpacity(.14), borderRadius: BorderRadius.circular(20)),
                                  child: Text(d.ref, style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: context.accent)),
                                ),
                              ],
                            ]),
                          ),
                        );
                      },
                    ),
            ),
          ]);
        },
      ),
    );
  }
}
