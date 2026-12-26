import 'package:flutter/material.dart';
import 'hub_model.dart';
import 'hub_screen.dart';
import 'data_amol.dart';
import 'data_dua.dart';
import 'data_janaza.dart';
import 'data_kalima.dart';
import 'data_munajat.dart';
import 'data_ruqyah.dart';
import 'data_sunnah.dart';
import 'data_masail.dart';
import 'data_wudu.dart';

/// হাব-ভিত্তিক ফিচারের তালিকা (আরও পেজে স্বয়ংক্রিয়ভাবে যুক্ত হয়)।
class HubEntry {
  const HubEntry(this.id, this.title, this.sub, this.icon, this.section, this.def);
  final String id, title, sub, section;
  final IconData icon;
  final HubDef def;
}

final List<HubEntry> kHubEntries = [
  HubEntry('wudu', 'অজু, গোসল ও তায়াম্মুম', 'পবিত্রতার নিয়ম', Icons.water_drop_rounded, 'নামাজ ও পবিত্রতা', kWuduHub),
  HubEntry('masail', 'মাসআলা', 'দৈনন্দিন মাসআলা', Icons.help_center_rounded, 'হাদিস ও ইসলামিক জ্ঞান', kMasailHub),
  HubEntry('janaza', 'জানাযা ও দাফন', 'মৃত্যু থেকে দাফন', Icons.spa_rounded, 'বিশেষ দিন', kJanazaHub),
  HubEntry('dua_vandar', 'দোয়া ভান্ডার', 'বিষয়ভিত্তিক দোয়া', Icons.volunteer_activism_rounded, 'দোয়া, যিকির ও আমল', kDuaHub),
  HubEntry('amol_tracker', 'আমল ও যিকির', 'প্রতিদিনের যিকির ট্র্যাকার', Icons.timeline_rounded, 'দোয়া, যিকির ও আমল', kAmolHub),
  HubEntry('sunnah_daily', 'দৈনন্দিন সুন্নাহ', 'প্রতিদিনের সুন্নত চেকলিস্ট', Icons.wb_sunny_rounded, 'দোয়া, যিকির ও আমল', kSunnahHub),
  HubEntry('munajat', 'মুনাজাত', 'কুরআনি ও বিষয়ভিত্তিক', Icons.front_hand_rounded, 'দোয়া, যিকির ও আমল', kMunajatHub),
  HubEntry('kalima', '৫ কালেমা', 'কালেমা ও ঈমান মুখস্থ', Icons.favorite_rounded, 'হাদিস ও ইসলামিক জ্ঞান', kKalimaHub),
  HubEntry('ruqyah', 'রুকইয়াহ শারইয়্যাহ', 'কুরআন ও মাসনুন দোয়া', Icons.health_and_safety_rounded, 'দোয়া, যিকির ও আমল', kRuqyahHub),
];

void openHub(BuildContext c, HubDef d) => Navigator.push(c, MaterialPageRoute(builder: (_) => HubScreen(d)));
