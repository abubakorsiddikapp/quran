import 'package:flutter/material.dart';
import '../services/ads.dart'; 
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';
import '../core/bn.dart';
import '../core/theme.dart';
import '../models/models.dart';
import '../screens/reader_screen.dart';
import '../services/quran_service.dart';
import '../widgets/common.dart';
import '../widgets/text_block.dart';
import 'hub_model.dart';
import 'hub_store.dart';

Color _teal(BuildContext c) => c.isDark ? const Color(0xFF5EE0C0) : const Color(0xFF0B7A66);
Color _gold(BuildContext c) => c.isDark ? Brand.gold : Brand.goldDeep;

/// ডেটা-চালিত প্রিমিয়াম হাব স্ক্রিন।
class HubScreen extends StatefulWidget {
  const HubScreen(this.def, {super.key});
  final HubDef def;
  @override
  State<HubScreen> createState() => _HubScreenState();
}

class _HubScreenState extends State<HubScreen> {
  int _tab = 0;
  String _q = '';
  bool _search = false;

  @override
  void initState() {
    super.initState();
    HubStore.i.init();
  }

  bool _match(HI it) {
    if (_q.isEmpty) return true;
    final hay = '${it.title} ${it.sub} ${it.pts.join(' ')} ${it.tr} ${it.mn} ${it.fz} ${it.tag}';
    return hay.contains(_q);
  }

