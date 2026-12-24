import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/bn.dart';
import '../core/theme.dart';
import '../services/prefs.dart';
import '../services/quran_service.dart';
import '../services/remote.dart';
import '../services/surah_alarm.dart';
import '../widgets/common.dart';

/// সুরা অ্যালার্ম: সময় ঠিক করুন, সুরা বাছুন — সেই সময়ে নিজে থেকে তিলাওয়াত বাজবে।
/// [initialSurah] দিলে সরাসরি সেই সুরা দিয়ে নতুন অ্যালার্ম তৈরির শিট খোলে।
class SurahAlarmScreen extends StatefulWidget {
  const SurahAlarmScreen({super.key, this.initialSurah});
  final int? initialSurah;
  @override
  State<SurahAlarmScreen> createState() => _SurahAlarmScreenState();
}

class _SurahAlarmScreenState extends State<SurahAlarmScreen> {
  final svc = SurahAlarmService.instance;

  @override
  void initState() {
    super.initState();
    svc.addListener(_r);
    svc.load().then((_) {
      if (widget.initialSurah != null && mounted) {
        WidgetsBinding.instance.addPostFrameCallback((_) => _edit(null, surah: widget.initialSurah));
      }
    });
  }

  void _r() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    svc.removeListener(_r);
    super.dispose();
  }

  String _until(Duration d) {
    final h = d.inHours;
    final m = d.inMinutes % 60;
    if (h == 0) return '${bn(m == 0 ? 1 : m)} মিনিট পরে';
    return '${bn(h)} ঘণ্টা ${bn(m)} মিনিট পরে';
  }

  Future<void> _edit(SurahAlarmItem? a, {int? surah}) async {
    final s = context.read<AppSettings>();
    final hub = context.read<RemoteHub>();
    final res = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _AlarmEditor(existing: a, defaultSurah: surah ?? s.lastSurah.clamp(1, 114).toInt(), defaultReciter: s.reciter, hub: hub),
    );
    if (res == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('অ্যালার্ম চালু হয়েছে')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final q = QuranService.instance;
    final next = svc.untilNext();
    final nextA = svc.upcoming;
    return Scaffold(
      appBar: AppBar(title: const Text('সুরা অ্যালার্ম')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _edit(null),
        backgroundColor: Brand.gold,
        foregroundColor: const Color(0xFF2A1F00),
        icon: const Icon(Icons.add_alarm_rounded),
        label: const Text('নতুন অ্যালার্ম', style: TextStyle(fontWeight: FontWeight.w800)),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(10, 4, 10, 100),
        children: [
          // ---- হিরো: এটা কী কাজ করে ----
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(26),
              gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFF1B5E4D), Color(0xFF0B2A21)]),
              border: Border.all(color: Brand.gold.withAlpha(120)),
              boxShadow: [BoxShadow(color: Brand.gold.withAlpha(30), blurRadius: 24, offset: const Offset(0, 8))],
            ),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Container(
                  width: 54,
                  height: 54,
                  decoration: BoxDecoration(shape: BoxShape.circle, gradient: const LinearGradient(colors: [Color(0xFFF6DC8E), Color(0xFFD9A93F)]), boxShadow: [BoxShadow(color: Brand.gold.withAlpha(90), blurRadius: 16)]),
                  child: const Icon(Icons.alarm_on_rounded, color: Color(0xFF2A1F00), size: 28),
                ),
                const SizedBox(width: 14),
                const Expanded(
                  child: Text('তিলাওয়াত দিয়ে শুরু হোক দিন', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w900, height: 1.25)),
                ),
              ]),
              const SizedBox(height: 12),
              const Text(
                'আপনার পছন্দের সময় ও সুরা ঠিক করে রাখুন। সেই সময়ে ফোন নিজে থেকেই সুরাটি তিলাওয়াত শুরু করবে — অ্যাপ বন্ধ থাকলেও।',
                style: TextStyle(color: Color(0xFFDCE8E3), fontSize: 13.5, height: 1.5),
              ),
              const SizedBox(height: 14),
              Row(children: const [
                _Step('১', 'সময়', Icons.schedule_rounded),
                _Arrow(),
                _Step('২', 'সুরা', Icons.menu_book_rounded),
                _Arrow(),
                _Step('৩', 'ক্বারী', Icons.record_voice_over_rounded),
                _Arrow(),
                _Step('✓', 'বাজবে', Icons.volume_up_rounded),
              ]),
              if (next != null && nextA != null) ...[
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                  decoration: BoxDecoration(color: Colors.black.withAlpha(60), borderRadius: BorderRadius.circular(14), border: Border.all(color: Brand.gold.withAlpha(70))),
                  child: Row(children: [
                    const Icon(Icons.timer_outlined, color: Brand.gold, size: 18),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text('পরের তিলাওয়াত: সূরা ${q.surah(nextA.surah).bn} • ${_until(next)}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 13)),
                    ),
                  ]),
                ),
              ],
            ]),
          ),
          const SizedBox(height: 14),
          if (!svc.loaded)
            const Padding(padding: EdgeInsets.all(40), child: Center(child: CircularProgressIndicator()))
          else if (svc.items.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 30),
              child: EmptyState(Icons.alarm_add_rounded, 'কোনো অ্যালার্ম নেই।\nনিচের "নতুন অ্যালার্ম" চেপে প্রথমটি বসান।'),
            )
          else
            for (final a in svc.items) _card(context, a),
          const SizedBox(height: 8),
          SoftCard(
            padding: const EdgeInsets.all(14),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Icon(Icons.lightbulb_rounded, color: context.accent, size: 20),
                const SizedBox(width: 8),
                const Text('ঠিকমতো বাজার জন্য', style: TextStyle(fontWeight: FontWeight.w800)),
              ]),
              const SizedBox(height: 8),
              for (final t in const [
                'অ্যালার্ম বসানোর সময় একবার ইন্টারনেট চালু রাখুন — অডিও ফোনে নেমে গেলে পরে নেট ছাড়াই বাজবে।',
                'ফোনের সেটিংসে এই অ্যাপের ব্যাটারি "সীমাহীন/Unrestricted" ও "অটো-স্টার্ট" চালু রাখুন (Oppo/Realme/Xiaomi ফোনে জরুরি)।',
                'বাজার সময় নোটিফিকেশনের "বন্ধ করুন" বাটনে চাপলে থামবে। ফোনের ভলিউম (অ্যালার্ম) শুনতে পাওয়ার মতো রাখুন।',
              ])
                Padding(
                  padding: const EdgeInsets.only(bottom: 5),
                  child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('• ', style: TextStyle(color: context.accent, fontWeight: FontWeight.w900)),
                    Expanded(child: Text(t, style: TextStyle(fontSize: 12.5, height: 1.45, color: context.softText))),
                  ]),
                ),
            ]),
          ),
        ],
      ),
    );
  }

  Widget _card(BuildContext context, SurahAlarmItem a) {
    final q = QuranService.instance;
    final m = q.surah(a.surah);
    final t = DateTime(2000, 1, 1, a.hour, a.minute);
    final on = a.enabled;
    final dark = context.isDark;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Opacity(
        opacity: on ? 1 : .62,
        child: SoftCard(
          padding: const EdgeInsets.fromLTRB(16, 12, 10, 12),
          onTap: () => _edit(a),
          child: Row(children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                  Text(bnClock(t), style: TextStyle(fontSize: 38, fontWeight: FontWeight.w900, height: 1, color: on ? (dark ? Brand.gold : Brand.emerald) : context.softText)),
                  const SizedBox(width: 6),
                  Padding(padding: const EdgeInsets.only(bottom: 4), child: Text(ampm(t), style: TextStyle(fontWeight: FontWeight.w800, color: context.softText))),
                ]),
                const SizedBox(height: 8),
                Row(children: [
                  Icon(Icons.menu_book_rounded, size: 16, color: context.accent),
                  const SizedBox(width: 6),
                  Expanded(child: Text('সূরা ${m.bn}  •  ${m.ar}', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14))),
                ]),
                const SizedBox(height: 3),
                Row(children: [
                  Icon(Icons.record_voice_over_rounded, size: 14, color: context.softText),
                  const SizedBox(width: 6),
                  Expanded(child: Text(a.reciterName.isEmpty ? 'ক্বারী' : a.reciterName, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12, color: context.softText))),
                ]),
                const SizedBox(height: 8),
                Wrap(spacing: 6, children: [
                  _Pill(a.repeat ? 'প্রতিদিন' : 'একবার', a.repeat ? Icons.repeat_rounded : Icons.looks_one_rounded),
                  _Pill('${bn(m.ayahs)} আয়াত', Icons.format_list_numbered_rounded),
                ]),
              ]),
            ),
            Switch(
              value: on,
              onChanged: (v) async {
                final err = await svc.toggle(a, v);
                if (err != null && context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(err)));
              },
            ),
          ]),
        ),
      ),
    );
  }
}

