import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import '../models/models.dart';

const testBanner = 'ca-app-pub-3940256099942544/6300978111';
const testInterstitial = 'ca-app-pub-3940256099942544/1033173712';
const testNative = 'ca-app-pub-3940256099942544/2247696110';
const testRewarded = 'ca-app-pub-3940256099942544/5224354917';
const testAppOpen = 'ca-app-pub-3940256099942544/9257395921';

/// ডিফল্ট কনফিগ — Firestore এর `config/app` ডকুমেন্ট এগুলোকে ওভাররাইড করে।
final Map<String, dynamic> defaultConfig = {
  'maintenance': {'enabled': false, 'message': 'অ্যাপটি সাময়িকভাবে রক্ষণাবেক্ষণের কাজে আছে। একটু পরে আবার চেষ্টা করুন।'},
  'hijriAdmin': {'enabled': false, 'offset': -1, 'countries': 'BD=-1'},
  'minBuild': 0,
  'latestBuild': 0,
  'updateUrl': '',
  'announcement': {'enabled': false, 'text': '', 'url': ''},
  'jummah': {'enabled': true, 'title': 'আজ পবিত্র জুম্আ', 'text': 'জুম্আর দিনের আমল ও দোয়া করতে ভুলবেন না।'},
  'ads': {
    'enabled': false,
    'bannerUnitId': testBanner,
    'interstitialUnitId': testInterstitial,
    'screens': ['home', 'quran', 'hadith', 'qa', 'more', 'reader'],
    'interstitialEvery': 0,
    'interstitialSkipFirst': 2,
    'interstitialMinGapSec': 120,
    'nativeUnitId': testNative,
    'rewardedUnitId': testRewarded,
    'appOpenUnitId': testAppOpen,
    'appOpenEnabled': false,
    'appOpenCooldownMin': 30,
    'rewardedEnabled': true,
    'adFreeMinutes': 30,
    'houseFallback': true,
    'label': 'বিজ্ঞাপন',
    'slots': {},
    'houseList': [],
  },
  'wbw': {'enabled': true, 'baseUrl': 'https://api.quran.com/api/v4', 'clientId': '', 'token': ''},
  'translit': {'enabled': false, 'urlTemplate': ''},
  'hadithApi': {'baseUrl': 'https://cdn.jsdelivr.net/gh/fawazahmed0/hadith-api@1'},
  'hadithBooks': [
    {'id': 'bukhari', 'name': 'সহীহ বুখারী', 'ben': 'ben-bukhari', 'ara': 'ara-bukhari', 'sections': 97, 'arName': 'صحيح البخاري'},
    {'id': 'muslim', 'name': 'সহীহ মুসলিম', 'ben': 'ben-muslim', 'ara': 'ara-muslim', 'sections': 56, 'arName': 'صحيح مسلم'},
    {'id': 'tirmidhi', 'name': 'জামে তিরমিজি', 'ben': 'ben-tirmidhi', 'ara': 'ara-tirmidhi', 'sections': 50, 'arName': 'جامع الترمذي'},
    {'id': 'abudawud', 'name': 'সুনান আবু দাউদ', 'ben': 'ben-abudawud', 'ara': 'ara-abudawud', 'sections': 43, 'arName': 'سنن أبي داود'},
    {'id': 'nasai', 'name': 'সুনান নাসাই', 'ben': 'ben-nasai', 'ara': 'ara-nasai', 'sections': 51, 'arName': 'سنن النسائي'},
    {'id': 'ibnmajah', 'name': 'সুনান ইবনে মাজাহ', 'ben': 'ben-ibnmajah', 'ara': 'ara-ibnmajah', 'sections': 37, 'arName': 'سنن ابن ماجه'},
  ],
  'reciters': [
    {'id': 'ar.alafasy', 'name': 'মিশারী রাশিদ আল-আফাসী'},
    {'id': 'ar.abdulbasitmurattal', 'name': 'আব্দুল বাসিত আব্দুস সামাদ'},
    {'id': 'ar.abdurrahmaansudais', 'name': 'আব্দুর রহমান আস-সুদাইস'},
    {'id': 'ar.saoodshuraym', 'name': 'সাউদ আশ-শুরাইম'},
    {'id': 'ar.husary', 'name': 'মাহমুদ খলিল আল-হুসারী'},
    {'id': 'ar.minshawi', 'name': 'মুহাম্মাদ সিদ্দিক আল-মিনশাবী'},
    {'id': 'ar.hanirifai', 'name': 'হানি আর-রিফাই'},
    {'id': 'ar.shaatree', 'name': 'আবু বকর আশ-শাতেরী'},
  ],
  'links': {'playStore': '', 'downloadUrl': '', 'moreApps': '', 'privacy': '', 'email': ''},
  'developer': {'name': 'Md. Abu Bakor Siddik', 'address': 'Sherpur, Bogura, Bangladesh', 'email': 'quranhadith.abs@gmail.com', 'whatsapp': 'https://wa.me/mr.abubakorsiddik', 'photo': '', 'facebook': '', 'education': []},
  'shareText': 'বাংলা অর্থসহ কুরআন, নামাজের সময়, কিবলা ও আরও অনেক কিছু — এই অ্যাপটি ব্যবহার করে দেখুন।',
  'hadithOverrideId': '',
  'isteadhaAudio': '',
  'homeShortcuts': ['hadith', 'names99', 'duas', 'khatm', 'namaz_shikkha', 'library', 'ayatul_kursi', 'words', 'tracker', 'qibla', 'calendar', 'zakat'],
  'namazShikkha': [],
  'tasbihList': null, // এডমিন বসালে সেটাই, নইলে অ্যাপের ডিফল্ট তাসবীহ
};