  @override
  Widget build(BuildContext context) {
    final d = widget.def;
    final tab = d.tabs[_tab.clamp(0, d.tabs.length - 1)];
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(d.title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
          Text(d.sub, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w500, color: context.softText)),
        ]),
        actions: [
          IconButton(
            tooltip: 'খুঁজুন',
            onPressed: () => setState(() {
              _search = !_search;
              if (!_search) _q = '';
            }),
            icon: Icon(_search ? Icons.search_off_rounded : Icons.search_rounded),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 14, left: 2),
            child: Center(child: Text(d.arTitle, textDirection: TextDirection.rtl, style: arabicStyle(20, color: _gold(context)).copyWith(height: 1.3))),
          ),
        ],
      ),
      bottomNavigationBar: const AdSlot(slot: 'hub_bottom', sticky: true, safeBottom: true),
      body: AnimatedBuilder(
        animation: HubStore.i,
        builder: (context, _) => ListView(
          padding: const EdgeInsets.fromLTRB(14, 4, 14, 40),
          children: [
            if (d.heroLabel.isNotEmpty || d.heroAr.isNotEmpty) _Hero(d),
            if (d.note.isNotEmpty) ...[const SizedBox(height: 12), _Callout(icon: Icons.info_outline_rounded, text: d.note, color: const Color(0xFF7C8CFF))],
            const AdSlot(slot: 'hub_top'),
            const SizedBox(height: 14),
            if (d.tabs.length > 1) _TabPills(labels: [for (final t in d.tabs) t.label], index: _tab, onTap: (i) => setState(() => _tab = i)),
            if (_search)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: TextField(
                  autofocus: true,
                  onChanged: (v) => setState(() => _q = v.trim()),
                  decoration: InputDecoration(
                    hintText: 'এই অংশে খুঁজুন...',
                    prefixIcon: const Icon(Icons.search_rounded),
                    filled: true,
                    fillColor: context.cardColor,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: BorderSide.none),
                  ),
                ),
              ),
            for (final s in tab.secs) ..._section(context, s),
            const SizedBox(height: 18),
            Center(child: Text('তথ্যগুলো সাধারণ সহায়তার জন্য। জটিল বিষয়ে আলেমের পরামর্শ নিন।', textAlign: TextAlign.center, style: TextStyle(fontSize: 11.5, color: context.softText))),
          ],
        ),
      ),
    );
  }

  List<Widget> _section(BuildContext context, HS s) {
    final items = s.items.where(_match).toList();
    if (items.isEmpty) return [];
    final st = HubStore.i;
    String prog = '';
    if (s.kind == 'checks') {
      final c = s.items.where((e) => s.daily ? st.isDaily(e.id) : st.isDone(e.id)).length;
      prog = '${bn(c)}/${bn(s.items.length)}';
    } else if (s.kind == 'counters') {
      final c = s.items.where((e) => st.count(e.id) >= e.n && e.n > 0).length;
      prog = '${bn(c)}/${bn(s.items.length)}';
    } else if (s.memo) {
      final c = s.items.where((e) => st.isDone(e.id)).length;
      prog = '${bn(c)}/${bn(s.items.length)}';
    }
    final w = <Widget>[];
    if (s.title.isNotEmpty) {
      w.add(SectionTitle(s.title, trailing: prog.isEmpty ? null : _Pill(prog)));
    } else {
      w.add(const SizedBox(height: 14));
    }
    if (s.sub.isNotEmpty) {
      w.add(Padding(padding: const EdgeInsets.fromLTRB(6, 0, 6, 10), child: Text(s.sub, style: TextStyle(fontSize: 12.5, color: context.softText, height: 1.5))));
    }
    if ((s.kind == 'checks' || s.kind == 'counters') && s.items.isNotEmpty) {
      var total = 0, got = 0;
      for (final e in s.items) {
        if (s.kind == 'checks') {
          total += 1;
          if (s.daily ? st.isDaily(e.id) : st.isDone(e.id)) got += 1;
        } else {
          total += e.n > 0 ? e.n : 1;
          got += e.n > 0 ? st.count(e.id).clamp(0, e.n) : (st.count(e.id) > 0 ? 1 : 0);
        }
      }
      w.add(Padding(
        padding: const EdgeInsets.fromLTRB(4, 0, 4, 12),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: LinearProgressIndicator(value: total == 0 ? 0 : got / total, minHeight: 7, backgroundColor: _gold(context).withAlpha(36), valueColor: AlwaysStoppedAnimation(_teal(context))),
        ),
      ));
    }
    switch (s.kind) {
      case 'steps':
        for (var i = 0; i < items.length; i++) {
          w.add(_StepRow(index: s.items.indexOf(items[i]) + 1, last: i == items.length - 1, child: _ItemCard(it: items[i], memo: s.memo)));
        }
        break;
      case 'cards':
        for (final it in items) {
          w.add(Padding(padding: const EdgeInsets.only(bottom: 12), child: _ItemCard(it: it, memo: s.memo, number: s.items.indexOf(it) + 1)));
        }
        break;
      case 'qa':
        for (final it in items) {
          w.add(Padding(padding: const EdgeInsets.only(bottom: 10), child: _QaCard(it: it)));
        }
        break;
      case 'checks':
        for (final it in items) {
          w.add(Padding(padding: const EdgeInsets.only(bottom: 10), child: _CheckCard(it: it, daily: s.daily)));
        }
        break;
      case 'counters':
        for (final it in items) {
          w.add(Padding(padding: const EdgeInsets.only(bottom: 12), child: _CounterCard(it: it)));
        }
        break;
      case 'grid':
        w.add(GridView.count(
          crossAxisCount: s.cols,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisSpacing: 8,
          mainAxisSpacing: 8,
          childAspectRatio: s.cols >= 4 ? 0.82 : 1.0,
          children: [for (final it in items) _GridTile(it: it)],
        ));
        break;
      case 'facts':
        w.add(SoftCard(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          child: Column(children: [
            for (var i = 0; i < items.length; i++) ...[
              if (i > 0) Divider(height: 1, color: _gold(context).withAlpha(50)),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 10),
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Expanded(flex: 4, child: Text(items[i].title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14))),
                  Expanded(flex: 6, child: Text(items[i].sub.isNotEmpty ? items[i].sub : items[i].pts.join('\n'), style: TextStyle(fontSize: 14, height: 1.55, color: context.softText))),
                ]),
              ),
            ],
          ]),
        ));
        break;
      default: // notes
        for (final it in items) {
          w.add(Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _Callout(
              icon: it.tag == 'warn' ? Icons.warning_amber_rounded : (it.tag == 'tip' ? Icons.lightbulb_outline_rounded : Icons.info_outline_rounded),
              title: it.title,
              text: it.pts.isNotEmpty ? it.pts.map((e) => '• $e').join('\n') : it.sub,
              color: it.tag == 'warn' ? const Color(0xFFE0A030) : (it.tag == 'tip' ? const Color(0xFF4CC9A6) : const Color(0xFF7C8CFF)),
            ),
          ));
        }
    }
    return w;
  }
}

// ───────────────────────── ছোট উপাদান ─────────────────────────

class _Pill extends StatelessWidget {
  const _Pill(this.t);
  final String t;
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
        decoration: BoxDecoration(borderRadius: BorderRadius.circular(20), color: _teal(context).withAlpha(30), border: Border.all(color: _teal(context).withAlpha(120))),
        child: Text(t, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: _teal(context))),
      );
}

