import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'api.dart';

/// Süren eşleşme veya dosya aktarımı.
class ConnectOturumu {
  ConnectOturumu._(Map<Object?, Object?> o)
    : tur = o['tur']! as String,
      asama = o['asama']! as String,
      kod = o['kod'] as String?,
      uye = o['uye'] as int?,
      dosya = o['dosya'] as String?,
      boyut = o['boyut'] as int? ?? 0,
      gecen = o['gecen'] as int? ?? 0,
      hata = o['hata'] as String?,
      davet = o['davet'] as String?,
      kimden = o['kimden'] as String?;

  /// 'ekle' (yetişkin), 'katil' (yeni telefon), 'gonder' veya 'al'.
  final String tur;

  /// baglaniyor, kod, soru, bekliyor, aktariliyor, bitti, hata
  final String asama;

  /// İki ekranda da görünmesi gereken dört haneli kod.
  final String? kod;
  final int? uye;
  final String? dosya;
  final int boyut;
  final int gecen;
  final String? hata;

  /// Yeni telefona gelen davet kodu ve gönderenin adı.
  final String? davet;
  final String? kimden;

  bool get eslesme => tur == 'ekle' || tur == 'katil';
}

/// Sara Connect'in telefondaki durumu.
class ConnectDurumu {
  ConnectDurumu._(Map<Object?, Object?> d)
    : destek = d['destek']! as bool,
      izin = d['izin']! as bool,
      bluetooth = d['bluetooth']! as bool,
      konumEksik = d['konumEksik'] as bool? ?? false,
      yayinSorunu = d['yayinSorunu'] as bool? ?? false,
      acik = d['acik']! as bool,
      yakin = {
        for (final y in d['yakin']! as List)
          (y as Map)['id'] as int: y['yanYana'] as bool,
      },
      yeniler = [for (final y in d['yeniler']! as List) y as String],
      oturum = switch (d['oturum']) {
        final Map<Object?, Object?> o => ConnectOturumu._(o),
        _ => null,
      };

  /// Telefon (Android 10 ve üstü, Bluetooth LE) uygun mu?
  final bool destek;
  final bool izin;
  final bool bluetooth;

  /// Android 10 ve 11'de arama için konum servisi açık olmalıdır.
  final bool konumEksik;
  final bool yayinSorunu;

  /// Kullanıcı Sara Connect'i açtı mı?
  final bool acik;

  /// Yakındaki aile üyeleri ve yan yana olup olmadıkları.
  final Map<int, bool> yakin;

  /// Aileye katılmayı bekleyen yakındaki telefonlar.
  final List<String> yeniler;
  final ConnectOturumu? oturum;

  bool get hazir => destek && izin && bluetooth;
  bool get calisiyor => hazir && acik;
}

/// Bluetooth ile yakındaki aile telefonları. Android dışında desteklenmez.
class Connect extends ValueNotifier<ConnectDurumu?> {
  Connect._() : super(null) {
    _kanal.setMethodCallHandler((c) async {
      if (c.method == 'durum') value = ConnectDurumu._(c.arguments as Map);
    });
  }

  static final tek = Connect._();
  static const _kanal = MethodChannel('sara/connect');

  Future<void> oku() async {
    final d = await _yap('durum');
    value = d is Map ? ConnectDurumu._(d) : null;
  }

  /// Bluetooth iznini ister, Bluetooth kapalıysa açmayı sorar.
  Future<void> iste() => _yap('iste');

  Future<void> ac(bool acik) => _yap('ac', acik);

  Future<void> ara(bool acik) => _yap('ara', acik);

  /// Ailesi olmayan bu telefonu yakındaki aile telefonlarına gösterir.
  Future<void> yeni(bool acik) => _yap('yeni', acik);

  Future<void> uyeler(Aile aile, {required bool yetiskin}) => _yap('uyeler', {
    'uyeler': {for (final u in aile.uyeler) u.id: u.gorunenAd},
    'yetiskin': yetiskin,
  });

  Future<void> ekle(String yeni) => _yap('ekle', yeni);

  /// Davet kodunu karşıya yollar.
  Future<void> davetYolla(String kod) => _yap('yanit', kod);

  Future<void> dosyaYanitla(bool kabul) => _yap('yanit', kabul ? 'kabul' : '');

  Future<void> dosyaSec(int uye) => _yap('dosyaSec', uye);

  Future<void> iptal() => _yap('iptal');

  Future<Object?> _yap(String islem, [Object? veri]) async {
    try {
      return await _kanal.invokeMethod<Object?>(islem, veri);
    } on MissingPluginException {
      return null;
    } on PlatformException catch (h) {
      debugPrint('Connect $islem yapılamadı: ${h.code} ${h.message}');
      return null;
    }
  }
}

/// 1536000 → "1,5 MB"
String boyutYazi(int bayt) {
  if (bayt < 1024) return '$bayt B';
  if (bayt < 1024 * 1024) return '${(bayt / 1024).round()} KB';
  final mb = (bayt / (1024 * 1024)).toStringAsFixed(1).replaceAll('.', ',');
  return '$mb MB';
}