/// অ্যাপে বিল্ট-ইন ফিচারের তালিকা (এডমিন প্যানেল থেকে চালু/বন্ধ ও সাজানো যায়)।
const List<FeatureDef> defaultFeatures = [
  FeatureDef(id: 'quran', title: 'কুরআন', subtitle: 'বাংলা অর্থসহ', icon: 'menu_book', category: 'কুরআন', onHome: true, order: 1),
  FeatureDef(id: 'ayatul_kursi', title: 'আয়াতুল কুরসি', subtitle: 'সূরা বাকারা ২:২৫৫', icon: 'shield', category: 'কুরআন', onHome: true, order: 2),
  FeatureDef(id: 'qibla', title: 'কিবলা', subtitle: 'কম্পাস', icon: 'explore', category: 'নামাজ', onHome: true, order: 3),
  FeatureDef(id: 'prayer_times', title: 'নামাজের সময়', subtitle: 'দৈনিক ও মাসিক', icon: 'time', category: 'নামাজ', onHome: true, order: 4),
  FeatureDef(id: 'tasbih', title: 'তাসবীহ', subtitle: 'কাউন্টার', icon: 'touch_app', category: 'দোয়া ও আমল', onHome: true, order: 5),
  FeatureDef(id: 'calendar', title: 'ক্যালেন্ডার', subtitle: 'হিজরি ও বাংলা', icon: 'calendar', category: 'বিশেষ দিন', onHome: true, order: 6),
  FeatureDef(id: 'zakat', title: 'যাকাত হিসাব', subtitle: 'হিসাব করুন', icon: 'calculate', category: 'হিসাব-নিকাশ', onHome: true, order: 7),
  FeatureDef(id: 'notices', title: 'নোটিশ', subtitle: 'নতুন ঘোষণা', icon: 'notifications', category: 'অন্যান্য', order: 8),
  FeatureDef(id: 'duas', title: 'দোয়া সমূহ', subtitle: 'দৈনন্দিন দোয়া', icon: 'dua', category: 'দোয়া ও আমল', kind: 'list', order: 9),
  FeatureDef(id: 'names99', title: 'আসমাউল হুসনা', subtitle: '৯৯ নাম', icon: 'star', category: 'দোয়া ও আমল', kind: 'list', order: 10),
  FeatureDef(id: 'topics', title: 'বিষয়ভিত্তিক আয়াত', subtitle: 'বিষয় ধরে পড়ুন', icon: 'list', category: 'কুরআন', order: 11),
  FeatureDef(id: 'hifz', title: 'হিফজ মোড', subtitle: 'মুখস্থ ও রিভিশন', icon: 'book', category: 'কুরআন', order: 12),
  FeatureDef(id: 'khatm', title: 'খতম পরিকল্পনা', subtitle: 'দিনের ভাগ', icon: 'calendar', category: 'কুরআন', order: 13),
  FeatureDef(id: 'words', title: 'কুরআনের অনুবাদ শিখি', subtitle: 'বেশি আসা ৩০০ শব্দ', icon: 'language', category: 'কুরআন', order: 14),
  FeatureDef(id: 'surah_alarm', title: 'সুরা অ্যালার্ম', subtitle: 'সময়মতো তিলাওয়াত বাজবে', icon: 'time', category: 'কুরআন', order: 15),
  FeatureDef(id: 'bookmarks', title: 'সংরক্ষিত আয়াত', subtitle: 'বুকমার্ক', icon: 'favorite', category: 'কুরআন', order: 16),
  FeatureDef(id: 'namaz_shikkha', title: 'নামাজ শিক্ষা', subtitle: 'নামাজ শেখার পাঠ', icon: 'mosque', category: 'নামাজ', order: 17),
  FeatureDef(id: 'tracker', title: 'নামাজ ট্র্যাকার', subtitle: 'ওয়াক্তের হিসাব', icon: 'list', category: 'নামাজ', order: 18),
  FeatureDef(id: 'mosque', title: 'মসজিদ আশেপাশে', subtitle: 'ম্যাপে খুঁজুন', icon: 'mosque', category: 'নামাজ', order: 19),
  FeatureDef(id: 'hadith', title: 'হাদিস গ্রন্থ', subtitle: 'বুখারী, মুসলিম ও আরও', icon: 'menu_book', category: 'হাদিস', order: 20),
  FeatureDef(id: 'waaz', title: 'ওয়াজ ও গজল', subtitle: 'ভিডিও দেখুন-শুনুন', icon: 'article', category: 'হাদিস', order: 21),
  FeatureDef(id: 'library', title: 'ইসলামিক বই', subtitle: 'বইয়ের সংগ্রহ', icon: 'book', category: 'হাদিস', order: 22),
  FeatureDef(id: 'qa', title: 'প্রশ্নোত্তর', subtitle: 'জানুন ও জিজ্ঞাসা করুন', icon: 'info', category: 'হাদিস', order: 23),
  FeatureDef(id: 'hajj', title: 'হজ্ব ট্র্যাকার', subtitle: 'ধাপে ধাপে হজ্ব ও ওমরাহ', icon: 'mosque', category: 'বিশেষ দিন', order: 24),
  FeatureDef(id: 'mirath', title: 'মীরাস ক্যালকুলেটর', subtitle: 'উত্তরাধিকার হিসাব', icon: 'calculate', category: 'হিসাব-নিকাশ', order: 25),
];

