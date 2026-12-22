import 'package:flutter/material.dart';
import '../core/bn.dart';
import '../core/mirath.dart';
import '../core/theme.dart';
import '../widgets/common.dart';

/// উত্তরাধিকার (মীরাস) ক্যালকুলেটর — হানাফি মাযহাবের মূল নিয়মে।
class MirathScreen extends StatefulWidget {
  const MirathScreen({super.key});
  @override
  State<MirathScreen> createState() => _MirathScreenState();
}

class _MirathScreenState extends State<MirathScreen> {
  final x = MirathInput();
  final _amt = TextEditingController();
  MirathResult? res;

  double? get _estate {
    const bd = '০১২৩৪৫৬৭৮৯';
    final t = _amt.text.replaceAll(',', '').trim().split('').map((c) => bd.contains(c) ? '${bd.indexOf(c)}' : c).join();
    return double.tryParse(t);
  }

  Widget _stepper(String label, int v, void Function(int) set, {int max = 30}) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(children: [
          Expanded(child: Text(label, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15))),
          IconButton.filledTonal(onPressed: v > 0 ? () => setState(() => set(v - 1)) : null, icon: const Icon(Icons.remove_rounded)),
          SizedBox(width: 38, child: Center(child: Text(bn(v), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17)))),
          IconButton.filledTonal(onPressed: v < max ? () => setState(() => set(v + 1)) : null, icon: const Icon(Icons.add_rounded)),
        ]),
      );

  Widget _toggle(String label, bool v, void Function(bool) set) => SwitchListTile(
        contentPadding: EdgeInsets.zero,
        title: Text(label, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
        value: v,
        onChanged: (b) => setState(() => set(b)),
      );

  String _fmt(double v) {
    final s = v.round().toString();
    final b = StringBuffer();
    for (var i = 0; i < s.length; i++) {
      if (i > 0 && (s.length - i) % 3 == 0) b.write(',');
      b.write(s[i]);
    }
    return bn(b.toString());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('মীরাস ক্যালকুলেটর')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 30),
        children: [
          SoftCard(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('মৃত ব্যক্তি', style: TextStyle(fontWeight: FontWeight.w800)),
              const SizedBox(height: 8),
              SegmentedButton<bool>(
                segments: const [ButtonSegment(value: true, label: Text('পুরুষ')), ButtonSegment(value: false, label: Text('নারী'))],
                selected: {x.male},
                onSelectionChanged: (s) => setState(() {
                  x.male = s.first;
                  x.wives = 0;
                  x.husband = false;
                }),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _amt,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'রেখে যাওয়া সম্পদের পরিমাণ (টাকা, ঋণ ও অসিয়ত বাদে)', border: OutlineInputBorder()),
              ),
            ]),
          ),
          const SectionTitle('জীবিত ওয়ারিশ'),
          SoftCard(
            child: Column(children: [
              if (x.male) _stepper('স্ত্রী', x.wives, (v) => x.wives = v, max: 4) else _toggle('স্বামী আছেন', x.husband, (b) => x.husband = b),
              _stepper('পুত্র', x.sons, (v) => x.sons = v),
              _stepper('কন্যা', x.daughters, (v) => x.daughters = v),
              _toggle('পিতা জীবিত', x.father, (b) => x.father = b),
              _toggle('মাতা জীবিত', x.mother, (b) => x.mother = b),
              _stepper('সহোদর ভাই', x.brothers, (v) => x.brothers = v),
              _stepper('সহোদরা বোন', x.sisters, (v) => x.sisters = v),
            ]),
          ),
          const SizedBox(height: 14),
          FilledButton.icon(onPressed: () => setState(() => res = calcMirath(x)), icon: const Icon(Icons.calculate_rounded), label: const Text('হিসাব করুন')),
          if (res != null) ..._result(context, res!),
          const SizedBox(height: 18),
          Text(
            'এটি সাধারণ সহায়ক হিসাব মাত্র। নাতি-নাতনি, দাদা-দাদি, নানি, বৈমাত্রেয়/বৈপিত্রেয় ভাই-বোন, চাচা ইত্যাদি এখানে ধরা হয়নি। বাস্তব বণ্টনের আগে অবশ্যই যোগ্য আলেমের পরামর্শ নিন।',
            style: TextStyle(fontSize: 12.5, height: 1.6, color: context.softText),
          ),
        ],
      ),
    );
  }

  List<Widget> _result(BuildContext context, MirathResult r) {
    final e = _estate;
    final any = r.shares.isNotEmpty;
    return [
      const SectionTitle('ফলাফল'),
      if (!any) const SoftCard(child: Text('কোনো ওয়ারিশ বাছাই করা হয়নি।')),
      for (final s in r.shares)
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: SoftCard(
            accentLeft: true,
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Expanded(child: Text('${s.label}${s.count > 1 ? ' (${bn(s.count)} জন)' : ''}', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16))),
                Text(bn(s.total.toString()), style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17, color: context.accent)),
              ]),
              const SizedBox(height: 4),
              Text('${bn((s.total.v * 100).toStringAsFixed(2))}% • ${s.note}', style: TextStyle(fontSize: 12.5, color: context.softText)),
              if (e != null && e > 0) ...[
                const SizedBox(height: 6),
                Text('মোট ${_fmt(e * s.total.v)} টাকা', style: const TextStyle(fontWeight: FontWeight.w700)),
                if (s.count > 1) Text('প্রত্যেকে প্রায় ${_fmt(e * s.total.v / s.count)} টাকা${s.key == 'son' || s.key == 'daughter' || s.key == 'brother' || s.key == 'sister' ? ' (পুত্র/ভাই কন্যা/বোনের দ্বিগুণ পায়)' : ''}', style: TextStyle(fontSize: 12.5, color: context.softText)),
              ],
            ]),
          ),
        ),
      for (final n in r.notes)
        Padding(padding: const EdgeInsets.only(bottom: 6), child: Text('• $n', style: TextStyle(fontSize: 13, height: 1.5, color: context.softText))),
    ];
  }
}
