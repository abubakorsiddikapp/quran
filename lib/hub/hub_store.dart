import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// হাবের স্থানীয় সংরক্ষণ: প্রিয়, মুখস্থ, আজকের টিক ও গণনা (শুধু ফোনে থাকে)।
class HubStore extends ChangeNotifier {
  HubStore._();
  static final i = HubStore._();

  SharedPreferences? _p;
  bool ready = false;
  final Set<String> fav = {};
  final Set<String> done = {};
  final Set<String> dailyDone = {};
  final Map<String, int> cnt = {};
  String _day = '';

  String _today() {
    final n = DateTime.now();
    return '${n.year}-${n.month}-${n.day}';
  }

  Future<void> init() async {
    if (ready) return;
    final p = await SharedPreferences.getInstance();
    _p = p;
    fav.addAll(p.getStringList('hubFav') ?? const []);
    done.addAll(p.getStringList('hubDone') ?? const []);
    _day = p.getString('hubDay') ?? '';
    if (_day == _today()) {
      dailyDone.addAll(p.getStringList('hubDailyDone') ?? const []);
      for (final e in p.getStringList('hubCnt') ?? const <String>[]) {
        final k = e.lastIndexOf('|');
        if (k > 0) cnt[e.substring(0, k)] = int.tryParse(e.substring(k + 1)) ?? 0;
      }
    } else {
      _day = _today();
      _saveDaily();
    }
    ready = true;
    notifyListeners();
  }

  void _roll() {
    if (_day != _today()) {
      _day = _today();
      dailyDone.clear();
      cnt.clear();
      _saveDaily();
    }
  }

  void _saveDaily() {
    final p = _p;
    if (p == null) return;
    p.setString('hubDay', _day);
    p.setStringList('hubDailyDone', dailyDone.toList());
    p.setStringList('hubCnt', [for (final e in cnt.entries) '${e.key}|${e.value}']);
  }

  bool isFav(String id) => fav.contains(id);
  void toggleFav(String id) {
    fav.contains(id) ? fav.remove(id) : fav.add(id);
    _p?.setStringList('hubFav', fav.toList());
    notifyListeners();
  }

  bool isDone(String id) => done.contains(id);
  void toggleDone(String id) {
    done.contains(id) ? done.remove(id) : done.add(id);
    _p?.setStringList('hubDone', done.toList());
    notifyListeners();
  }

  bool isDaily(String id) {
    _roll();
    return dailyDone.contains(id);
  }

  void toggleDaily(String id) {
    _roll();
    dailyDone.contains(id) ? dailyDone.remove(id) : dailyDone.add(id);
    _saveDaily();
    notifyListeners();
  }

  int count(String id) {
    _roll();
    return cnt[id] ?? 0;
  }

  void inc(String id, int max) {
    _roll();
    final c = (cnt[id] ?? 0) + 1;
    if (max > 0 && c > max) return;
    cnt[id] = c;
    _saveDaily();
    notifyListeners();
  }

  void dec(String id) {
    _roll();
    final c = (cnt[id] ?? 0) - 1;
    if (c <= 0) {
      cnt.remove(id);
    } else {
      cnt[id] = c;
    }
    _saveDaily();
    notifyListeners();
  }

  void reset(String id) {
    cnt.remove(id);
    _saveDaily();
    notifyListeners();
  }
}
