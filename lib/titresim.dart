import 'package:flutter/services.dart';

import 'tercihler.dart';

/// Uygulamanın titreşim dili (ritimler Titresim.kt içindedir, adları aynıdır).
enum Titresim {
  /// Seçim ve sayfa değiştirme.
  tik,

  /// Düğme.
  dokun,
  ac,
  kapat,

  /// İş tamamlandı.
  basari,

  /// Görev bitti, aileye biri katıldı.
  kutlama,

  /// Telefonlar yan yana geldi: kalp atışı.
  bulusma,
  hata;

  static const _kanal = MethodChannel('sara/titresim');

  /// Ayarlardan kapatılmışsa bir şey yapmaz. Beklemeye gerek yoktur.
  Future<void> cal() async {
    if (!Tercihler.tek.titresim) return;
    try {
      await _kanal.invokeMethod<void>(name);
    } on MissingPluginException {
      // Bu platformda titreşim yok.
    } on PlatformException {
      // Titreşim olmasa da işlem sürer.
    }
  }
}
