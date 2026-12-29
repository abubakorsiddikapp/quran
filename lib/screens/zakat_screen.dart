import 'package:flutter/material.dart';
import '../services/ads.dart'; 
import '../core/bn.dart';
import '../core/theme.dart';
import '../widgets/common.dart';

class ZakatScreen extends StatefulWidget {
  const ZakatScreen({super.key});
  @override
  State<ZakatScreen> createState() => _ZakatScreenState();
}

class _ZakatScreenState extends State<ZakatScreen> {
  final _c = {for (final k in ['cash', 'gold', 'silver', 'biz', 'other', 'debt', 'nisab']) k: TextEditingController()};

  double _v(String k) => double.tryParse(_c[k]!.text.replaceAll(',', '').trim()) ?? 0;

  @override
  void dispose() {
    for (final c in _c.values) {
      c.dispose();
    }
    super.dispose();
  }

  Widget _field(String k, String label, {String? hint}) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: TextField(
          controller: _c[k],
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          onChanged: (_) => setState(() {}),
          decoration: InputDecoration(
            labelText: label,
            helperText: hint,
            prefixText: '৳ ',
            filled: true,
            fillColor: context.cardColor,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final assets = _v('cash') + _v('gold') + _v('silver') + _v('biz') + _v('other');
    final net = assets - _v('debt');
    final nisab = _v('nisab');
    final due = nisab > 0 && net >= nisab;
    final zakat = due ? net * 0.025 : 0.0;

    return Scaffold(
      appBar: AppBar(title: const Text('যাকাত হিসাব')),
      bottomNavigationBar: const AdSlot(slot: 'zakat_bottom', sticky: true, safeBottom: true),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
        children: [
          _field('nisab', 'নিসাব (সাড়ে ৫২ তোলা রুপার বর্তমান মূল্য)', hint: 'বাজারদর দেখে নিজে লিখুন — যাকাত ফরজ হওয়ার ন্যূনতম সম্পদ'),
          const SectionTitle('আপনার সম্পদ'),
          _field('cash', 'নগদ টাকা ও ব্যাংক ব্যালেন্স'),
          _field('gold', 'স্বর্ণের বর্তমান মূল্য'),
          _field('silver', 'রুপার বর্তমান মূল্য'),
          _field('biz', 'ব্যবসার পণ্যের মূল্য'),
          _field('other', 'অন্যান্য প্রাপ্য/সঞ্চয়'),
          const SectionTitle('দেনা'),
          _field('debt', 'পরিশোধযোগ্য ঋণ'),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(gradient: Brand.heroGradient, borderRadius: BorderRadius.circular(24)),
            child: Column(
              children: [
                Text('নিট সম্পদ: ৳ ${bn(net.toStringAsFixed(0))}', style: const TextStyle(color: Colors.white70)),
                const SizedBox(height: 8),
                Text(
                  nisab <= 0
                      ? 'প্রথমে নিসাবের মান লিখুন'
                      : due
                          ? 'আপনার যাকাত: ৳ ${bn(zakat.toStringAsFixed(0))}'
                          : 'নিসাবের কম — যাকাত ফরজ নয়',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Brand.gold, fontSize: 24, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 6),
                const Text('(নিট সম্পদের ২.৫%)', style: TextStyle(color: Color(0xFFDCE8E3), fontSize: 12)),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Text('এটি সাধারণ হিসাব সহায়ক। বিশেষ ক্ষেত্রে (ঋণ, ব্যবসা, বছরপূর্তি ইত্যাদি) নির্ভরযোগ্য আলেম/মুফতির পরামর্শ নিন।',
              style: TextStyle(color: context.softText, fontSize: 12.5, height: 1.6)),
        ],
      ),
    );
  }
}