/// Firestore থেকে লাইভ কনফিগ, ফিচার, নোটিশ ও হাদিস — এডমিন প্যানেলের পরিবর্তন সাথে সাথে অ্যাপে আসে।
class RemoteHub extends ChangeNotifier {
  RemoteHub({required this.enabled});
  final bool enabled;

  Map<String, dynamic> config = _copy(defaultConfig);
  List<FeatureDef> features = List.of(defaultFeatures);
  List<NoticeItem> notices = [];
  List<Map<String, dynamic>> hadiths = [];
  List<Map<String, dynamic>> islamicDays = [];
  List<Map<String, dynamic>> qa = [];
  List<Map<String, dynamic>> books = [];
  List<Map<String, dynamic>> media = [];

  static Map<String, dynamic> _copy(Map m) =>
      m.map<String, dynamic>((k, v) => MapEntry(k as String, v is Map ? _copy(v) : v));

  void start() {
    if (!enabled) return;
    final db = FirebaseFirestore.instance;
    db.doc('config/app').snapshots().listen((s) {
      final d = s.data();
      final merged = _copy(defaultConfig);
      if (d != null) {
        d.forEach((k, v) {
          if (v is Map && merged[k] is Map) {
            (merged[k] as Map<String, dynamic>).addAll(Map<String, dynamic>.from(v));
          } else {
            merged[k] = v;
          }
        });
      }
      config = merged;
      notifyListeners();
    }, onError: (_) {});

    db.collection('features').snapshots().listen((s) {
      if (s.docs.isEmpty) {
        features = List.of(defaultFeatures);
      } else {
        features = s.docs.map((d) => FeatureDef.fromMap(d.id, d.data())).toList();
      }
      features.sort((a, b) => a.order.compareTo(b.order));
      notifyListeners();
    }, onError: (_) {});

    db.collection('notices').orderBy('createdAt', descending: true).limit(40).snapshots().listen((s) {
      notices = s.docs.map((d) {
        final m = d.data();
        final ts = m['createdAt'];
        return NoticeItem(d.id, (m['title'] ?? '') as String, (m['body'] ?? '') as String,
            ts is Timestamp ? ts.toDate() : null);
      }).toList();
      notifyListeners();
    }, onError: (_) {});

    db.collection('hadiths').snapshots().listen((s) {
      hadiths = s.docs
          .where((d) => d.data()['active'] != false)
          .map((d) => {...d.data(), 'id': d.id})
          .toList();
      notifyListeners();
    }, onError: (_) {});

    db.collection('qa').snapshots().listen((s) {
      qa = s.docs
          .where((d) => d.data()['active'] != false)
          .map((d) => {...d.data(), 'id': d.id})
          .toList()
        ..sort((a, b) => ((a['order'] ?? 0) as num).compareTo((b['order'] ?? 0) as num));
      notifyListeners();
    }, onError: (_) {});

    db.collection('books').snapshots().listen((s) {
      books = s.docs
          .where((d) => d.data()['active'] != false)
          .map((d) => {...d.data(), 'id': d.id})
          .toList()
        ..sort((a, b) => ((a['order'] ?? 0) as num).compareTo((b['order'] ?? 0) as num));
      notifyListeners();
    }, onError: (_) {});

    db.collection('media').snapshots().listen((s) {
      media = s.docs
          .where((d) => d.data()['active'] != false)
          .map((d) => {...d.data(), 'id': d.id})
          .toList()
        ..sort((a, b) => ((a['order'] ?? 0) as num).compareTo((b['order'] ?? 0) as num));
      notifyListeners();
    }, onError: (_) {});

    db.collection('islamic_days').snapshots().listen((s) {
      islamicDays = s.docs
          .where((d) => d.data()['active'] != false)
          .map((d) => {...d.data(), 'id': d.id})
          .toList();
      notifyListeners();
    }, onError: (_) {});
  }

