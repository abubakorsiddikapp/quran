import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/audio_controller.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import '../core/theme.dart';
import '../core/bn.dart';
import '../models/models.dart';
import '../services/boot.dart';
import '../services/prayer_service.dart';
import '../services/prefs.dart';
import '../services/quran_service.dart';
import '../services/remote.dart';
import '../widgets/common.dart';
import 'package:geolocator/geolocator.dart';
import 'about_screens.dart';
import 'prayer_screen.dart';
import 'surah_alarm_screen.dart';

Future<void> showFeedbackDialog(BuildContext context) async {
  final c = TextEditingController();
  await showDialog(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('মতামত ও সমস্যা জানান'),
      content: TextField(
        controller: c,
        maxLines: 5,
        maxLength: 800,
        decoration: const InputDecoration(hintText: 'আপনার মতামত লিখুন...', border: OutlineInputBorder()),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('বাতিল')),
        FilledButton(
          onPressed: () async {
            final text = c.text.trim();
            if (text.isEmpty) return;
            Navigator.pop(ctx);
            try {
              await Boot.sendFeedback(text);
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('ধন্যবাদ! আপনার মতামত পৌঁছে গেছে।')));
              }
            } catch (_) {
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('পাঠানো যায়নি। ইন্টারনেট দেখে আবার চেষ্টা করুন।')));
              }
            }
          },
          child: const Text('পাঠান'),
        ),
      ],
    ),
  );
}

