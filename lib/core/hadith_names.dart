/// হাদিস গ্রন্থের অধ্যায়ের ইংরেজি নাম → প্রচলিত বাংলা নাম।
/// ডেটার ইংরেজি নাম থেকে কীওয়ার্ড মিলিয়ে নেওয়া হয়; না মিললে ইংরেজি নামই দেখানো হয়।
/// (বাংলা নামগুলো প্রকাশের আগে একজন জানা ব্যক্তির মিলিয়ে নেওয়া উচিত।)
String _norm(String s) => s
    .toLowerCase()
    .replaceAll(RegExp(r"['’`‘]"), '')
    .replaceAll(RegExp(r'[^a-z0-9 ]'), ' ')
    .replaceAll(RegExp(r'\s+'), ' ')
    .trim();

// [কীওয়ার্ড (| দিয়ে আলাদা, যেকোনোটি মিললেই), বাংলা নাম] — নির্দিষ্টগুলো আগে, সাধারণগুলো পরে।
const List<List<String>> _rules = [
  ['revelation', 'ওহীর সূচনা'],
  ['belief|the book of faith|faith', 'ঈমান'],
  ['knowledge', 'ইলম (জ্ঞান)'],
  ['ablution', 'ওযু'],
  ['bathing|ghusl', 'গোসল'],
  ['menstrual|menstruation', 'হায়েয (ঋতুস্রাব)'],
  ['tayammum|rubbing hands', 'তায়াম্মুম'],
  ['purification', 'পবিত্রতা'],
  ['virtues of the prayer hall|sutra', 'সালাতের স্থান ও সুতরা'],
  ['times of the prayer', 'সালাতের ওয়াক্তসমূহ'],
  ['call to prayer|adhan', 'আযান'],
  ['characteristics of prayer', 'সালাতের বিবরণ'],
  ['friday', 'জুমু‘আ'],
  ['fear prayer|prayer of fear', 'ভয়ের সালাত (সালাতুল খাওফ)'],
  ['festivals|eids', 'দুই ঈদ'],
  ['witr', 'বিতর সালাত'],
  ['rain|istisqa', 'ইস্তিসকা (বৃষ্টির জন্য দোয়া)'],
  ['eclipse', 'সূর্যগ্রহণ ও চন্দ্রগ্রহণ'],
  ['prostration', 'কুরআন তিলাওয়াতের সিজদা'],
  ['shortening', 'সালাত কসর'],
  ['tahajjud|prayer at night', 'তাহাজ্জুদ (রাতের সালাত)'],
  ['virtues of prayer at makkah', 'মক্কা-মদিনার মসজিদে সালাতের ফজিলত'],
  ['actions while praying', 'সালাতের মধ্যকার কাজকর্ম'],
  ['forgetfulness', 'সালাতে ভুল (সাহু সিজদা)'],
  ['funerals|janaiz', 'জানাযা'],
  ['zakat|zakah|charity tax', 'যাকাত'],
  ['prevented', 'হজ্জে বাধাপ্রাপ্ত ব্যক্তি (মুহসার)'],
  ['hunting while|penalty of hunting', 'ইহরাম অবস্থায় শিকারের দণ্ড'],
  ['virtues of madinah', 'মদিনার ফজিলত'],
  ['umrah', 'উমরাহ'],
  ['hajj|pilgrimage', 'হজ্জ'],
  ['taraweeh|prayer in ramadan|praying at night in ramadan', 'তারাবীহ (রমযানের রাতের সালাত)'],
  ['night of qadr|laylat', 'লাইলাতুল কদরের ফজিলত'],
  ['itikaf|retiring to a mosque', 'ই‘তিকাফ'],
  ['fasting', 'সাওম (রোযা)'],
  ['as salam|delivered later', 'অগ্রিম ক্রয়-বিক্রয় (সালাম)'],
  ['sales and trade|transactions', 'ক্রয়-বিক্রয় ও লেনদেন'],
  ['shufa', 'শুফ‘আ (অগ্রক্রয়াধিকার)'],
  ['hiring|ijarah', 'ইজারা (ভাড়া)'],
  ['hawaala|transference of a debt', 'হাওয়ালা (ঋণ স্থানান্তর)'],
  ['representation|wakalah|wakaalah', 'ওয়াকালা (প্রতিনিধিত্ব)'],
  ['agriculture|muzara', 'কৃষিকাজ'],
  ['distribution of water|musaqah|watering', 'পানি বণ্টন (মুসাকাত)'],
  ['loans', 'ঋণ, পরিশোধ ও দেউলিয়াপনা'],
  ['lost things|luqata', 'কুড়িয়ে পাওয়া বস্তু (লুকাতা)'],
  ['oppressions|mazalim', 'অত্যাচার ও জুলুম (মাযালিম)'],
  ['partnership', 'অংশীদারিত্ব'],
  ['mortgaging', 'বন্ধক (রাহন)'],
  ['manumission|emancipation', 'দাসমুক্তি'],
  ['makaatib|mukatab', 'মুকাতাব (চুক্তিবদ্ধ দাস)'],
  ['gifts', 'হিবা (উপহার)'],
  ['witnesses', 'সাক্ষ্য'],
  ['peacemaking', 'সন্ধি-মীমাংসা'],
  ['conditions', 'শর্তাবলি'],
  ['wills|testaments', 'ওসিয়ত (অন্তিম নির্দেশ)'],
  ['khumus|one fifth', 'খুমুস (গনিমতের এক-পঞ্চমাংশ)'],
  ['jizyah|jizya', 'জিযিয়া ও সন্ধি'],
  ['jihad|fighting for the cause', 'জিহাদ'],
  ['beginning of creation', 'সৃষ্টির সূচনা'],
  ['virtues and merits of the prophet', 'নবী ﷺ ও সাহাবীগণের মর্যাদা'],
  ['companions of the prophet', 'সাহাবীগণের ফজিলত'],
  ['helpers|ansar', 'আনসারদের মর্যাদা'],
  ['military expeditions|maghazi', 'যুদ্ধ-অভিযান (মাগাযী)'],
  ['virtues of the quran', 'কুরআনের ফজিলত'],
  ['tafseer|tafsir|commentary on the quran', 'কুরআনের তাফসীর'],
  ['prophets', 'নবীগণের কথা'],
  ['wedlock|marriage|nikah', 'বিবাহ (নিকাহ)'],
  ['divorce', 'তালাক'],
  ['invoking curses|cursing|lian', 'লি‘আন (অভিশাপ)'],
  ['suckling', 'দুধপান'],
  ['supporting the family', 'ভরণ-পোষণ'],
  ['aqiqa|aqeeqa', 'আকীকা'],
  ['adaahi|sacrifices|sacrifice', 'কুরবানি'],
  ['slaughter|hunting|game', 'শিকার ও যবেহ'],
  ['food|meals', 'খাদ্য'],
  ['drinks', 'পানীয়'],
  ['patients|sick', 'রোগী'],
  ['medicine', 'চিকিৎসা'],
  ['dress|clothes|adornment', 'পোশাক ও সাজসজ্জা'],
  ['asking permission', 'অনুমতি প্রার্থনা'],
  ['greetings', 'সালাম'],
  ['good manners|manners and etiquette|joining of the ties', 'আদব (শিষ্টাচার)'],
  ['poetry', 'কবিতা'],
  ['words', 'শব্দ ও কথাবার্তা'],
  ['visions|dreams', 'স্বপ্নের ব্যাখ্যা'],
  ['invocations|supplication|remembrance', 'দোয়া ও যিকির'],
  ['tender|riqaq|heart softeners', 'রিকাক (হৃদয় বিগলিতকারী)'],
  ['repentance', 'তাওবা'],
  ['hypocrites', 'মুনাফিকদের বৈশিষ্ট্য'],
  ['paradise', 'জান্নাত ও জান্নাতবাসী'],
  ['divine will|qadar|destiny', 'তাকদির'],
  ['oaths and vows|vows', 'শপথ ও মানত'],
  ['oaths', 'শপথ'],
  ['expiation', 'কাফফারা'],
  ['inheritance|faraid|faraaid', 'ফারায়েজ (উত্তরাধিকার)'],
  ['disbelievers at war', 'যুদ্ধরত কাফিরদের শাস্তি'],
  ['limits and punishments|hudood|punishments prescribed', 'হুদুদ (শরীয়তের দণ্ড)'],
  ['blood money|diyat', 'দিয়াত (রক্তপণ)'],
  ['apostates', 'মুরতাদদের বিধান'],
  ['compulsion|ikraah', 'বল-প্রয়োগে বাধ্যকরণ'],
  ['tricks|hiyal', 'কূটকৌশল (হিয়াল)'],
  ['afflictions|trials|portents', 'ফিতনা ও কিয়ামতের আলামত'],
  ['zuhd|asceticism', 'দুনিয়াবিমুখতা'],
  ['judgments|legal judgments|ahkam', 'আহকাম (বিচার-ফয়সালা)'],
  ['government|leadership|caliphate', 'শাসন ও নেতৃত্ব'],
  ['wishes', 'আকাঙ্ক্ষা (তামান্না)'],
  ['information given by a truthful', 'সত্যবাদীর সংবাদ গ্রহণ'],
  ['holding fast', 'কুরআন ও সুন্নাহকে আঁকড়ে ধরা'],
  ['oneness|tawheed', 'তাওহীদ'],
  ['mosques|places of prayer', 'মসজিদ ও সালাতের স্থান'],
  ['virtues', 'ফজিলত ও মর্যাদা'],
  ['prayers|prayer|salat', 'সালাত (নামাজ)'],
  ['introduction', 'ভূমিকা'],
];

