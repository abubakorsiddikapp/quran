import 'package:flutter/cupertino.dart' show CupertinoPageTransitionsBuilder;
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// অ্যাপের নাম — এখানে একবার বদলালেই সব জায়গায় বদলাবে।
class AppInfo {
  static const name = 'কুরআন - হাদিস';
  static const nameEn = 'Quran - Hadith';
  static const credit = 'Developed by Abu Bakor Siddik';
  static const tagline = 'কুরআন, হাদিস ও দৈনন্দিন ইবাদতের নির্ভরযোগ্য সঙ্গী';
}

class Brand {
  static const emerald = Color(0xFF0B4D3F);
  static const emeraldDeep = Color(0xFF062F27);
  static const emeraldSoft = Color(0xFF1B7A63);
  static const gold = Color(0xFFD4A94C);
  static const goldDeep = Color(0xFFB8862B);
  static const goldSoft = Color(0xFFF3E3B8);
  static const ivory = Color(0xFFFBF7EC);
  static const night = Color(0xFF060F0C);
  static const nightCard = Color(0xFF102019);
  static const hairline = Color(0x40D4A94C); // সোনালি চুল-রেখা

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
  final ink = dark ? const Color(0xFFE8EFEC) : const Color(0xFF14201C);
  return base.copyWith(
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
      backgroundColor: dark ? const Color(0xB30A1713) : Colors.white,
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

TextStyle arabicStyle(double size, {Color? color}) =>
    GoogleFonts.amiri(fontSize: size, height: 2.0, color: color);

extension ThemeX on BuildContext {
  bool get isDark => Theme.of(this).brightness == Brightness.dark;
  Color get cardColor => isDark ? Brand.nightCard : Colors.white;
  Color get softText => isDark ? Colors.white60 : Colors.black54;
  Color get accent => isDark ? Brand.gold : Brand.emerald;
}


/// গাঢ় মোডে পুরো অ্যাপের পেছনের সবুজ-থেকে-কালো গ্রেডিয়েন্ট (গ্লাস ডিজাইনের ভিত্তি)।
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
          colors: [Color(0xFF0D4636), Color(0xFF071E18), Color(0xFF040B09)],
          stops: [0, 0.5, 1],
        ),
      ),
      child: child,
    );
  }
}
