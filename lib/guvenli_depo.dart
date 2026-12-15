import 'package:flutter/services.dart';

import 'api.dart';

/// Anahtarı Android Keystore ile şifreleyip saklar (bkz. GuvenliDepo.kt).
class GuvenliDepo implements AnahtarDeposu {
  static const _kanal = MethodChannel('sara/guvenli_depo');

  @override
  Future<String?> oku() => _kanal.invokeMethod<String>('oku');

  @override
  Future<void> yaz(String? anahtar) => _kanal.invokeMethod('yaz', anahtar);
}