class _Callout extends StatelessWidget {
  const _Callout({required this.icon, required this.text, required this.color, this.title = ''});
  final IconData icon;
  final String text, title;
  final Color color;
  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(12, 11, 12, 12),
        decoration: BoxDecoration(borderRadius: BorderRadius.circular(16), color: color.withAlpha(context.isDark ? 34 : 26), border: Border.all(color: color.withAlpha(110))),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(icon, size: 19, color: color),
          const SizedBox(width: 9),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              if (title.isNotEmpty) Padding(padding: const EdgeInsets.only(bottom: 3), child: Text(title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14))),
              Text(text, style: TextStyle(fontSize: 13, height: 1.65, color: context.isDark ? Colors.white.withAlpha(225) : Colors.black87)),
            ]),
          ),
        ]),
      );
}

class _TabPills extends StatelessWidget {
  const _TabPills({required this.labels, required this.index, required this.onTap});
  final List<String> labels;
  final int index;
  final void Function(int) onTap;
  @override
  Widget build(BuildContext context) => SizedBox(
        height: 42,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          itemCount: labels.length,
          separatorBuilder: (_, __) => const SizedBox(width: 8),
          itemBuilder: (_, i) {
            final sel = i == index;
            return GestureDetector(
              onTap: () => onTap(i),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                padding: const EdgeInsets.symmetric(horizontal: 18),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(22),
                  gradient: sel ? const LinearGradient(colors: [Color(0xFFF6DC8E), Color(0xFFD9A93F)]) : null,
                  color: sel ? null : (context.isDark ? Colors.white.withAlpha(14) : Colors.black.withAlpha(10)),
                  border: Border.all(color: Brand.gold.withAlpha(sel ? 255 : 80)),
                  boxShadow: sel ? [BoxShadow(color: Brand.gold.withAlpha(70), blurRadius: 10)] : null,
                ),
                child: Text(labels[i], style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5, color: sel ? const Color(0xFF2A1F00) : null)),
              ),
            );
          },
        ),
      );
}

class _Hero extends StatelessWidget {
  const _Hero(this.d);
  final HubDef d;
  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(26),
          gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFF1B6B54), Color(0xFF0B3A2F)]),
          border: Border.all(color: Brand.gold.withAlpha(120)),
          boxShadow: const [BoxShadow(color: Color(0x55000000), blurRadius: 18, offset: Offset(0, 8))],
        ),
        child: Column(children: [
          if (d.heroLabel.isNotEmpty)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              decoration: BoxDecoration(borderRadius: BorderRadius.circular(20), color: Colors.white12, border: Border.all(color: Colors.white24)),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                const Icon(Icons.auto_awesome_rounded, size: 15, color: Brand.gold),
                const SizedBox(width: 6),
                Text(d.heroLabel, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 12.5)),
              ]),
            ),
          if (d.heroAr.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(d.heroAr, textAlign: TextAlign.center, textDirection: TextDirection.rtl, style: arabicStyle(26, color: Brand.gold).copyWith(height: 1.9)),
          ],
          if (d.heroMn.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(d.heroMn, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w700, height: 1.55)),
          ],
          if (d.heroRef.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(d.heroRef, style: TextStyle(color: Brand.gold.withAlpha(230), fontSize: 12, fontWeight: FontWeight.w600)),
          ],
          if (d.stats.isNotEmpty) ...[
            const SizedBox(height: 12),
            Divider(color: Colors.white.withAlpha(30), height: 1),
            const SizedBox(height: 10),
            Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
              for (final s in d.stats)
                Column(children: [
                  Text(s[0], style: const TextStyle(color: Colors.white, fontSize: 19, fontWeight: FontWeight.w900)),
                  const SizedBox(height: 2),
                  Text(s[1], textAlign: TextAlign.center, style: TextStyle(color: Colors.white.withAlpha(190), fontSize: 11.5)),
                ]),
            ]),
          ],
        ]),
      );
}

