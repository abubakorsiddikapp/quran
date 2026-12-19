import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/bn.dart';
import '../core/theme.dart';
import '../services/prefs.dart';
import '../services/remote.dart';
import '../widgets/common.dart';

class NoticesScreen extends StatefulWidget {
  const NoticesScreen({super.key});
  @override
  State<NoticesScreen> createState() => _NoticesScreenState();
}

class _NoticesScreenState extends State<NoticesScreen> {
  int _seenBefore = 0;

  @override
  void initState() {
    super.initState();
    final s = context.read<AppSettings>();
    _seenBefore = s.lastSeenNotice;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      s.lastSeenNotice = DateTime.now().millisecondsSinceEpoch;
    });
  }

  @override
  Widget build(BuildContext context) {
    final hub = context.watch<RemoteHub>();
    return Scaffold(
      appBar: AppBar(title: const Text('নোটিশ')),
      body: hub.notices.isEmpty
          ? const EmptyState(Icons.notifications_none_rounded, 'এখনো কোনো নোটিশ নেই।')
          : ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
              itemCount: hub.notices.length,
              itemBuilder: (_, i) {
                final n = hub.notices[i];
                final isNew = (n.at?.millisecondsSinceEpoch ?? 0) > _seenBefore;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: SoftCard(
                    accentLeft: isNew,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(n.title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                        const SizedBox(height: 6),
                        Text(n.body, style: const TextStyle(height: 1.6)),
                        if (n.at != null) ...[
                          const SizedBox(height: 8),
                          Text(bnDate(n.at!), style: TextStyle(color: context.softText, fontSize: 12)),
                        ],
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }
}
