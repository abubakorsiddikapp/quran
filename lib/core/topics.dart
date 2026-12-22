import 'package:flutter/material.dart';

/// বিষয়ভিত্তিক আয়াতের তালিকা — এখানে শুধু আয়াতের নম্বর (সূরা:আয়াত বা সূরা:শুরু-শেষ) আছে।
/// আরবি ও বাংলা পাঠ অ্যাপের কুরআনের ডেটা থেকে আসে; নিজে কোনো আয়াতের লেখা বানানো হয়নি।
/// (নম্বরগুলো প্রকাশের আগে একজন জানা ব্যক্তির মিলিয়ে নেওয়া উচিত।)
class Topic {
  const Topic(this.title, this.sub, this.icon, this.refs);
  final String title, sub;
  final IconData icon;
  final List<String> refs;
}

const topics = <Topic>[
  Topic('ধৈর্য (সবর)', 'কষ্টে ও পরীক্ষায়', Icons.spa_rounded, ['2:153', '2:155', '3:200', '39:10', '94:5-6']),
  Topic('তাওবা ও ক্ষমা', 'আল্লাহর দিকে ফেরা', Icons.restart_alt_rounded, ['39:53', '66:8', '4:110', '25:70']),
  Topic('তাওয়াক্কুল', 'আল্লাহর ওপর ভরসা', Icons.volunteer_activism_rounded, ['65:3', '3:159', '3:173', '9:51']),
  Topic('কৃতজ্ঞতা (শুকরিয়া)', 'নিয়ামতের শোকর', Icons.favorite_rounded, ['14:7', '2:152', '31:12']),
  Topic('দোয়া', 'আল্লাহর কাছে চাওয়া', Icons.back_hand_rounded, ['2:186', '40:60', '7:55', '2:201', '3:8']),
  Topic('পিতামাতার প্রতি সদাচার', 'সন্তানের কর্তব্য', Icons.family_restroom_rounded, ['17:23-24', '31:14', '46:15', '29:8']),
  Topic('সালাত', 'নামাজের গুরুত্ব', Icons.access_time_filled_rounded, ['2:45', '2:238', '4:103', '20:14', '29:45', '20:132']),
  Topic('জুমু‘আ', 'শুক্রবারের নামাজ', Icons.mosque_rounded, ['62:9-10']),
  Topic('রোজা', 'সিয়ামের বিধান', Icons.nightlight_round, ['2:183', '2:185', '2:187']),
  Topic('দান ও যাকাত', 'আল্লাহর পথে খরচ', Icons.savings_rounded, ['2:261', '2:267', '2:274', '9:60']),
  Topic('হজ্জ', 'বায়তুল্লাহর সফর', Icons.travel_explore_rounded, ['3:97', '2:196', '2:197', '22:27']),
  Topic('রিযিক ও হালাল উপার্জন', 'জীবিকার ভরসা', Icons.work_rounded, ['65:2-3', '11:6', '51:58', '62:10', '67:15']),
  Topic('উত্তম চরিত্র', 'আচরণ ও শিষ্টাচার', Icons.emoji_people_rounded, ['49:11', '49:12', '49:13', '25:63', '31:18', '17:37']),
  Topic('সততা', 'সত্যবাদিতা', Icons.verified_rounded, ['9:119', '33:70', '2:42']),
  Topic('ইলম (জ্ঞান)', 'জ্ঞান অর্জনের গুরুত্ব', Icons.menu_book_rounded, ['96:1-5', '20:114', '39:9', '58:11']),
  Topic('মৃত্যু ও আখিরাত', 'পরকালের স্মরণ', Icons.hourglass_bottom_rounded, ['3:185', '29:57', '21:35', '62:8']),
  Topic('দাম্পত্য ও পরিবার', 'সংসারের সম্পর্ক', Icons.home_rounded, ['30:21', '4:19']),
];

/// "2:255" বা "94:5-6" → (সূরা, শুরু, শেষ)
(int, int, int) parseRef(String r) {
  final p = r.split(':');
  final s = int.parse(p[0]);
  final a = p[1].split('-');
  final from = int.parse(a[0]);
  final to = a.length > 1 ? int.parse(a[1]) : from;
  return (s, from, to);
}
