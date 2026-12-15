import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'api.dart';

/// Çocuk telefonundaki ekran süresi korumasının durumu.
class KorumaDurumu {
  KorumaDurumu._(Map<String, Object?> d)
    : kullanilan = d['kullanilan']! as int,
      konum = d['konum'] as String? ?? 'yok',
      konumServisi = d['konumServisi'] as bool? ?? true,
      konumKesin = d['konumKesin'] as bool? ?? true,
      markaAyari = d['markaAyari'] as bool? ?? false,
      uygulamaBilindi = d['uygulamaBilindi'] as bool? ?? true,
      _izinler = {
        for (final i in KorumaIzni.values) i: d[i.name] as bool? ?? false,
      };

  /// Bugün kullanılan dakika.
  final int kullanilan;

  /// Konum izni: 'yok', 'acikken' (yalnızca uygulama açıkken) veya 'hep'.
  final String konum;

  /// Telefonun konum servisi açık mı?
  final bool konumServisi;

  /// Yaklaşık değil, kesin konum izni verildi mi?
  final bool konumKesin;

  /// Telefonun markası arka planda çalışmayı ayrıca kısıtlıyor mu?
  final bool markaAyari;

  /// Konumun her zaman gidebilmesi için gereken her şey tamam mı?
  bool get konumTamam =>
      konum == 'hep' && konumKesin && konumServisi && verildi(KorumaIzni.pil);

  /// Uygulama sürelerini ailesinin göreceği çocuğa gösterildi mi?
  final bool uygulamaBilindi;
  final Map<KorumaIzni, bool> _izinler;

  bool verildi(KorumaIzni izin) => _izinler[izin]!;

  bool get tamam =>
      KorumaIzni.values.where((i) => i.gerekli).every((i) => _izinler[i]!);
}

/// Adları Izinler.kt ile aynıdır.
enum KorumaIzni {
  ustune(
    'Diğer uygulamaların üstünde göster',
    'Süre dolunca kilit ekranı için',
  ),
  kullanim(
    'Kullanım erişimi',
    'Uygulama süreleri ve kilitliyken telefonla arama için',
  ),
  silme('Silme koruması', 'Uygulama kolayca silinmesin diye'),
  pil('Pil kısıtlamasını kaldır', 'Sayaç arka planda durmasın diye', false);

  const KorumaIzni(this.ad, this.neden, [this.gerekli = true]);

  final String ad;
  final String neden;
  final bool gerekli;
}

/// Android'deki koruma servisiyle konuşur (bkz. KorumaServisi.kt).
/// Başka platformlarda hiçbir şey yapmaz.
abstract final class Koruma {
  static const _kanal = MethodChannel('sara/koruma');

  static Future<KorumaDurumu?> durum() async {
    try {
      final d = await _kanal.invokeMapMethod<String, Object?>('durum');
      return d == null ? null : KorumaDurumu._(d);
    } on MissingPluginException {
      return null;
    }
  }

  static Future<void> iste(KorumaIzni izin) =>
      _kanal.invokeMethod('iste', izin.name);

  static Future<void> uygulamaBilgisi() =>
      _kanal.invokeMethod('iste', 'uygulama');

  /// Önce konum iznini, verildiyse "her zaman" iznini ister.
  static Future<void> konumIste() => _yap('konumIste');

  static Future<void> bildirimAyari() => _yap('iste', 'bildirim');

  /// Çocuk bilgilendirmeyi gördü, uygulama süreleri artık gönderilebilir.
  static Future<void> uygulamaBildir() => _yap('uygulamaBildir');

  static final _simgeler = <String, Future<Uint8List?>>{};

  static Future<Uint8List?> simge(String paket) =>
      _simgeler[paket] ??= () async {
        try {
          return await _kanal.invokeMethod<Uint8List>('simge', paket);
        } on MissingPluginException {
          return null;
        } on PlatformException {
          return null;
        }
      }();

  /// Xiaomi, Huawei, Oppo gibi markalardaki otomatik başlatma sayfası.
  static Future<void> markaAyariAc() => _yap('markaAyari');

  /// Konumu şimdi almayı dener. Duyarlılığı metre olarak, alınamazsa null verir.
  static Future<int?> konumDene() async {
    try {
      final k = await _kanal.invokeMapMethod<String, Object?>('konumDene');
      return k?['dogruluk'] as int?;
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
    }
  }

  static Future<void> konumServisiAc() => _yap('iste', 'konumServisi');

  /// Arka plan servisine konum paylaşımının açılıp kapandığını bildirir.
  static Future<void> konumGonder(bool acik) => _yap('konumGonder', acik);

  /// Aile üyesinde arka plan servisini başlatır, ailesi olmayanda durdurur.
  /// Çocuk hesabında ekran süresi koruması da kurulur.
  static Future<void> esitle(Kullanici k) => k.aileId == null
      ? _yap('birak', k.id)
      : _yap('baslat', {'id': k.id, 'cocuk': k.cocuk});

  /// Çıkış yapılınca servisi durdurur.
  static Future<void> durdur() => _yap('birak');

  static Future<void> _yap(String islem, [Object? veri]) async {
    try {
      await _kanal.invokeMethod(islem, veri);
    } on MissingPluginException {
      // Bu platformda arka plan servisi yok.
    } on PlatformException catch (h) {
      debugPrint('$islem yapılamadı: ${h.code} ${h.message}');
    }
  }
}

/// 90 → "1 sa 30 dk"
String sureYazi(int dakika) {
  final (sa, dk) = (dakika ~/ 60, dakika % 60);
  return [if (sa > 0) '$sa sa', if (dk > 0 || sa == 0) '$dk dk'].join(' ');
}

/// Geçen süre: "az önce", "5 dk önce", "3 sa önce", "2 gün önce".
String onceYazi(DateTime zaman) {
  final gecen = DateTime.now().difference(zaman);
  if (gecen.inMinutes < 2) return 'az önce';
  if (gecen.inHours < 1) return '${gecen.inMinutes} dk önce';
  if (gecen.inDays < 1) return '${gecen.inHours} sa önce';
  return '${gecen.inDays} gün önce';
}
