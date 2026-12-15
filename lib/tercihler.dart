import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'tema.dart';

/// Kapatılabilen bildirimler. Yardım çağrısı ve koruma uyarısı hep açıktır.
enum BildirimTercihi {
  bolge('Güvenli bölgeler', 'Biri bölgeye girince veya çıkınca', ['bolge']),
  sure('Ek süre', 'İstekler ve yanıtlar', ['istek', 'yanit']),
  gorev('Aile görevleri', 'Yeni ve tamamlanan görevler', ['gorev']),
  pil('Pil uyarıları', 'Bir çocuğun pili azalınca', ['pil']),
  aile('Katılanlar', 'Aileye biri katılınca', ['aile']);

  const BildirimTercihi(this.ad, this.aciklama, this.turler);

  final String ad;
  final String aciklama;

  /// Sunucudaki bildirim türleri.
  final List<String> turler;
}

/// Ana ekranda gizlenebilen bölümler.
enum AnaBolum {
  sureler('Uygulama süreleri'),
  gorevler('Bugünün görevleri'),
  aile('Aile durumu');

  const AnaBolum(this.ad);

  final String ad;
}

/// Ayarlar sayfasındaki seçimler. Bu telefonda saklanır (bkz. Tercihler.kt).
class Tercihler extends ChangeNotifier {
  Tercihler._();

  static final tek = Tercihler._();
  static const _kanal = MethodChannel('sara/tercihler');

  Map<String, String> _d = {};

  Future<void> oku() async {
    try {
      _d = await _kanal.invokeMapMethod<String, String>('oku') ?? {};
    } on MissingPluginException {
      // Bu platformda saklanmaz.
    } on PlatformException catch (h) {
      debugPrint('Tercihler okunamadı: ${h.code}');
    }
    notifyListeners();
  }

  Future<void> _yaz(String ad, String deger) async {
    _d = {..._d, ad: deger};
    notifyListeners();
    try {
      await _kanal.invokeMethod('yaz', {'ad': ad, 'deger': deger});
    } on MissingPluginException {
      // Bu platformda saklanmaz.
    } on PlatformException catch (h) {
      debugPrint('Tercih yazılamadı: ${h.code}');
    }
  }

  Set<String> _kume(String ad) =>
      (_d[ad] ?? '').split(',').where((s) => s.isNotEmpty).toSet();

  TemaTuru get tema => TemaTuru.values.asNameMap()[_d['tema']] ?? .sistem;
  set tema(TemaTuru t) => _yaz('tema', t.name);

  RenkSecimi get renk => RenkSecimi.values.asNameMap()[_d['renk']] ?? .mavi;
  set renk(RenkSecimi r) => _yaz('renk', r.name);

  bool get buyukYazi => _d['buyuk_yazi'] == '1';
  set buyukYazi(bool b) => _yaz('buyuk_yazi', b ? '1' : '0');

  /// Titreşimli dokunuşlar.
  bool get titresim => _d['titresim'] != '0';
  set titresim(bool b) => _yaz('titresim', b ? '1' : '0');

  bool bildirimAcik(BildirimTercihi b) =>
      !_kume('kapali_bildirimler').contains(b.turler.first);

  void bildirimYaz(BildirimTercihi b, bool acik) {
    final k = _kume('kapali_bildirimler');
    acik ? k.removeAll(b.turler) : k.addAll(b.turler);
    _yaz('kapali_bildirimler', k.join(','));
  }

  bool gorunur(AnaBolum b) => !_kume('gizli_bolumler').contains(b.name);

  void gorunurYaz(AnaBolum b, bool acik) {
    final k = _kume('gizli_bolumler');
    acik ? k.remove(b.name) : k.add(b.name);
    _yaz('gizli_bolumler', k.join(','));
  }
}