class _Step extends StatelessWidget {
  const _Step(this.n, this.t, this.i);
  final String n, t;
  final IconData i;
  @override
  Widget build(BuildContext context) => Expanded(
        child: Column(children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(shape: BoxShape.circle, color: Brand.gold.withAlpha(36), border: Border.all(color: Brand.gold.withAlpha(150))),
            child: Icon(i, color: Brand.gold, size: 19),
          ),
          const SizedBox(height: 5),
          Text(t, style: const TextStyle(color: Colors.white, fontSize: 11.5, fontWeight: FontWeight.w700)),
        ]),
      );
}

class _Arrow extends StatelessWidget {
  const _Arrow();
  @override
  Widget build(BuildContext context) => Padding(padding: const EdgeInsets.only(bottom: 18), child: Icon(Icons.chevron_right_rounded, color: Brand.gold.withAlpha(150), size: 18));
}

class _Pill extends StatelessWidget {
  const _Pill(this.t, this.i);
  final String t;
  final IconData i;
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(color: Brand.gold.withAlpha(30), borderRadius: BorderRadius.circular(12), border: Border.all(color: Brand.gold.withAlpha(80))),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(i, size: 12, color: context.accent),
          const SizedBox(width: 4),
          Text(t, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
        ]),
      );
}

// ------------------------------------------------------------------ অ্যালার্ম তৈরি/সম্পাদনা শিট
class _AlarmEditor extends StatefulWidget {
  const _AlarmEditor({required this.existing, required this.defaultSurah, required this.defaultReciter, required this.hub});
  final SurahAlarmItem? existing;
  final int defaultSurah;
  final String defaultReciter;
  final RemoteHub hub;
  @override
  State<_AlarmEditor> createState() => _AlarmEditorState();
}

