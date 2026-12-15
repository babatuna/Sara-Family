import 'dart:async';

import 'package:flutter/foundation.dart';

import 'api.dart';
import 'connect.dart';
import 'koruma.dart';

/// Alt menüdeki sayfaların ortak verisi: aile, bugünün görevleri, istekler.
class AileDurumu extends ChangeNotifier {
  AileDurumu(this.api, this.ben);

  final Api api;
  Kullanici ben;
  Aile? aile;
  Gunluk gunluk = const Gunluk();
  KorumaDurumu? koruma;

  /// Son yenileme başarısızsa nedeni.
  String? hata;
  bool _yukleniyor = false;
  bool _kapandi = false;

  bool get yukleniyor => _yukleniyor;

  /// Kendi satırım; aile listesi gelmediyse oturum bilgisi.
  Kullanici get kendim => aile?.uye(ben.id) ?? ben;

  Iterable<Istek> get bekleyenIstekler =>
      gunluk.istekler.where((i) => i.bekliyor);

  Iterable<Gorev> get onayBekleyenler =>
      gunluk.gorevler.where((g) => g.onayBekliyor);

  String adi(int? id) => aile?.uye(id)?.gorunenAd ?? 'Eski üye';

  /// Oturum kapandıysa veya aileden çıkarıldıysa false döner.
  Future<bool> yenile() async {
    if (_yukleniyor) return true;
    _yukleniyor = true;
    _bildir();
    try {
      final k = await api.oturum();
      if (k == null || k.aileId == null || k.resit == null) {
        _sonKullanici = k;
        return false;
      }
      ben = k;
      // Servis sorunu sayfaların açılmasını geciktirmesin.
      await Koruma.esitle(k);
      koruma = await Koruma.durum();
      final (a, g) = await (api.aile(), api.gunluk()).wait;
      aile = a;
      gunluk = g;
      hata = null;
      await Connect.tek.uyeler(a, yetiskin: k.yetiskin);
      return true;
    } on ParallelWaitError catch (h) {
      final e = h.errors as (AsyncError?, AsyncError?);
      hata = _mesaj(e.$1?.error ?? e.$2?.error);
      return true;
    } on ApiHatasi catch (h) {
      hata = h.mesaj;
      return true;
    } finally {
      _yukleniyor = false;
      _bildir();
    }
  }

  Kullanici? _sonKullanici;

  /// [yenile] false döndürünce sıradaki ekranı belirleyen kullanıcı.
  Kullanici? get sonKullanici => _sonKullanici;

  void aileYaz(Aile a) {
    aile = a;
    _bildir();
  }

  void gunlukYaz(Gunluk g) {
    gunluk = g;
    _bildir();
  }

  Future<void> korumaOku() async {
    koruma = await Koruma.durum();
    _bildir();
  }

  static String _mesaj(Object? h) =>
      h is ApiHatasi ? h.mesaj : 'Beklenmeyen bir sorun oluştu.';

  void _bildir() {
    if (!_kapandi) notifyListeners();
  }

  @override
  void dispose() {
    _kapandi = true;
    super.dispose();
  }
}
