import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/bn.dart';
import '../core/theme.dart';
import '../widgets/common.dart';

/// ফিতরা ক্যালকুলেটর — হার ব্যবহারকারী নিজে বসায় (স্থানীয় ঘোষিত মূল্য অনুযায়ী)।
class FitraScreen extends StatefulWidget {
  const FitraScreen({super.key});
  @override
  State<FitraScreen> createState() => _FitraScreenState();
}

class _Kind {
  const _Kind(this.id, this.name, this.kg);
  final String id, name;
  final double kg;
}

const _kinds = [
  _Kind('wheat', 'গম / আটা', 1.65),
  _Kind('barley', 'যব', 3.3),
  _Kind('dates', 'খেজুর', 3.3),
  _Kind('raisin', 'কিশমিশ', 3.3),
];

class _FitraScreenState extends State<FitraScreen> {
  int _people = 1;
  _Kind _kind = _kinds.first;
  final _rate = TextEditingController();

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _rate.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final p = await SharedPreferences.getInstance();
      final r = p.getString('fitra_rate_${_kind.id}') ?? '';
      if (mounted) setState(() => _rate.text = r);
    } catch (_) {}
  }

  Future<void> _save() async {
    try {
      final p = await SharedPreferences.getInstance();
      await p.setString('fitra_rate_${_kind.id}', _rate.text);
    } catch (_) {}
  }

  double get _total {
    final r = double.tryParse(_rate.text.replaceAll(',', '').trim()) ?? 0;
    return r * _kind.kg * _people;
  }

  @override
  Widget build(BuildContext context) {
    final perPerson = (double.tryParse(_rate.text.replaceAll(',', '').trim()) ?? 0) * _kind.kg;
    return Scaffold(
      appBar: AppBar(title: const Text('ফিতরা ক্যালকুলেটর')),
      body: ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 24), children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(gradient: Brand.heroGradient, borderRadius: BorderRadius.circular(26)),
          child: Column(children: [
            const Text('আপনার মোট ফিতরা', style: TextStyle(color: Colors.white70)),
            const SizedBox(height: 6),
            Text('৳ ${bn(_total.toStringAsFixed(0))}', style: const TextStyle(color: Brand.gold, fontSize: 40, fontWeight: FontWeight.w800)),
            Text('জনপ্রতি ৳ ${bn(perPerson.toStringAsFixed(0))} • ${bn(_people)} জন', style: const TextStyle(color: Colors.white70)),
          ]),
        ),
        const SizedBox(height: 14),
        SoftCard(
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('কিসের হিসাবে?', style: TextStyle(fontWeight: FontWeight.w800, color: context.accent)),
            const SizedBox(height: 8),
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (final k in _kinds)
                ChoiceChip(
                  label: Text('${k.name} (${bn(k.kg)} কেজি)'),
                  selected: _kind == k,
                  onSelected: (_) {
                    setState(() => _kind = k);
                    _load();
                  },
                ),
            ]),
            const SizedBox(height: 16),
            Text('প্রতি কেজি মূল্য (টাকা)', style: TextStyle(fontWeight: FontWeight.w800, color: context.accent)),
            const SizedBox(height: 8),
            TextField(
              controller: _rate,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              onChanged: (_) {
                setState(() {});
                _save();
              },
              decoration: const InputDecoration(hintText: 'বাজারদর বা ঘোষিত দর লিখুন', border: OutlineInputBorder()),
            ),
            const SizedBox(height: 16),
            Text('সদস্য সংখ্যা', style: TextStyle(fontWeight: FontWeight.w800, color: context.accent)),
            const SizedBox(height: 8),
            Row(children: [
              IconButton.filledTonal(onPressed: _people > 1 ? () => setState(() => _people--) : null, icon: const Icon(Icons.remove_rounded)),
              Expanded(child: Center(child: Text(bn(_people), style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800)))),
              IconButton.filledTonal(onPressed: () => setState(() => _people++), icon: const Icon(Icons.add_rounded)),
            ]),
          ]),
        ),
        const SizedBox(height: 12),
        Text('নিজের ও নাবালেগ সন্তানদের (এবং যাদের ভরণপোষণ আপনার দায়িত্বে) পক্ষ থেকে ফিতরা দিতে হয়। হানাফি মাযহাবে গম হলে অর্ধ সা’ (প্রায় ১.৬৫ কেজি), অন্যগুলো হলে এক সা’ (প্রায় ৩.৩ কেজি)। ওজন ও মূল্যের সরকারি/স্থানীয় ঘোষণা প্রতি বছর বদলায়, তাই সেটি জেনে দর বসান। ঈদের নামাজের আগে আদায় করুন।',
            style: TextStyle(fontSize: 12.5, color: context.softText, height: 1.6)),
      ]),
    );
  }
}