/// ধাপে-ধাপে টাইমলাইনের এক সারি
class _StepRow extends StatelessWidget {
  const _StepRow({required this.index, required this.child, required this.last});
  final int index;
  final Widget child;
  final bool last;
  @override
  Widget build(BuildContext context) => IntrinsicHeight(
        child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          SizedBox(
            width: 36,
            child: Column(children: [
              Container(
                width: 30,
                height: 30,
                alignment: Alignment.center,
                decoration: BoxDecoration(shape: BoxShape.circle, gradient: const LinearGradient(colors: [Color(0xFF2E9E7E), Color(0xFF136B55)]), border: Border.all(color: Brand.gold.withAlpha(180))),
                child: Text(bn(index), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 13)),
              ),
              if (!last) Expanded(child: Container(width: 2, margin: const EdgeInsets.symmetric(vertical: 3), color: _teal(context).withAlpha(70))),
            ]),
          ),
          const SizedBox(width: 6),
          Expanded(child: Padding(padding: const EdgeInsets.only(bottom: 12), child: child)),
        ]),
      );
}

String _copyText(HI it) {
  final b = StringBuffer(it.title);
  if (it.ar.isNotEmpty) b.write('\n\n${it.ar}');
  if (it.tr.isNotEmpty) b.write('\n\nউচ্চারণ: ${it.tr}');
  if (it.mn.isNotEmpty) b.write('\n\nঅর্থ: ${it.mn}');
  if (it.pts.isNotEmpty) b.write('\n\n${it.pts.map((e) => '• $e').join('\n')}');
  if (it.src.isNotEmpty) b.write('\n\nসূত্র: ${it.src}');
  return b.toString();
}

/// মূল কনটেন্ট কার্ড
class _ItemCard extends StatelessWidget {
  const _ItemCard({required this.it, this.memo = false, this.number = 0});
  final HI it;
  final bool memo;
  final int number;

  @override
  Widget build(BuildContext context) {
    final st = HubStore.i;
    final teal = _teal(context);
    final gold = _gold(context);
    return SoftCard(
      padding: const EdgeInsets.fromLTRB(14, 13, 14, 8),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          if (number > 0)
            Container(
              width: 28,
              height: 28,
              margin: const EdgeInsets.only(right: 9),
              alignment: Alignment.center,
              decoration: BoxDecoration(shape: BoxShape.circle, color: teal.withAlpha(34), border: Border.all(color: teal.withAlpha(140))),
              child: Text(bn(number), style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: teal)),
            ),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(it.title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16, height: 1.3)),
              if (it.sub.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 2), child: Text(it.sub, style: TextStyle(fontSize: 12, color: context.softText))),
            ]),
          ),
          if (it.tag.isNotEmpty) _Tag(it.tag),
        ]),
        if (it.pts.isNotEmpty) ...[
          const SizedBox(height: 8),
          for (final p in it.pts)
            Padding(
              padding: const EdgeInsets.only(bottom: 5),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Padding(padding: const EdgeInsets.only(top: 8, right: 8), child: Container(width: 5, height: 5, decoration: BoxDecoration(shape: BoxShape.circle, color: gold))),
                Expanded(child: Text(p, style: const TextStyle(fontSize: 14.5, height: 1.65))),
              ]),
            ),
        ],
        if (it.ar.isNotEmpty) ...[
          const SizedBox(height: 8),
          _ArabicBox(it.ar),
        ],
        if (it.q != null) ...[const SizedBox(height: 8), _QuranBlock(q: it.q!)],
        if (it.tr.isNotEmpty) ...[const SizedBox(height: 8), TextBlock(label: 'উচ্চারণ', icon: Icons.record_voice_over_rounded, accent: teal, text: it.tr, italic: true, fontSize: 15)],
        if (it.mn.isNotEmpty) ...[const SizedBox(height: 8), TextBlock(label: 'অর্থ', icon: Icons.translate_rounded, accent: gold, text: it.mn, fontSize: 15)],
        if (it.fz.isNotEmpty) ...[const SizedBox(height: 8), _Callout(icon: Icons.star_rounded, text: it.fz, color: const Color(0xFFE0A030))],
        if (it.warn.isNotEmpty) ...[const SizedBox(height: 8), _Callout(icon: Icons.warning_amber_rounded, text: it.warn, color: const Color(0xFFE5604A))],
        if (it.src.isNotEmpty) ...[
          const SizedBox(height: 8),
          Row(children: [
            Icon(Icons.menu_book_outlined, size: 14, color: context.softText),
            const SizedBox(width: 5),
            Expanded(child: Text(it.src, style: TextStyle(fontSize: 11.5, color: context.softText))),
            if (it.grade.isNotEmpty) _Tag(it.grade),
          ]),
        ],
        const SizedBox(height: 4),
        Row(children: [
          if (memo)
            Expanded(
              child: InkWell(
                borderRadius: BorderRadius.circular(10),
                onTap: () => st.toggleDone(it.id),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Row(children: [
                    Icon(st.isDone(it.id) ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded, color: st.isDone(it.id) ? teal : context.softText, size: 22),
                    const SizedBox(width: 8),
                    Text('মুখস্থ হয়েছে?', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: st.isDone(it.id) ? teal : null)),
                  ]),
                ),
              ),
            )
          else
            const Spacer(),
          IconButton(
            tooltip: 'প্রিয়',
            visualDensity: VisualDensity.compact,
            onPressed: () => st.toggleFav(it.id),
            icon: Icon(st.isFav(it.id) ? Icons.favorite_rounded : Icons.favorite_border_rounded, color: st.isFav(it.id) ? const Color(0xFFE5604A) : null, size: 21),
          ),
          IconButton(
            tooltip: 'কপি',
            visualDensity: VisualDensity.compact,
            onPressed: () {
              Clipboard.setData(ClipboardData(text: _copyText(it)));
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('কপি হয়েছে')));
            },
            icon: const Icon(Icons.copy_rounded, size: 20),
          ),
          IconButton(tooltip: 'শেয়ার', visualDensity: VisualDensity.compact, onPressed: () => Share.share('${_copyText(it)}\n\n${AppInfo.shareLine}'), icon: const Icon(Icons.share_rounded, size: 20)),
        ]),
      ]),
    );
  }
}