class _AlarmEditorState extends State<_AlarmEditor> {
  late TimeOfDay time;
  late int surah;
  late String rid;
  late bool repeat;
  bool saving = false;
  String? error;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    time = e != null ? TimeOfDay(hour: e.hour, minute: e.minute) : const TimeOfDay(hour: 5, minute: 0);
    surah = e?.surah ?? widget.defaultSurah;
    rid = e?.reciterId ?? widget.defaultReciter;
    repeat = e?.repeat ?? true;
  }

  String get reciterName {
    for (final r in widget.hub.reciters) {
      if (r.id == rid) return r.name;
    }
    return '';
  }

  Future<void> _pickSurah() async {
    final q = QuranService.instance;
    final picked = await showModalBottomSheet<int>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) {
        var f = '';
        return StatefulBuilder(builder: (ctx, setS) {
          final list = [for (final m in q.surahs) if (f.isEmpty || m.bn.contains(f) || '${m.n}' == f || m.ar.contains(f)) m];
          return SizedBox(
            height: MediaQuery.of(ctx).size.height * .78,
            child: Column(children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: TextField(
                  onChanged: (v) => setS(() => f = v.trim()),
                  decoration: InputDecoration(hintText: 'সুরার নাম বা নম্বর', prefixIcon: const Icon(Icons.search_rounded), isDense: true, border: OutlineInputBorder(borderRadius: BorderRadius.circular(16))),
                ),
              ),
              Expanded(
                child: ListView.builder(
                  itemCount: list.length,
                  itemBuilder: (_, i) {
                    final m = list[i];
                    return ListTile(
                      leading: CircleAvatar(radius: 16, backgroundColor: Brand.gold.withAlpha(40), child: Text(bn(m.n), style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: ctx.accent))),
                      title: Text('সূরা ${m.bn}', style: const TextStyle(fontWeight: FontWeight.w700)),
                      subtitle: Text('${m.meaning} • ${bn(m.ayahs)} আয়াত'),
                      trailing: Text(m.ar, style: const TextStyle(fontSize: 17)),
                      selected: m.n == surah,
                      onTap: () => Navigator.pop(ctx, m.n),
                    );
                  },
                ),
              ),
            ]),
          );
        });
      },
    );
    if (picked != null) setState(() => surah = picked);
  }

  Future<void> _pickReciter() async {
    final picked = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: ListView(shrinkWrap: true, children: [
          for (final r in widget.hub.reciters)
            ListTile(
              leading: const Icon(Icons.record_voice_over_rounded),
              title: Text(r.name),
              trailing: r.id == rid ? Icon(Icons.check_circle_rounded, color: ctx.accent) : null,
              onTap: () => Navigator.pop(ctx, r.id),
            ),
        ]),
      ),
    );
    if (picked != null) setState(() => rid = picked);
  }

  Future<void> _save() async {
    setState(() {
      saving = true;
      error = null;
    });
    final svc = SurahAlarmService.instance;
    final e = widget.existing;
    final a = SurahAlarmItem(
      id: e?.id ?? svc.newId(),
      hour: time.hour,
      minute: time.minute,
      surah: surah,
      reciterId: rid,
      reciterName: reciterName,
      repeat: repeat,
      enabled: true,
    );
    final err = await svc.save(a);
    if (!mounted) return;
    if (err == null) {
      Navigator.pop(context, true);
    } else {
      setState(() {
        saving = false;
        error = err;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final m = QuranService.instance.surah(surah);
    final t = DateTime(2000, 1, 1, time.hour, time.minute);
    Widget row(IconData i, String label, String value, VoidCallback onTap) => InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(borderRadius: BorderRadius.circular(16), border: Border.all(color: Brand.gold.withAlpha(80)), color: context.isDark ? Colors.white.withAlpha(10) : Colors.black.withAlpha(8)),
            child: Row(children: [
              IconBadge(i, size: 38),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(label, style: TextStyle(fontSize: 11.5, color: context.softText)),
                  Text(value, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                ]),
              ),
              const Icon(Icons.chevron_right_rounded),
            ]),
          ),
        );
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(18, 0, 18, 16),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text(widget.existing == null ? 'নতুন সুরা অ্যালার্ম' : 'অ্যালার্ম সম্পাদনা', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
            const SizedBox(height: 14),
            InkWell(
              borderRadius: BorderRadius.circular(22),
              onTap: () async {
                final p = await showTimePicker(context: context, initialTime: time, helpText: 'তিলাওয়াত শুরুর সময়');
                if (p != null) setState(() => time = p);
              },
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 16),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(22),
                  gradient: const LinearGradient(colors: [Color(0xFF1B5E4D), Color(0xFF0B2A21)]),
                  border: Border.all(color: Brand.gold.withAlpha(140)),
                ),
                child: Column(children: [
                  Row(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.end, children: [
                    Text(bnClock(t), style: const TextStyle(fontSize: 54, fontWeight: FontWeight.w900, color: Brand.gold, height: 1)),
                    const SizedBox(width: 8),
                    Padding(padding: const EdgeInsets.only(bottom: 8), child: Text(ampm(t), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: Colors.white))),
                  ]),
                  const SizedBox(height: 6),
                  const Text('সময় বদলাতে চাপুন', style: TextStyle(color: Color(0xFFDCE8E3), fontSize: 12)),
                ]),
              ),
            ),
            const SizedBox(height: 12),
            row(Icons.menu_book_rounded, 'কোন সুরা বাজবে', 'সূরা ${m.bn} (${m.ar})', _pickSurah),
            const SizedBox(height: 10),
            row(Icons.record_voice_over_rounded, 'কার তিলাওয়াতে', reciterName.isEmpty ? 'ক্বারী বাছুন' : reciterName, _pickReciter),
            const SizedBox(height: 6),
            SwitchListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 4),
              title: const Text('প্রতিদিন বাজবে', style: TextStyle(fontWeight: FontWeight.w700)),
              subtitle: Text(repeat ? 'প্রতিদিন এই সময়ে' : 'শুধু একবার (পরের বার এই সময় এলে)', style: const TextStyle(fontSize: 12)),
              value: repeat,
              onChanged: (v) => setState(() => repeat = v),
            ),
            if (error != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(error!, style: const TextStyle(color: Colors.redAccent, fontSize: 12.5)),
              ),
            Row(children: [
              if (widget.existing != null)
                Padding(
                  padding: const EdgeInsets.only(right: 10),
                  child: OutlinedButton.icon(
                    onPressed: saving
                        ? null
                        : () async {
                            await SurahAlarmService.instance.remove(widget.existing!);
                            if (context.mounted) Navigator.pop(context, false);
                          },
                    icon: const Icon(Icons.delete_outline_rounded),
                    label: const Text('মুছুন'),
                  ),
                ),
              Expanded(
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(backgroundColor: Brand.gold, foregroundColor: const Color(0xFF2A1F00), padding: const EdgeInsets.symmetric(vertical: 14)),
                  onPressed: saving ? null : _save,
                  icon: saving ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2.4)) : const Icon(Icons.alarm_on_rounded),
                  label: Text(saving ? 'বসানো হচ্ছে...' : 'অ্যালার্ম চালু করুন', style: const TextStyle(fontWeight: FontWeight.w900)),
                ),
              ),
            ]),
          ]),
        ),
      ),
    );
  }
}