  Map<String, dynamic> sub(String key) => Map<String, dynamic>.from(config[key] as Map);

  bool get maintenance => sub('maintenance')['enabled'] == true;
  String get maintenanceMsg => (sub('maintenance')['message'] ?? '') as String;
  /// এডমিন ঘোষিত হিজরি সংশোধন (বন্ধ থাকলে null — তখন ব্যবহারকারীর নিজের সেটিং)
  Map<String, int>? get hijriAdminMap {
    final m = config['hijriAdmin'];
    if (m is! Map || m['enabled'] != true) return null;
    final out = <String, int>{};
    final txt = '${m['countries'] ?? ''}';
    for (final line in txt.split(RegExp(r'[\n,;]'))) {
      final p = line.split('=');
      if (p.length != 2) continue;
      final v = int.tryParse(p[1].trim().replaceAll('−', '-').replaceAll('+', ''));
      final cc = p[0].trim().toUpperCase();
      if (v != null && cc.isNotEmpty) out[cc] = v.clamp(-3, 3).toInt();
    }
    if (out.isEmpty) out['BD'] = (((m['offset'] ?? -1) as num).toInt()).clamp(-3, 3).toInt();
    return out;
  }

  int get minBuild => ((config['minBuild'] ?? 0) as num).toInt();
  int get latestBuild => ((config['latestBuild'] ?? 0) as num).toInt();
  String get updateUrl => (config['updateUrl'] ?? '') as String;
  String link(String k) => (sub('links')[k] ?? '') as String;

  /// শেয়ারের লিংক: Play Store লিংক থাকলে সেটা, না থাকলে বিকল্প ডাউনলোড লিংক।
  String get shareLink => link('playStore').isNotEmpty ? link('playStore') : link('downloadUrl');

  List<Reciter> get reciters => ((config['reciters'] as List?) ?? [])
      .map((e) => Reciter((e as Map)['id'] as String, e['name'] as String))
      .toList();

  List<FeatureDef> get activeFeatures => features.where((f) => f.enabled).toList();

  FeatureDef? featureById(String id) {
    for (final f in features) {
      if (f.id == id) return f;
    }
    return null;
  }

  bool featureOn(String id) => featureById(id)?.enabled ?? true;

  Map<String, dynamic>? todaysHadith() {
    if (hadiths.isEmpty) return null;
    final override = (config['hadithOverrideId'] ?? '') as String;
    if (override.isNotEmpty) {
      for (final h in hadiths) {
        if (h['id'] == override) return h;
      }
    }
    final now = DateTime.now();
    final day = now.difference(DateTime(now.year, 1, 1)).inDays;
    final sorted = List.of(hadiths)..sort((a, b) => (a['id'] as String).compareTo(b['id'] as String));
    return sorted[day % sorted.length];
  }

  int get unreadNotices {
    return notices.length; // বাস্তব গণনা UI তে lastSeen দিয়ে হয়
  }
}
