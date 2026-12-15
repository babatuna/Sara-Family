import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

enum TemaTuru {
  sistem('Telefon gibi', Icons.brightness_auto_outlined),
  acik('Açık', Icons.light_mode_outlined),
  koyu('Koyu', Icons.dark_mode_outlined);

  const TemaTuru(this.ad, this.simge);

  final String ad;
  final IconData simge;
}

/// Ana renk ve koyu temadaki açık tonu.
enum RenkSecimi {
  mavi('Mavi', Color(0xFF076DB8), Color(0xFF6BB8F2)),
  deniz('Deniz yeşili', Color(0xFF0B7A75), Color(0xFF5CC9C2)),
  yesil('Yeşil', Color(0xFF2E7D32), Color(0xFF86CC8A)),
  mor('Mor', Color(0xFF6A4BC4), Color(0xFFB8A3FF)),
  pembe('Pembe', Color(0xFFB8326F), Color(0xFFF497BE)),
  turuncu('Turuncu', Color(0xFFB45309), Color(0xFFFFB56B));

  const RenkSecimi(this.ad, this.acik, this.koyu);

  final String ad;
  final Color acik;
  final Color koyu;
}

/// Seçili temanın renkleri. Tema değişince [temaSec] çağrılır ve ekranlar
/// yeniden çizilir (bkz. main.dart).
abstract final class Renkler {
  static bool _koyu = false;
  static RenkSecimi _renk = RenkSecimi.mavi;

  static void temaSec(RenkSecimi renk, {required bool koyu}) {
    _renk = renk;
    _koyu = koyu;
  }

  static bool get koyu => _koyu;
  static Color _sec(int acik, int koyu) => Color(_koyu ? koyu : acik);

  static Color get ana => _koyu ? _renk.koyu : _renk.acik;

  /// Ana rengin üstündeki yazı.
  static Color get anaUstu => _sec(0xFFFFFFFF, 0xFF0B1720);

  /// Ana rengin çok açık tonu: simge kutuları, seçili alanlar.
  static Color get anaSoluk => ana.withValues(alpha: _koyu ? 0.20 : 0.11);

  static Color get zemin => _sec(0xFFFFFFFF, 0xFF0F161C);

  /// Kartlı sayfaların arka planı.
  static Color get sayfa => _sec(0xFFF3F7FA, 0xFF0F161C);
  static Color get kart => _sec(0xFFFFFFFF, 0xFF1A232B);
  static Color get kartKenari => _sec(0xFFE1E9EF, 0xFF2A3742);
  static Color get alan => _sec(0xFFF0F0F0, 0xFF222D36);
  static Color get alanKenari => _koyu || _renk != RenkSecimi.mavi
      ? ana.withValues(alpha: 0.55)
      : const Color(0xFF7BAED4);

  /// Kartlardaki yazılar.
  static Color get yazi => _sec(0xFF1C2A35, 0xFFE8EEF2);
  static Color get soluk => _sec(0xFF5B6B77, 0xFF9FB0BC);
  static Color get pasif => _sec(0xFF959FA7, 0xFF56646F);
  static Color get hata => _sec(0xFFB3261E, 0xFFFF8A80);
  static Color get hataSoluk => hata.withValues(alpha: _koyu ? 0.18 : 0.09);
}

/// Tüm yazıların ailesi (OFL lisanslı, varliklar/yazi/OFL.txt).
const yaziAilesi = 'SpaceGrotesk';

/// Durum ve gezinme çubukları saydamdır, sayfa ekranın tamamını kaplar.
/// (Flutter'ın hazır `dark` stili alttaki çubuğu siyah yapar.)
SystemUiOverlayStyle get cubukStili {
  final simge = Renkler.koyu ? Brightness.light : Brightness.dark;
  return SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: simge,
    statusBarBrightness: Renkler.koyu ? Brightness.dark : Brightness.light,
    systemNavigationBarColor: Colors.transparent,
    systemNavigationBarDividerColor: Colors.transparent,
    systemNavigationBarIconBrightness: simge,
    systemNavigationBarContrastEnforced: false,
  );
}

ThemeData saraTemasi() {
  final renkler = ColorScheme.fromSeed(
    seedColor: Renkler.ana,
    brightness: Renkler.koyu ? Brightness.dark : Brightness.light,
    primary: Renkler.ana,
    onPrimary: Renkler.anaUstu,
    surface: Renkler.zemin,
    onSurface: Renkler.yazi,
    error: Renkler.hata,
  );
  return ThemeData(
    fontFamily: yaziAilesi,
    colorScheme: renkler,
    scaffoldBackgroundColor: Renkler.zemin,
    appBarTheme: AppBarTheme(
      systemOverlayStyle: cubukStili,
      backgroundColor: Renkler.zemin,
      foregroundColor: Renkler.ana,
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: Renkler.kart,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ),
  );
}

abstract final class Yazilar {
  static TextStyle _y(double boy, int kalinlik, {double? satir, Color? renk}) =>
      TextStyle(
        fontFamily: yaziAilesi,
        letterSpacing: 0,
        color: renk ?? Renkler.ana,
        fontSize: boy,
        height: satir == null ? null : satir / boy,
        fontWeight: FontWeight.values[kalinlik ~/ 100 - 1],
        fontVariations: [FontVariation.weight(kalinlik.toDouble())],
      );

  // Giriş akışı (tasarim/)
  static TextStyle get selam => _y(36, 300, satir: 44);
  static TextStyle get baslik => _y(40, 700, satir: 51);
  static TextStyle get dugme => _y(24, 700, renk: Renkler.anaUstu);
  static TextStyle get etiket => _y(14, 700);
  static TextStyle get menu => _y(12, 500);
  static TextStyle get metin => _y(16, 400);
  static TextStyle get marka => _y(19, 700);
  static TextStyle get atla => _y(20, 300);
  static TextStyle get metinKalin => _y(17, 700);

  /// Uzun yasal metinler için.
  static TextStyle get okuma => _y(15, 400, satir: 21.75, renk: Renkler.yazi);

  // Kartlı sayfalar
  static TextStyle get sayfa => _y(32, 700, satir: 40);
  static TextStyle get sayi => _y(26, 700, satir: 32);
  static TextStyle get bolum => _y(18, 700, renk: Renkler.yazi);
  static TextStyle get kart => _y(16, 600, renk: Renkler.yazi);
  static TextStyle get kartMetin => _y(15, 400, renk: Renkler.yazi);
  static TextStyle get kartAlt => _y(13, 500, renk: Renkler.soluk);
}
