import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import '../core/bn.dart';
import '../core/theme.dart';
import '../models/models.dart';
import '../services/remote.dart';
import '../widgets/common.dart';
import 'dua_data.dart';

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
        onPressed: () => Share.share('$text\n\n${AppInfo.name}'),
        icon: const Icon(Icons.share_rounded, size: 19),
      ),
    ]);

// ───────────────────────── আসমাউল হুসনা ─────────────────────────
class AsmaulHusnaScreen extends StatefulWidget {
  const AsmaulHusnaScreen({super.key});
  @override
  State<AsmaulHusnaScreen> createState() => _AsmaulHusnaScreenState();
}

class _AsmaulHusnaScreenState extends State<AsmaulHusnaScreen> {
  String _q = '';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('আসমাউল হুসনা')),
      body: StreamBuilder<List<Map<String, dynamic>>>(
        stream: _adminItems(context, 'names99'),
        builder: (context, snap) {
          final extra = snap.data ?? const <Map<String, dynamic>>[];
          final all = <NameItem>[
            for (final n in kNames) n,
            for (final m in extra) NameItem((m['arabic'] ?? '') as String, (m['title'] ?? '') as String, ((m['body'] ?? m['subtitle'] ?? '') as String)),
          ];
          final shown = [
            for (var i = 0; i < all.length; i++)
              if (_q.isEmpty || '${all[i].bn} ${all[i].meaning} ${all[i].ar}'.contains(_q)) (i + 1, all[i]),
          ];
          return ListView(
            padding: const EdgeInsets.fromLTRB(12, 4, 12, 24),
            children: [
              if (_q.isEmpty)
                Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(24),
                    gradient: const LinearGradient(colors: [Color(0xFF0F5B45), Color(0xFF06241B)], begin: Alignment.topLeft, end: Alignment.bottomRight),
                    border: Border.all(color: Brand.gold.withOpacity(.45)),
                  ),
                  child: Column(children: [
                    Text(kAllahName.ar, textDirection: TextDirection.rtl, style: arabicStyle(40, color: Brand.gold)),
                    const Text('আল্লাহর সুন্দরতম ৯৯টি নাম', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 16)),
                    const SizedBox(height: 6),
                    const Text(
                      'আল্লাহর জন্য রয়েছে সুন্দরতম নামসমূহ; অতএব সেগুলো দিয়ে তাঁকে ডাকো। (সূরা আ’রাফ ৭:১৮০)',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Color(0xFFDCE8E3), height: 1.6, fontSize: 13),
                    ),
                  ]),
                ),
              _searchBox(context, 'নাম বা অর্থ খুঁজুন...', (v) => setState(() => _q = v.trim())),
              if (shown.isEmpty) const SizedBox(height: 200, child: EmptyState(Icons.search_off_rounded, 'কিছু পাওয়া যায়নি')),
              for (final e in shown)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: SoftCard(
                    padding: const EdgeInsets.fromLTRB(14, 12, 6, 12),
                    child: Row(children: [
                      Container(
                        width: 38,
                        height: 38,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: Brand.gold.withOpacity(.7))),
                        child: Text(bn(e.$1), style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13, color: context.accent)),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(e.$2.bn, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                          const SizedBox(height: 2),
                          Text(e.$2.meaning, style: TextStyle(color: context.softText, height: 1.5, fontSize: 13.5)),
                        ]),
                      ),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(e.$2.ar, textDirection: TextDirection.rtl, textAlign: TextAlign.right, style: arabicStyle(26, color: context.accent).copyWith(height: 1.5)),
                      ),
                      _actions(context, '${e.$2.ar}\n${e.$2.bn} — ${e.$2.meaning}'),
                    ]),
                  ),
                ),
              const SizedBox(height: 8),
              Text('তালিকায় কিছু নামের ক্রম বা সংখ্যায় আলেমদের মধ্যে সামান্য ভিন্নতা আছে; এখানে প্রচলিত তালিকা অনুসরণ করা হয়েছে।',
                  textAlign: TextAlign.center, style: TextStyle(fontSize: 11.5, color: context.softText)),
            ],
          );
        },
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
                              if (d.tr.isNotEmpty)
                                Container(
                                  width: double.infinity,
                                  margin: const EdgeInsets.only(bottom: 8),
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: Brand.gold.withOpacity(.10),
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(color: Brand.gold.withOpacity(.30)),
                                  ),
                                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                    Text('উচ্চারণ', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: context.accent, letterSpacing: .5)),
                                    const SizedBox(height: 4),
                                    Text(d.tr, style: const TextStyle(height: 1.75, fontSize: 15.5, fontWeight: FontWeight.w600)),
                                  ]),
                                ),
                              Text(d.meaning, style: const TextStyle(height: 1.7, fontSize: 15)),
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
