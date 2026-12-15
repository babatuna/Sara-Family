import 'package:flutter/services.dart';

/// Telefon adı, Google girişi ve doğrulama uygulaması için Android köprüsü
/// (bkz. MainActivity.kt ve GoogleGirisi.kt).
abstract final class Guvenlik {
  static const _kanal = MethodChannel('sara/guvenlik');

  static Future<String?> cihaz() => _yap<String>('cihaz');

  /// Google girişi için bu telefonda kalan gizli bir değer üretir, özetini
  /// verir. Desteklenmeyen platformda null döner.
  static Future<String?> googleHazirla() => _yap<String>('googleHazirla');

  /// Tarayıcıdan dönüldüyse tek kullanımlık kod ve gizli değer.
  static Future<({String kod, String dogrulayici})?> googleSonuc() async {
    final s = await _yap<Map<Object?, Object?>>('googleSonuc');
    if (s == null) return null;
    return (kod: s['kod']! as String, dogrulayici: s['dogrulayici']! as String);
  }

  static Future<void> googleTemizle() => _yap<void>('googleTemizle');

  /// Google giriş sayfasını veya doğrulama uygulamasını açar. Açacak uygulama
  /// yoksa false döner.
  static Future<bool> ac(String adres) async =>
      await _yap<bool>('ac', adres) ?? false;

  static Future<T?> _yap<T>(String islem, [Object? veri]) async {
    try {
      return await _kanal.invokeMethod<T>(islem, veri);
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
    }
  }
}