class _Tag extends StatelessWidget {
  const _Tag(this.t);
  final String t;
  @override
  Widget build(BuildContext context) {
    Color c = _gold(context);
    if (t == 'ফরজ' || t == 'ওয়াজিব') c = const Color(0xFF2FB38E);
    if (t == 'সহীহ' || t == 'হাসান' || t == 'কুরআন') c = _teal(context);
    if (t == 'হারাম' || t == 'নিষেধ' || t == 'মাকরূহ') c = const Color(0xFFE5604A);
    return Container(
      margin: const EdgeInsets.only(left: 8),
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
      decoration: BoxDecoration(borderRadius: BorderRadius.circular(10), color: c.withAlpha(34), border: Border.all(color: c.withAlpha(120))),
      child: Text(t, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: c)),
    );
  }
}

class _ArabicBox extends StatelessWidget {
  const _ArabicBox(this.text);
  final String text;
  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(12, 14, 12, 14),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          gradient: LinearGradient(colors: [_teal(context).withAlpha(context.isDark ? 38 : 22), _gold(context).withAlpha(context.isDark ? 20 : 14)]),
          border: Border.all(color: _gold(context).withAlpha(70)),
        ),
        child: Text(text, textAlign: TextAlign.center, textDirection: TextDirection.rtl, style: arabicStyle(26, color: _teal(context)).copyWith(height: 2.0)),
      );
}

/// কুরআনের আয়াত — আরবি ও অনুবাদ অ্যাপের যাচাইকৃত ডেটা থেকে আসে।
class _QuranBlock extends StatefulWidget {
  const _QuranBlock({required this.q});
  final List<int> q;
  @override
  State<_QuranBlock> createState() => _QuranBlockState();
}

class _QuranBlockState extends State<_QuranBlock> {
  late final Future<List<Ayah>> _f = _load();

