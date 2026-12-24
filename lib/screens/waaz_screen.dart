import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:youtube_player_iframe/youtube_player_iframe.dart';
import '../core/theme.dart';
import '../services/remote.dart';
import '../widgets/common.dart';

/// ইউটিউব লিংক থেকে ভিডিও আইডি বের করে (watch, youtu.be, shorts, embed, live)।
String? youtubeId(String url) {
  final u = Uri.tryParse(url.trim());
  if (u == null) return null;
  final id = RegExp(r'^[A-Za-z0-9_-]{11}$');
  if (u.host.contains('youtu.be') && u.pathSegments.isNotEmpty) {
    final s = u.pathSegments.first;
    return id.hasMatch(s) ? s : null;
  }
  if (u.host.contains('youtube')) {
    final v = u.queryParameters['v'];
    if (v != null && id.hasMatch(v)) return v;
    final segs = u.pathSegments;
    for (var i = 0; i < segs.length - 1; i++) {
      if (const ['embed', 'shorts', 'live', 'v'].contains(segs[i]) && id.hasMatch(segs[i + 1])) return segs[i + 1];
    }
  }
  return null;
}

class WaazScreen extends StatelessWidget {
  const WaazScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final hub = context.watch<RemoteHub>();
    final all = hub.media;
    final cats = <String>['সব', ...{for (final m in all) ((m['category'] ?? 'ওয়াজ') as String)}];
    return DefaultTabController(
      length: cats.length,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('ওয়াজ ও গজল'),
          bottom: TabBar(isScrollable: cats.length > 3, tabAlignment: cats.length > 3 ? TabAlignment.start : null, dividerColor: Colors.transparent, labelStyle: const TextStyle(fontWeight: FontWeight.w800), tabs: [for (final c in cats) Tab(text: c)]),
        ),
        body: all.isEmpty
            ? const EmptyState(Icons.ondemand_video_rounded, 'ওয়াজ ও গজল শীঘ্রই যুক্ত হবে, ইনশাআল্লাহ।')
            : TabBarView(children: [
                for (final c in cats) _VideoList(items: [for (final m in all) if (c == 'সব' || (m['category'] ?? 'ওয়াজ') == c) m]),
              ]),
      ),
    );
  }
}

class _VideoList extends StatelessWidget {
  const _VideoList({required this.items});
  final List<Map<String, dynamic>> items;
  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const EmptyState(Icons.ondemand_video_rounded, 'এই বিভাগে এখনো কিছু নেই');
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(10, 6, 10, 24),
      itemCount: items.length,
      itemBuilder: (ctx, i) {
        final m = items[i];
        final vid = youtubeId((m['url'] ?? '') as String);
        final title = (m['title'] ?? '') as String;
        final who = (m['speaker'] ?? '') as String;
        final cat = (m['category'] ?? 'ওয়াজ') as String;
        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: SoftCard(
            padding: EdgeInsets.zero,
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => VideoPlayerScreen(items: items, index: i))),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              AspectRatio(
                aspectRatio: 16 / 9,
                child: Stack(fit: StackFit.expand, children: [
                  if (vid != null)
                    Image.network('https://img.youtube.com/vi/$vid/hqdefault.jpg', fit: BoxFit.cover, errorBuilder: (_, __, ___) => Container(color: Colors.black26, child: const Icon(Icons.ondemand_video_rounded, size: 48, color: Brand.gold)))
                  else
                    Container(color: Colors.black26, child: const Icon(Icons.ondemand_video_rounded, size: 48, color: Brand.gold)),
                  const DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0x00000000), Color(0x99000000)]))),
                  Center(
                    child: Container(
                      width: 56,
                      height: 56,
                      decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.black.withAlpha(120), border: Border.all(color: Brand.gold, width: 1.5)),
                      child: const Icon(Icons.play_arrow_rounded, color: Brand.gold, size: 36),
                    ),
                  ),
                  Positioned(
                    left: 10,
                    top: 10,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                      decoration: BoxDecoration(color: Brand.gold, borderRadius: BorderRadius.circular(12)),
                      child: Text(cat, style: const TextStyle(color: Color(0xFF2A1F00), fontSize: 11.5, fontWeight: FontWeight.w900)),
                    ),
                  ),
                ]),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(title, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15, height: 1.3)),
                  if (who.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Row(children: [
                        Icon(Icons.person_rounded, size: 15, color: context.accent),
                        const SizedBox(width: 4),
                        Expanded(child: Text(who, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12.5, color: context.softText))),
                      ]),
                    ),
                ]),
              ),
            ]),
          ),
        );
      },
    );
  }
}

