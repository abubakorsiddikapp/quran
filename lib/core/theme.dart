import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// অ্যাপের নাম — এখানে একবার বদলালেই সব জায়গায় বদলাবে।
class AppInfo {
  static const name = 'দীন - কুরআন-হাদিস';
  static const nameEn = 'Deen - Quran & Hadith';
  static const credit = 'Powered by Abu Bakor Siddik';
  static const tagline = 'কুরআন, হাদিস ও দৈনন্দিন ইবাদতের নির্ভরযোগ্য সঙ্গী';
}

class Brand {
  static const emerald = Color(0xFF0B4D3F);
  static const emeraldDeep = Color(0xFF062F27);
  static const emeraldSoft = Color(0xFF1B7A63);
  static const gold = Color(0xFFD4A94C);
  static const goldDeep = Color(0xFFB8862B);
  static const goldSoft = Color(0xFFF3E3B8);
  static const ivory = Color(0xFFFAF7F0);
  static const night = Color(0xFF0C1714);
  static const nightCard = Color(0xFF14231F);

  static const heroGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF0E5C4B), Color(0xFF083B30), Color(0xFF05241D)],
  );
  static const goldGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFE8C26A), Color(0xFFC8912F)],
  );
}

ThemeData buildTheme(Brightness b) {
  final dark = b == Brightness.dark;
  final scheme = ColorScheme.fromSeed(
    seedColor: Brand.emerald,
    brightness: b,
  ).copyWith(
    primary: dark ? Brand.gold : Brand.emerald,
    onPrimary: dark ? Brand.night : Colors.white,
    secondary: Brand.gold,
    surface: dark ? Brand.night : Brand.ivory,
  );
  final base = ThemeData(useMaterial3: true, colorScheme: scheme, brightness: b);
  final text = GoogleFonts.hindSiliguriTextTheme(base.textTheme).apply(
    bodyColor: dark ? const Color(0xFFE8EFEC) : const Color(0xFF14201C),
    displayColor: dark ? const Color(0xFFE8EFEC) : const Color(0xFF14201C),
  );
  return base.copyWith(
    textTheme: text,
    scaffoldBackgroundColor: dark ? Brand.night : Brand.ivory,
    appBarTheme: AppBarTheme(
      backgroundColor: dark ? Brand.night : Brand.ivory,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      titleTextStyle: text.titleLarge?.copyWith(fontWeight: FontWeight.w700),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: dark ? Brand.nightCard : Colors.white,
      indicatorColor: dark ? Brand.gold.withAlpha(60) : Brand.emerald.withAlpha(30),
      labelTextStyle: WidgetStatePropertyAll(
        text.labelMedium?.copyWith(fontWeight: FontWeight.w600),
      ),
    ),
    dividerColor: dark ? Colors.white12 : Colors.black12,
  );
}

TextStyle arabicStyle(double size, {Color? color}) =>
    GoogleFonts.amiri(fontSize: size, height: 2.0, color: color);

extension ThemeX on BuildContext {
  bool get isDark => Theme.of(this).brightness == Brightness.dark;
  Color get cardColor => isDark ? Brand.nightCard : Colors.white;
  Color get softText => isDark ? Colors.white60 : Colors.black54;
  Color get accent => isDark ? Brand.gold : Brand.emerald;
}