  Future<List<Ayah>> _load() async {
    final svc = QuranService.instance;
    await svc.loadMeta();
    final all = await svc.loadText(widget.q[0]);
    final from = widget.q[1];
    final to = widget.q.length > 2 ? widget.q[2] : from;
    return all.where((a) => a.n >= from && a.n <= to).toList();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.q[0];
    final from = widget.q[1];
    final to = widget.q.length > 2 ? widget.q[2] : from;
    final svc = QuranService.instance;
    final name = svc.surahs.length >= s ? svc.surah(s).bn : '';
    final ref = 'সূরা $name ${bn(s)}:${bn(from)}${to != from ? '-${bn(to)}' : ''}';
    return FutureBuilder<List<Ayah>>(
      future: _f,
      builder: (context, snap) {
        final list = snap.data;
        return Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            gradient: LinearGradient(colors: [_teal(context).withAlpha(context.isDark ? 40 : 24), _teal(context).withAlpha(10)]),
            border: Border.all(color: _teal(context).withAlpha(90)),
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            if (list == null && snap.connectionState != ConnectionState.done)
              const Padding(padding: EdgeInsets.all(10), child: Center(child: SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.4))))
            else if (list == null || list.isEmpty)
              Padding(padding: const EdgeInsets.symmetric(vertical: 8), child: Text('আয়াতের লেখা দেখতে একবার ইন্টারনেট চালু করে খুলুন, তারপর অফলাইনেও দেখা যাবে।', style: TextStyle(fontSize: 12.5, color: context.softText)))
            else
              for (final a in list) ...[
                Text('${a.ar} ﴿${bn(a.n)}﴾', textAlign: TextAlign.center, textDirection: TextDirection.rtl, style: arabicStyle(26, color: _teal(context)).copyWith(height: 2.0)),
                const SizedBox(height: 4),
                Text(a.bn, style: const TextStyle(fontSize: 14.5, height: 1.65)),
                const SizedBox(height: 8),
              ],
            Row(children: [
              Icon(Icons.menu_book_rounded, size: 15, color: _teal(context)),
              const SizedBox(width: 6),
              Expanded(child: Text(ref, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: _teal(context)))),
              TextButton(
                onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ReaderScreen(surah: s, ayah: from))),
                child: const Text('কুরআনে দেখুন'),
              ),
            ]),
          ]),
        );
      },
    );
  }
}

/// ভাঁজ-খোলা প্রশ্নোত্তর
class _QaCard extends StatefulWidget {
  const _QaCard({required this.it});
  final HI it;
  @override
  State<_QaCard> createState() => _QaCardState();
}

class _QaCardState extends State<_QaCard> {
  bool _open = false;
  @override
  Widget build(BuildContext context) {
    final it = widget.it;
    return SoftCard(
      padding: EdgeInsets.zero,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        InkWell(
          onTap: () => setState(() => _open = !_open),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 10, 12),
            child: Row(children: [
              Container(
                width: 30,
                height: 30,
                alignment: Alignment.center,
                decoration: BoxDecoration(shape: BoxShape.circle, color: _teal(context).withAlpha(34), border: Border.all(color: _teal(context).withAlpha(130))),
                child: Text('প্র', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12, color: _teal(context))),
              ),
              const SizedBox(width: 10),
              Expanded(child: Text(it.title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15, height: 1.35))),
              AnimatedRotation(turns: _open ? .5 : 0, duration: const Duration(milliseconds: 200), child: const Icon(Icons.keyboard_arrow_down_rounded)),
            ]),
          ),
        ),
        if (_open)
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 0, 14, 8),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Divider(color: _gold(context).withAlpha(60)),
              Row(children: [
                Text('উত্তর', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, letterSpacing: .6, color: _gold(context))),
                if (it.tag.isNotEmpty) _Tag(it.tag),
              ]),
              const SizedBox(height: 6),
              if (it.sub.isNotEmpty) Padding(padding: const EdgeInsets.only(bottom: 6), child: Text(it.sub, style: const TextStyle(fontSize: 14.5, height: 1.7))),
              for (final p in it.pts)
                Padding(
                  padding: const EdgeInsets.only(bottom: 5),
                  child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Padding(padding: const EdgeInsets.only(top: 8, right: 8), child: Container(width: 5, height: 5, decoration: BoxDecoration(shape: BoxShape.circle, color: _gold(context)))),
                    Expanded(child: Text(p, style: const TextStyle(fontSize: 14.5, height: 1.65))),
                  ]),
                ),
              if (it.ar.isNotEmpty) ...[const SizedBox(height: 6), _ArabicBox(it.ar)],
              if (it.q != null) ...[const SizedBox(height: 8), _QuranBlock(q: it.q!)],
              if (it.tr.isNotEmpty) ...[const SizedBox(height: 8), TextBlock(label: 'উচ্চারণ', icon: Icons.record_voice_over_rounded, accent: _teal(context), text: it.tr, italic: true, fontSize: 15)],
              if (it.mn.isNotEmpty) ...[const SizedBox(height: 8), TextBlock(label: 'অর্থ', icon: Icons.translate_rounded, accent: _gold(context), text: it.mn, fontSize: 15)],
              if (it.warn.isNotEmpty) ...[const SizedBox(height: 8), _Callout(icon: Icons.warning_amber_rounded, text: it.warn, color: const Color(0xFFE5604A))],
              if (it.src.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 8), child: Text('সূত্র: ${it.src}', style: TextStyle(fontSize: 11.5, color: context.softText))),
              Align(
                alignment: Alignment.centerRight,
                child: IconButton(tooltip: 'শেয়ার', onPressed: () => Share.share('${it.title}\n\n${it.sub}${it.pts.isEmpty ? '' : '\n${it.pts.map((e) => '• $e').join('\n')}'}\n\n${AppInfo.shareLine}'), icon: const Icon(Icons.share_rounded, size: 20)),
              ),
            ]),
          ),
      ]),
    );
  }
}