/// যোগাযোগ — অ্যাপ থেকে সরাসরি বার্তা অথবা ইমেইল
Future<void> showContactSheet(BuildContext context) async {
  final hub = context.read<RemoteHub>();
  final email = hub.link('email').trim();
  await showModalBottomSheet(
    context: context,
    showDragHandle: true,
    builder: (ctx) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 0, 18, 18),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('যোগাযোগ করুন', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
          const SizedBox(height: 4),
          Text('মতামত, সমস্যা বা পরামর্শ — যেভাবে সুবিধা, জানান।', style: TextStyle(color: ctx.softText)),
          const SizedBox(height: 12),
          if (email.isNotEmpty)
            SoftCard(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              onTap: () async {
                Navigator.pop(ctx);
                final subject = Uri.encodeComponent('${AppInfo.name} — মতামত');
                final body = Uri.encodeComponent('\n\n—\nঅ্যাপ: ${AppInfo.name} (সংস্করণ ${Boot.version})');
                final ok = await launchUrl(Uri.parse('mailto:$email?subject=$subject&body=$body'));
                if (!ok && context.mounted) {
                  await Clipboard.setData(ClipboardData(text: email));
                  if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('মেইল অ্যাপ পাওয়া যায়নি। ঠিকানা কপি হয়েছে: $email')));
                }
              },
              child: Row(children: [
                const IconBadge(Icons.alternate_email_rounded, size: 42, gold: true),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const Text('ইমেইল পাঠান', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15.5)),
                    Text(email, style: TextStyle(color: ctx.softText, fontSize: 12.5)),
                  ]),
                ),
                const Icon(Icons.chevron_right_rounded),
              ]),
            ),
          if (email.isNotEmpty) const SizedBox(height: 10),
          SoftCard(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            onTap: () {
              Navigator.pop(ctx);
              showFeedbackDialog(context);
            },
            child: Row(children: [
              const IconBadge(Icons.chat_bubble_rounded, size: 42),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: const [
                  Text('অ্যাপ থেকেই বার্তা লিখুন', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15.5)),
                  Text('মেইল অ্যাপ ছাড়াই সরাসরি পৌঁছে যাবে', style: TextStyle(fontSize: 12.5)),
                ]),
              ),
              const Icon(Icons.chevron_right_rounded),
            ]),
          ),
        ]),
      ),
    ),
  );
}

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});
  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  int? _dl; // ডাউনলোড অগ্রগতি
  bool _dlCancel = false;

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppSettings>();
    final hub = context.watch<RemoteHub>();
    final p = context.watch<PrayerService>();
    final reciterName = hub.reciters.firstWhere((r) => r.id == s.reciter, orElse: () => const Reciter('', 'ডিফল্ট')).name;

    Widget tile(IconData i, String t, String sub, {Widget? trailing, VoidCallback? onTap}) => Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: SoftCard(
            onTap: onTap,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Row(
              children: [
                IconBadge(i, size: 40),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(t, style: const TextStyle(fontWeight: FontWeight.w700)),
                      Text(sub, style: TextStyle(fontSize: 12, color: context.softText)),
                    ],
                  ),
                ),
                if (trailing != null) trailing,
              ],
            ),
          ),
        );

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('সেটিংস'),
            Text('অ্যাপ আপনার পছন্দমতো সাজিয়ে নিন', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w400, color: context.softText)),
          ],
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(10, 4, 10, 24),
        children: [
          Container(
            margin: const EdgeInsets.only(bottom: 6),
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              gradient: Brand.heroGradient,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: Brand.gold.withOpacity(0.35)),
              boxShadow: [BoxShadow(color: Brand.emerald.withOpacity(0.25), blurRadius: 16, offset: const Offset(0, 6))],
            ),
            child: Row(children: [
              Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(shape: BoxShape.circle, color: Brand.gold.withOpacity(0.18), border: Border.all(color: Brand.gold.withOpacity(0.6))),
                child: const Icon(Icons.tune_rounded, color: Brand.gold),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Text(AppInfo.name, style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800)),
                  Text('সংস্করণ ${bn(Boot.version)} • সব সেটিংস এক জায়গায়', style: const TextStyle(color: Colors.white70, fontSize: 12.5)),
                ]),
              ),
            ]),
          ),
          const SectionTitle('কুরআন'),
          tile(Icons.alarm_add_rounded, 'সুরা অ্যালার্ম', 'নির্দিষ্ট সময়ে পছন্দের সুরা বাজবে', trailing: const Icon(Icons.chevron_right_rounded), onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SurahAlarmScreen()))),
          tile(Icons.record_voice_over_rounded, 'ক্বারী পরিবর্তন', reciterName, trailing: const Icon(Icons.chevron_right_rounded), onTap: () {
            showModalBottomSheet(
              context: context,
              showDragHandle: true,
              builder: (ctx) => SafeArea(
                child: ListView(shrinkWrap: true, children: [
                  for (final r in hub.reciters)
                    ListTile(
                      title: Text(r.name),
                      trailing: s.reciter == r.id ? Icon(Icons.check_circle_rounded, color: ctx.accent) : null,
                      onTap: () {
                        s.reciter = r.id;
                        Navigator.pop(ctx);
                      },
                    ),
                ]),
              ),
            );
          }),
          tile(Icons.menu_book_rounded, 'অনুবাদের সংস্করণ', s.trSource == 'taisirul' ? 'তাইসিরুল কুরআন' : 'মুহিউদ্দীন খান',
              trailing: const Icon(Icons.chevron_right_rounded), onTap: () {
            showModalBottomSheet(
              context: context,
              showDragHandle: true,
              builder: (ctx) => SafeArea(
                child: ListView(shrinkWrap: true, children: [
                  for (final o in const [['taisirul', 'তাইসিরুল কুরআন (তাওহীদ পাবলিকেশন্স)'], ['muhiuddin', 'মুহিউদ্দীন খান']])
                    ListTile(
                      title: Text(o[1]),
                      trailing: s.trSource == o[0] ? Icon(Icons.check_circle_rounded, color: ctx.accent) : null,
                      onTap: () {
                        s.trSource = o[0];
                        Navigator.pop(ctx);
                      },
                    ),
                ]),
              ),
            );
          }),
          tile(Icons.translate_rounded, 'বাংলা অনুবাদ', 'প্রতিটি আয়াতের নিচে অনুবাদ দেখান',
              trailing: Switch(value: s.showTranslation, onChanged: (v) => s.showTranslation = v)),
          if (hub.sub('wbw')['enabled'] == true)
            tile(Icons.abc_rounded, 'শব্দার্থ', 'প্রতিটি আরবি শব্দের নিচে বাংলা অর্থ',
                trailing: Switch(value: s.showWords, onChanged: (v) => s.showWords = v)),
          tile(Icons.record_voice_over_outlined, 'বাংলা উচ্চারণ', 'আয়াতের নিচে উচ্চারণ দেখান',
              trailing: Switch(value: s.showTranslit, onChanged: (v) => s.showTranslit = v)),
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: SoftCard(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: const [
                  IconBadge(Icons.chrome_reader_mode_rounded, size: 40),
                  SizedBox(width: 12),
                  Expanded(child: Text('পড়ার ধরন', style: TextStyle(fontWeight: FontWeight.w700))),
                ]),
                const SizedBox(height: 10),
                Wrap(spacing: 8, children: [
                  for (final m in const [['ayah', 'আয়াত'], ['word', 'শব্দ'], ['page', 'পাঠ']])
                    ChoiceChip(label: Text(m[1]), selected: s.readMode == m[0], onSelected: (_) => s.readMode = m[0]),
                ]),
              ]),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: SoftCard(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  const IconBadge(Icons.flag_rounded, size: 40),
                  const SizedBox(width: 12),
                  const Expanded(child: Text('দৈনিক তিলাওয়াতের লক্ষ্য', style: TextStyle(fontWeight: FontWeight.w700))),
                  Text('${bn(s.dailyGoal)} আয়াত', style: TextStyle(color: context.softText)),
                ]),
                const SizedBox(height: 10),
                Wrap(spacing: 8, children: [
                  for (final g in const [5, 10, 20, 50, 100])
                    ChoiceChip(label: Text(bn(g)), selected: s.dailyGoal == g, onSelected: (_) => s.dailyGoal = g),
                ]),
              ]),
            ),
          ),
          SoftCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  const Icon(Icons.format_size_rounded),
                  const SizedBox(width: 10),
                  const Expanded(child: Text('আরবি লেখার আকার', style: TextStyle(fontWeight: FontWeight.w700))),
                  Text(bn(s.arabicSize.round())),
                ]),
                Slider(value: s.arabicSize, min: 22, max: 52, onChanged: (v) => s.arabicSize = v),
                Directionality(
                  textDirection: TextDirection.rtl,
                  child: Center(child: Text(QuranService.instance.bismillah ?? QuranService.bismillahFallback, style: arabicStyle(s.arabicSize))),
                ),
                const SizedBox(height: 10),
                const Divider(height: 1),
                const SizedBox(height: 10),
                Row(children: const [
                  Icon(Icons.font_download_rounded),
                  SizedBox(width: 10),
                  Expanded(child: Text('আরবি লেখার ফন্ট', style: TextStyle(fontWeight: FontWeight.w700))),
                ]),
                const SizedBox(height: 8),
                Wrap(spacing: 8, runSpacing: 8, children: [
                  for (final f in ArabicFonts.options)
                    ChoiceChip(
                      label: Text('${f.$2} • ${f.$3}'),
                      selected: s.arabicFont == f.$1,
                      onSelected: (_) => s.arabicFont = f.$1,
                    ),
                ]),
                const SizedBox(height: 6),
                Text('কুরআন, দোয়া, আসমাউল হুসনাসহ সব আরবি লেখায় প্রযোজ্য। প্রথমবার ফন্ট নামাতে ইন্টারনেট লাগতে পারে।',
                    style: TextStyle(fontSize: 11.5, color: context.softText)),
              ],
            ),
          ),
          const SizedBox(height: 10),
          tile(
            Icons.download_for_offline_rounded,
            'অফলাইনের জন্য নামিয়ে রাখুন',
            _dl == null
                ? 'সব সূরার আরবি ও অনুবাদ ফোনে সংরক্ষণ (চাপলে শুরু হবে)'
                : (_dlCancel ? 'বাতিল হচ্ছে...' : 'ডাউনলোড হচ্ছে... ${bn(_dl!)}/${bn(114)}'),
            trailing: _dl == null
                ? const Icon(Icons.chevron_right_rounded)
                : TextButton.icon(
                    style: TextButton.styleFrom(foregroundColor: Colors.redAccent),
                    onPressed: _dlCancel ? null : () => setState(() => _dlCancel = true),
                    icon: const Icon(Icons.close_rounded, size: 18),
                    label: const Text('বাতিল'),
                  ),
            onTap: _dl != null
                ? null
                : () async {
                    final ok = await showDialog<bool>(
                      context: context,
                      builder: (c) => AlertDialog(
                        title: const Text('সব সূরা নামাবেন?'),
                        content: const Text('১১৪টি সূরার আরবি ও অনুবাদ ফোনে নামবে, যাতে ইন্টারনেট ছাড়াও পড়া যায়। চালানোর সময় যেকোনো মুহূর্তে "বাতিল" চাপা যাবে।'),
                        actions: [TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('না')), FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('নামান'))],
                      ),
                    );
                    if (ok != true) return;
                    setState(() {
                      _dl = 0;
                      _dlCancel = false;
                    });
                    try {
                      final done = await QuranService.instance.downloadAll((d) {
                        if (mounted) setState(() => _dl = d);
                      }, cancelled: () => _dlCancel);
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(done ? 'সব সূরা অফলাইনের জন্য প্রস্তুত' : 'ডাউনলোড বাতিল করা হয়েছে (যা নেমেছে তা থাকবে)')));
                      }
                    } catch (_) {
                      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('ডাউনলোড থেমে গেছে। ইন্টারনেট দেখে আবার চেষ্টা করুন।')));
                    }
                    if (mounted) setState(() => _dl = null);
                  },
          ),
          const SectionTitle('নামাজ ও তারিখ'),
          tile(Icons.location_on_rounded, 'লোকেশন', p.place, trailing: const Icon(Icons.chevron_right_rounded), onTap: () => showLocationSheet(context)),
          tile(Icons.my_location_rounded, 'স্বয়ংক্রিয় লোকেশন', 'ফোনের অবস্থান থেকে নিজে নিজে এলাকা ঠিক করবে',
              trailing: Switch(
                value: s.autoLocation,
                onChanged: (v) {
                  s.autoLocation = v;
                  if (v) p.refreshLocation();
                },
              )),
          tile(Icons.mosque_rounded, 'আসরের হিসাব', s.asrHanafi ? 'হানাফী (ছায়া দ্বিগুণ)' : 'শাফিয়ী/মালিকী/হাম্বলী (ছায়া সমান)',
              trailing: Switch(
                value: s.asrHanafi,
                onChanged: (v) {
                  s.asrHanafi = v;
                  p.scheduleAll();
                },
              )),
          tile(Icons.volume_up_rounded, 'ওয়াক্তে আজান', 'নামাজের সময় হলে নিজে থেকে আজান বাজবে',
              trailing: Switch(
                value: s.adhanSound,
                onChanged: (v) {
                  s.adhanSound = v;
                  p.scheduleAll();
                },
              )),
          tile(Icons.schedule_rounded, 'জোহরের আজান দেরিতে', s.dhuhrDelay == 0 ? 'ওয়াক্ত শুরু হতেই বাজবে' : 'ওয়াক্ত শুরুর ${bn(s.dhuhrDelay)} মিনিট পরে বাজবে',
              trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                IconButton(
                  visualDensity: VisualDensity.compact,
                  onPressed: s.dhuhrDelay <= 0
                      ? null
                      : () {
                          s.dhuhrDelay = s.dhuhrDelay - 5;
                          p.scheduleAll();
                        },
                  icon: const Icon(Icons.remove_circle_outline_rounded),
                ),
                Text(bn(s.dhuhrDelay), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  onPressed: s.dhuhrDelay >= 90
                      ? null
                      : () {
                          s.dhuhrDelay = s.dhuhrDelay + 5;
                          p.scheduleAll();
                        },
                  icon: const Icon(Icons.add_circle_outline_rounded),
                ),
              ])),
          tile(
            Icons.headphones_rounded,
            'আজান শুনে দেখুন',
            'সেটিংস থেকেই শুনুন (ইন্টারনেট লাগবে)',
            trailing: Row(mainAxisSize: MainAxisSize.min, children: [
              TextButton.icon(
                onPressed: () => context.read<AudioController>().previewAdhan('https://abubakorsiddikapp.github.io/quran/audio/adhan.mp3', 'আজান'),
                icon: Icon(context.watch<AudioController>().previewing == 'https://abubakorsiddikapp.github.io/quran/audio/adhan.mp3' ? Icons.stop_rounded : Icons.play_arrow_rounded),
                label: const Text('আজান'),
              ),
              TextButton.icon(
                onPressed: () => context.read<AudioController>().previewAdhan('https://abubakorsiddikapp.github.io/quran/audio/adhan_fajr.mp3', 'ফজরের আজান'),
                icon: Icon(context.watch<AudioController>().previewing == 'https://abubakorsiddikapp.github.io/quran/audio/adhan_fajr.mp3' ? Icons.stop_rounded : Icons.play_arrow_rounded),
                label: const Text('ফজর'),
              ),
            ]),
          ),
          if (s.adminHijri != null)
            tile(Icons.calendar_month_rounded, 'হিজরি তারিখ (চাঁদ দেখা অনুযায়ী)', 'ঘোষণা অনুযায়ী অ্যাপ নিজেই ঠিক করেছে — আপনাকে কিছু করতে হবে না',
                trailing: Text(s.adminHijri! > 0 ? '+${bn(s.adminHijri!)}' : (s.adminHijri! < 0 ? '−${bn(-s.adminHijri!)}' : bn(0)), style: const TextStyle(fontWeight: FontWeight.w800)))
          else
          tile(Icons.calendar_month_rounded, 'হিজরি তারিখ সংশোধন', 'চাঁদ দেখার সাথে মেলাতে (বাংলাদেশে সাধারণত −১ দিন)',
              trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                IconButton(onPressed: () => s.hijriOffset = s.hijriOffset - 1, icon: const Icon(Icons.remove_circle_outline_rounded)),
                Text(s.hijriOffset > 0 ? '+${bn(s.hijriOffset)}' : (s.hijriOffset < 0 ? '−${bn(-s.hijriOffset)}' : bn(0)), style: const TextStyle(fontWeight: FontWeight.w800)),
                IconButton(onPressed: () => s.hijriOffset = s.hijriOffset + 1, icon: const Icon(Icons.add_circle_outline_rounded)),
              ])),
          const SectionTitle('আজকের আয়াত'),
          tile(Icons.auto_awesome_rounded, 'প্রতিদিন একটি আয়াত', 'নির্ধারিত সময়ে নোটিফিকেশনে আরবি ও বাংলা অনুবাদ',
              trailing: Switch(
                value: s.dailyAyahOn,
                onChanged: (v) {
                  s.dailyAyahOn = v;
                  p.scheduleDailyAyah();
                },
              )),
          if (s.dailyAyahOn)
            tile(Icons.schedule_rounded, 'আয়াতের সময়', bnTime(DateTime(2000, 1, 1, s.dailyAyahMin ~/ 60, s.dailyAyahMin % 60)),
                trailing: const Icon(Icons.chevron_right_rounded), onTap: () async {
              final t = await showTimePicker(context: context, initialTime: TimeOfDay(hour: s.dailyAyahMin ~/ 60, minute: s.dailyAyahMin % 60));
              if (t != null) {
                s.dailyAyahMin = t.hour * 60 + t.minute;
                p.scheduleDailyAyah();
              }
            }),
          const SectionTitle('তাসবীহ ও নোটিফিকেশন'),
          tile(Icons.vibration_rounded, 'তাসবীহে ভাইব্রেশন', 'প্রতি গণনায় হালকা কাঁপুনি',
              trailing: Switch(value: s.tasbihVibrate, onChanged: (v) => s.tasbihVibrate = v)),
          tile(Icons.notifications_active_rounded, 'নোটিফিকেশন সেটিংস', 'আজান ও অ্যালার্মের অনুমতি ফোনের সেটিংসে দেখুন',
              trailing: const Icon(Icons.open_in_new_rounded, size: 20), onTap: () => Geolocator.openAppSettings()),
          const SectionTitle('থিম'),
          SoftCard(
            child: SegmentedButton<ThemeMode>(
              segments: const [
                ButtonSegment(value: ThemeMode.system, label: Text('ফোনের মতো'), icon: Icon(Icons.phone_android_rounded)),
                ButtonSegment(value: ThemeMode.light, label: Text('দিন'), icon: Icon(Icons.light_mode_rounded)),
                ButtonSegment(value: ThemeMode.dark, label: Text('রাত'), icon: Icon(Icons.dark_mode_rounded)),
              ],
              selected: {s.themeMode},
              onSelectionChanged: (v) => s.themeMode = v.first,
            ),
          ),
          const SectionTitle('সহায়তা'),
          tile(Icons.share_rounded, 'অ্যাপ শেয়ার করুন', 'সাদকায়ে জারিয়ার নিয়তে বন্ধুদের পাঠান', onTap: () {
            final url = hub.shareLink;
            Share.share('${hub.config['shareText']}${url.isNotEmpty ? '\n$url' : ''}');
          }),
          if (hub.link('playStore').isNotEmpty)
            tile(Icons.star_rate_rounded, 'রেটিং দিন', 'প্লে স্টোরে আপনার মতামত', onTap: () => launchUrl(Uri.parse(hub.link('playStore')), mode: LaunchMode.externalApplication)),
          tile(Icons.mail_rounded, 'যোগাযোগ', 'ইমেইল বা অ্যাপ থেকে বার্তা পাঠান', onTap: () => showContactSheet(context)),
          if (hub.link('privacy').isNotEmpty)
            tile(Icons.privacy_tip_rounded, 'প্রাইভেসি পলিসি', '', onTap: () => launchUrl(Uri.parse(hub.link('privacy')), mode: LaunchMode.externalApplication)),
          const SectionTitle('তথ্য'),
          tile(Icons.info_outline_rounded, 'অ্যাপ সম্পর্কে', 'অ্যাপে কী কী সুবিধা আছে',
              trailing: const Icon(Icons.chevron_right_rounded), onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AboutAppScreen()))),
          tile(Icons.groups_rounded, 'ডেভেলপার সম্পর্কে', 'অ্যাপ নির্মাতার পরিচয়',
              trailing: const Icon(Icons.chevron_right_rounded), onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const DeveloperScreen()))),
          const SizedBox(height: 16),
          Center(
            child: Text('${AppInfo.name} • সংস্করণ ${bn(Boot.version)}\nকুরআনের টেক্সট: Tanzil • অনুবাদ: তাইসিরুল কুরআন (Quran.com), মুহিউদ্দীন খান (Tanzil)\nহাদিস: hadith-api',
                textAlign: TextAlign.center, style: TextStyle(color: context.softText, fontSize: 12, height: 1.6)),
          ),
        ],
      ),
    );
  }
}