/// অ্যাপের ভেতরেই ইউটিউব ভিডিও চলে; নিচে একই তালিকার পরের ভিডিওগুলো।
class VideoPlayerScreen extends StatefulWidget {
  const VideoPlayerScreen({super.key, required this.items, required this.index});
  final List<Map<String, dynamic>> items;
  final int index;
  @override
  State<VideoPlayerScreen> createState() => _VideoPlayerScreenState();
}

class _VideoPlayerScreenState extends State<VideoPlayerScreen> {
  late int _i = widget.index;
  late final YoutubePlayerController _c;

  String? _idOf(int i) => youtubeId((widget.items[i]['url'] ?? '') as String);

  @override
  void initState() {
    super.initState();
    _c = YoutubePlayerController.fromVideoId(
      videoId: _idOf(_i) ?? 'dQw4w9WgXcQ',
      autoPlay: _idOf(_i) != null,
      params: const YoutubePlayerParams(showFullscreenButton: true),
    );
  }

  @override
  void dispose() {
    _c.close();
    super.dispose();
  }

  void _play(int i) {
    final v = _idOf(i);
    setState(() => _i = i);
    if (v != null) _c.loadVideoById(videoId: v);
  }

  @override
  Widget build(BuildContext context) {
    final cur = widget.items[_i];
    final url = (cur['url'] ?? '') as String;
    return YoutubePlayerScaffold(
      controller: _c,
      aspectRatio: 16 / 9,
      builder: (context, player) => Scaffold(
        appBar: AppBar(title: Text((cur['category'] ?? 'ওয়াজ') as String)),
        body: ListView(
          padding: const EdgeInsets.only(bottom: 24),
          children: [
            if (_idOf(_i) != null)
              player
            else
              AspectRatio(
                aspectRatio: 16 / 9,
                child: Container(color: Colors.black, alignment: Alignment.center, child: const Text('এই লিংকটি ইউটিউব ভিডিওর নয়', style: TextStyle(color: Colors.white70))),
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 4),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text((cur['title'] ?? '') as String, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900, height: 1.35)),
                if (((cur['speaker'] ?? '') as String).isNotEmpty)
                  Padding(padding: const EdgeInsets.only(top: 4), child: Text((cur['speaker'] ?? '') as String, style: TextStyle(color: context.softText))),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: () => launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication),
                  icon: const Icon(Icons.open_in_new_rounded, size: 18),
                  label: const Text('ইউটিউবে খুলুন (না চললে)'),
                ),
              ]),
            ),
            if (widget.items.length > 1) ...[
              const SectionTitle('আরও ভিডিও'),
              for (var k = 0; k < widget.items.length; k++)
                if (k != _i)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(10, 0, 10, 8),
                    child: SoftCard(
                      padding: const EdgeInsets.all(8),
                      onTap: () => _play(k),
                      child: Row(children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: SizedBox(
                            width: 120,
                            height: 68,
                            child: youtubeId((widget.items[k]['url'] ?? '') as String) == null
                                ? Container(color: Colors.black26)
                                : Image.network('https://img.youtube.com/vi/${youtubeId((widget.items[k]['url'] ?? '') as String)}/mqdefault.jpg', fit: BoxFit.cover, errorBuilder: (_, __, ___) => Container(color: Colors.black26)),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(child: Text((widget.items[k]['title'] ?? '') as String, maxLines: 3, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5, height: 1.3))),
                      ]),
                    ),
                  ),
            ],
          ],
        ),
      ),
    );
  }
}