final List<MapEntry<List<String>, String>> _compiled = [
  for (final r in _rules) MapEntry(r[0].split('|'), r[1]),
];

/// ইংরেজি অধ্যায়-নামের বাংলা রূপ; না পেলে null।
/// ইউজারের নিজের দেওয়া নাম: গ্রন্থ (ben আইডি) → অধ্যায় নম্বর → বাংলা নাম। ইংরেজি নামের কীওয়ার্ডের আগে এটাই কাজ করে।
const Map<String, Map<int, String>> _byNumber = {
  'ben-bukhari': {
    39: 'কাফালা (জামিনদারি)',
    44: 'বিবাদ-মীমাংশা (খুসুমাত)',
    84: 'শপথ ভঙ্গের কাফফারা',
    89: 'বল প্রয়োগে বাধ্যকরণ',
  },
  'ben-muslim': {
    6: 'মুসাফিরের সালাত',
    20: 'দাস মুক্তি',
    26: 'মানত',
    27: 'শপথ (কসম)',
    28: 'কাসামা, কিসাস ও দিয়াত',
    29: 'হুদুদ (দণ্ড বিধি)',
    30: 'বিচার ফয়সালা',
    31: 'লুকাতা (হারানো বস্তু)',
    32: 'জিহাদ ও অভিযান',
    40: 'শব্দ-ব্যবহারের শিষ্টাচার',
    42: 'স্বপ্ন',
    43: 'নবী (স)-এর ফাজায়েল',
    44: 'সাহাবিগণের ফজিলত',
    45: 'সদাচার ও আত্মীয়তার সম্পর্ক',
    49: 'রিকাক (হৃদয় বিগলিতকারী)',
    52: 'কিয়ামত, জান্নাত ও জাহান্নাম',
    53: 'জান্নাতের বিবরণ ও নিয়ামত',
  },
};

String? bnChapterName(String? english, {String? ben, int? n}) {
  if (ben != null && n != null) {
    final m = _byNumber[ben];
    final fixed = m == null ? null : m[n];
    if (fixed != null) return fixed;
  }
  if (english == null || english.trim().isEmpty) return null;
  final t = ' ${_norm(english)} ';
  for (final r in _compiled) {
    for (final k in r.key) {
      if (t.contains(' ${_norm(k)} ') || (k.length > 5 && t.contains(_norm(k)))) return r.value;
    }
  }
  return null;
}

/// দেখানোর নাম: বাংলা থাকলে বাংলা, নাহলে ইংরেজি
String chapterTitle(String? english, int n, {String? ben}) {
  final b = bnChapterName(english, ben: ben, n: n);
  if (b != null) return b;
  if (english == null || english.isEmpty) return '';
  return english;
}