class _CheckCard extends StatelessWidget {
  const _CheckCard({required this.it, required this.daily});
  final HI it;
  final bool daily;
  @override
  Widget build(BuildContext context) {
    final st = HubStore.i;
    final on = daily ? st.isDaily(it.id) : st.isDone(it.id);
    final teal = _teal(context);
    return SoftCard(
      padding: EdgeInsets.zero,
      child: Column(children: [
        InkWell(
          onTap: () => daily ? st.toggleDaily(it.id) : st.toggleDone(it.id),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
            child: Row(children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                width: 28,
                height: 28,
                decoration: BoxDecoration(shape: BoxShape.circle, color: on ? teal : Colors.transparent, border: Border.all(color: on ? teal : context.softText, width: 1.6)),
                child: on ? const Icon(Icons.check_rounded, size: 18, color: Colors.white) : null,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(it.title, style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15, height: 1.35, decoration: on ? TextDecoration.lineThrough : null, color: on ? context.softText : null)),
                  if (it.sub.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 2), child: Text(it.sub, style: TextStyle(fontSize: 12.5, height: 1.5, color: context.softText))),
                  if (it.pts.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 3), child: Text(it.pts.join(' • '), style: TextStyle(fontSize: 12.5, height: 1.5, color: context.softText))),
                ]),
              ),
              if (it.tag.isNotEmpty) _Tag(it.tag),
            ]),
          ),
        ),
        if (it.src.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(52, 0, 12, 10),
            child: Align(alignment: Alignment.centerLeft, child: Text('সূত্র: ${it.src}', style: TextStyle(fontSize: 11, color: context.softText))),
          ),
      ]),
    );
  }
}

class _CounterCard extends StatelessWidget {
  const _CounterCard({required this.it});
  final HI it;
  @override
  Widget build(BuildContext context) {
    final st = HubStore.i;
    final c = st.count(it.id);
    final full = it.n > 0 && c >= it.n;
    final teal = _teal(context);
    return SoftCard(
      padding: const EdgeInsets.fromLTRB(14, 13, 14, 12),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(child: Text(it.title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15.5))),
          _Tag(it.n > 0 ? '${bn(it.n)} বার' : '১ বার'),
        ]),
        if (it.ar.isNotEmpty) ...[const SizedBox(height: 8), _ArabicBox(it.ar)],
        if (it.tr.isNotEmpty) ...[const SizedBox(height: 8), TextBlock(label: 'উচ্চারণ', icon: Icons.record_voice_over_rounded, accent: teal, text: it.tr, italic: true, fontSize: 14.5)],
        if (it.mn.isNotEmpty) ...[const SizedBox(height: 8), TextBlock(label: 'অর্থ', icon: Icons.translate_rounded, accent: _gold(context), text: it.mn, fontSize: 14.5)],
        if (it.fz.isNotEmpty) ...[const SizedBox(height: 8), _Callout(icon: Icons.star_rounded, text: it.fz, color: const Color(0xFFE0A030))],
        if (it.src.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 8), child: Text('সূত্র: ${it.src}', style: TextStyle(fontSize: 11.5, color: context.softText))),
        const SizedBox(height: 10),
        Row(children: [
          Expanded(
            child: GestureDetector(
              onTap: () {
                HapticFeedback.selectionClick();
                st.inc(it.id, it.n);
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                height: 50,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(26),
                  gradient: LinearGradient(colors: full ? [const Color(0xFFF6DC8E), const Color(0xFFD9A93F)] : [const Color(0xFF2E9E7E), const Color(0xFF136B55)]),
                ),
                child: Text(
                  full ? 'সম্পন্ন ✓  ${bn(c)}/${bn(it.n)}' : (it.n > 0 ? 'গুনুন  ${bn(c)}/${bn(it.n)}' : (c > 0 ? 'পড়েছি ✓' : 'পড়েছি')),
                  style: TextStyle(color: full ? const Color(0xFF2A1F00) : Colors.white, fontWeight: FontWeight.w800, fontSize: 15),
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          IconButton.filledTonal(tooltip: '১ কমান', onPressed: c == 0 ? null : () => st.dec(it.id), icon: const Icon(Icons.remove_rounded)),
          IconButton.filledTonal(tooltip: 'শূন্য করুন', onPressed: c == 0 ? null : () => st.reset(it.id), icon: const Icon(Icons.restart_alt_rounded)),
          IconButton.filledTonal(tooltip: 'শেয়ার', onPressed: () => Share.share('${_copyText(it)}\n\n${AppInfo.shareLine}'), icon: const Icon(Icons.share_rounded)),
        ]),
      ]),
    );
  }
}

