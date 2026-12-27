import 'package:flutter/cupertino.dart' show CupertinoPageTransitionsBuilder;
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// অ্যাপের নাম — এখানে একবার বদলালেই সব জায়গায় বদলাবে।
class AppInfo {
  static const name = 'কুরআন - হাদিস';
  static const nameEn = 'Quran - Hadith';
  /// শেয়ার করা লেখার শেষে যোগ হয়
  static const shareLine = 'App এর নাম : কুরআন - হাদিস';
  static const credit = 'Developed by Abu Bakor Siddik';
  static const tagline = 'কুরআন, হাদিস ও দৈনন্দিন ইবাদতের নির্ভরযোগ্য সঙ্গী';
}

class Brand {
  static const emerald = Color(0xFF0B4D3F);
  static const emeraldDeep = Color(0xFF062F27);
  static const emeraldSoft = Color(0xFF1B7A63);
  static const gold = Color(0xFFE6BC5C);
  static const goldDeep = Color(0xFFB8862B);
  static const goldSoft = Color(0xFFF3E3B8);
  static const ivory = Color(0xFFFBF7EC);
  static const night = Color(0xFF07140F);
  static const nightCard = Color(0xFF0F2E25);
  static const hairline = Color(0x66E6BC5C); // সোনালি চুল-রেখা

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
    bodyColor: dark ? const Color(0xFFFFFFFF) : const Color(0xFF14201C),
    displayColor: dark ? const Color(0xFFE8EFEC) : const Color(0xFF14201C),
  );
  final ink = dark ? const Color(0xFFE8EFEC) : const Color(0xFF14201C);
  return base.copyWith(
    extensions: [ArabicFontKey(ArabicFonts.current)],
    textTheme: text,
    scaffoldBackgroundColor: dark ? Colors.transparent : Brand.ivory,
    appBarTheme: AppBarTheme(
      backgroundColor: dark ? Colors.transparent : Brand.ivory,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: text.titleLarge?.copyWith(fontWeight: FontWeight.w800, color: dark ? Brand.gold : Brand.emerald, letterSpacing: 0.2),
      iconTheme: IconThemeData(color: ink),
    ),
    navigationBarTheme: NavigationBarThemeData(
      height: 70,
      elevation: 0,
      surfaceTintColor: Colors.transparent,
      backgroundColor: dark ? const Color(0xFF0C1814) : Colors.white,
      indicatorColor: dark ? Brand.gold.withAlpha(70) : Brand.emerald.withAlpha(34),
      indicatorShape: const StadiumBorder(),
      labelTextStyle: WidgetStatePropertyAll(
        text.labelMedium?.copyWith(fontWeight: FontWeight.w700, fontSize: 11.5),
      ),
    ),
    chipTheme: ChipThemeData(
      shape: const StadiumBorder(),
      side: BorderSide(color: dark ? Colors.white12 : const Color(0x1F0B4D3F)),
      selectedColor: dark ? Brand.gold.withAlpha(60) : Brand.emerald.withAlpha(30),
      labelStyle: TextStyle(fontWeight: FontWeight.w700, color: ink),
      showCheckmark: false,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        shape: const StadiumBorder(),
        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
        textStyle: const TextStyle(fontWeight: FontWeight.w800),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(textStyle: const TextStyle(fontWeight: FontWeight.w700)),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: dark ? const Color(0xFF1B3A30) : Brand.emeraldDeep,
      contentTextStyle: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: dark ? Brand.nightCard : Colors.white,
      surfaceTintColor: Colors.transparent,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
    ),
    listTileTheme: const ListTileThemeData(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(16))),
    ),
    pageTransitionsTheme: const PageTransitionsTheme(builders: {
      TargetPlatform.android: ZoomPageTransitionsBuilder(),
      TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
    }),
    dividerColor: dark ? Colors.white12 : Colors.black12,
  );
}

/// আরবি লেখার ফন্টের তালিকা — সেটিংস থেকে ব্যবহারকারী বেছে নিতে পারে।
class ArabicFonts {
  static const options = <(String, String, String)>[
    ('amiri', 'আমিরি', 'ক্লাসিক নাসখ — ডিফল্ট'),
    ('amiriQuran', 'আমিরি কুরআন', 'কুরআন ছাপার ঢং'),
    ('scheherazade', 'শেহেরাজাদে', 'বড় ও পরিষ্কার'),
    ('naskh', 'নোটো নাসখ', 'আধুনিক ও সরল'),
    ('lateef', 'লতিফ', 'হালকা ও কোমল'),
  ];
  static String current = 'amiri';

  static TextStyle style(double size, Color? color) {
    switch (current) {
      case 'amiriQuran':
        return GoogleFonts.amiriQuran(fontSize: size, height: 2.0, color: color);
      case 'scheherazade':
        return GoogleFonts.scheherazadeNew(fontSize: size, height: 1.9, color: color);
      case 'naskh':
        return GoogleFonts.notoNaskhArabic(fontSize: size, height: 2.0, color: color);
      case 'lateef':
        return GoogleFonts.lateef(fontSize: size * 1.12, height: 1.8, color: color);
      default:
        return GoogleFonts.amiri(fontSize: size, height: 2.0, color: color);
    }
  }
}

/// ফন্ট বদলালে পুরো অ্যাপ নতুন করে আঁকার জন্য থিমে বসানো চিহ্ন।
class ArabicFontKey extends ThemeExtension<ArabicFontKey> {
  const ArabicFontKey(this.key);
  final String key;
  @override
  ArabicFontKey copyWith({String? key}) => ArabicFontKey(key ?? this.key);
  @override
  ArabicFontKey lerp(ThemeExtension<ArabicFontKey>? other, double t) => this;
  @override
  bool operator ==(Object other) => other is ArabicFontKey && other.key == key;
  @override
  int get hashCode => key.hashCode;
}

TextStyle arabicStyle(double size, {Color? color}) => ArabicFonts.style(size, color);

extension ThemeX on BuildContext {
  bool get isDark => Theme.of(this).brightness == Brightness.dark;
  Color get cardColor => isDark ? Brand.nightCard : Colors.white;
  Color get softText => isDark ? const Color(0xFFDCE8E3) : const Color(0xFF3F4F49);
  Color get accent => isDark ? Brand.gold : Brand.emerald;
}


/// গাঢ় মোডে পুরো অ্যাপের পেছনের উজ্জ্বল সবুজ গ্রেডিয়েন্ট।
class AppBackdrop extends StatelessWidget {
  const AppBackdrop({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) {
    if (Theme.of(context).brightness != Brightness.dark) return child;
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF0B3A2F), Color(0xFF06150F), Color(0xFF020807)],
          stops: [0, 0.45, 1],
        ),
      ),
      child: child,
    );
  }
}