class _GridTile extends StatelessWidget {
  const _GridTile({required this.it});
  final HI it;
  @override
  Widget build(BuildContext context) {
    final st = HubStore.i;
    final done = st.isDone(it.id);
    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: () => showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (_) => _GridSheet(it: it),
      ),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          color: context.cardColor,
          border: Border.all(color: done ? _teal(context) : Brand.hairline, width: done ? 1.6 : 1),
        ),
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Expanded(child: Center(child: FittedBox(fit: BoxFit.scaleDown, child: Padding(padding: const EdgeInsets.symmetric(horizontal: 4), child: Text(it.ar, textDirection: TextDirection.rtl, style: arabicStyle(30, color: _teal(context)).copyWith(height: 1.6)))))),
          Padding(padding: const EdgeInsets.fromLTRB(2, 0, 2, 8), child: Text(it.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: context.softText))),
        ]),
      ),
    );
  }
}

class _GridSheet extends StatelessWidget {
  const _GridSheet({required this.it});
  final HI it;
  @override
  Widget build(BuildContext context) => DraggableScrollableSheet(
        initialChildSize: .7,
        minChildSize: .4,
        maxChildSize: .95,
        expand: false,
        builder: (ctx, sc) => Container(
          decoration: BoxDecoration(color: context.cardColor, borderRadius: const BorderRadius.vertical(top: Radius.circular(28))),
          child: ListView(controller: sc, padding: const EdgeInsets.fromLTRB(16, 14, 16, 30), children: [
            Center(child: Container(width: 44, height: 4, decoration: BoxDecoration(borderRadius: BorderRadius.circular(4), color: context.softText.withAlpha(90)))),
            const SizedBox(height: 14),
            Center(child: Text(it.ar, textDirection: TextDirection.rtl, style: arabicStyle(64, color: _teal(context)).copyWith(height: 1.6))),
            Center(child: Text(it.title, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800))),
            if (it.sub.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 4), child: Center(child: Text(it.sub, textAlign: TextAlign.center, style: TextStyle(color: _gold(context), fontWeight: FontWeight.w700)))),
            const SizedBox(height: 14),
            for (final p in it.pts)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Padding(padding: const EdgeInsets.only(top: 9, right: 8), child: Container(width: 5, height: 5, decoration: BoxDecoration(shape: BoxShape.circle, color: _gold(context)))),
                  Expanded(child: Text(p, style: const TextStyle(fontSize: 15, height: 1.7))),
                ]),
              ),
            if (it.tr.isNotEmpty) ...[const SizedBox(height: 8), TextBlock(label: 'উচ্চারণ', icon: Icons.record_voice_over_rounded, accent: _teal(context), text: it.tr, italic: true)],
            if (it.mn.isNotEmpty) ...[const SizedBox(height: 8), TextBlock(label: 'অর্থ', icon: Icons.translate_rounded, accent: _gold(context), text: it.mn)],
            if (it.warn.isNotEmpty) ...[const SizedBox(height: 8), _Callout(icon: Icons.warning_amber_rounded, text: it.warn, color: const Color(0xFFE5604A))],
            const SizedBox(height: 12),
            AnimatedBuilder(
              animation: HubStore.i,
              builder: (_, __) => FilledButton.tonalIcon(
                onPressed: () => HubStore.i.toggleDone(it.id),
                icon: Icon(HubStore.i.isDone(it.id) ? Icons.check_circle_rounded : Icons.check_circle_outline_rounded),
                label: Text(HubStore.i.isDone(it.id) ? 'শেখা হয়েছে (তুলে নিন)' : 'শেখা হয়েছে চিহ্ন দিন'),
              ),
            ),
          ]),
        ),
      );
}
