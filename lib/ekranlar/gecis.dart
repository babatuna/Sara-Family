import 'package:material_ui/material_ui.dart';

import '../api.dart';
import 'aile_ekrani.dart';
import 'ana_kabuk.dart';
import 'giris_ekrani.dart';
import 'izin_ekrani.dart';
import 'yas_ekrani.dart';

/// Kullanıcının durumuna göre sıradaki ekran. [yeni], giriş veya katılma
/// sonrasıdır; çocuk telefonunda önce izinler gösterilir.
Widget siradakiEkran(Api api, Kullanici? k, {bool yeni = false}) {
  if (k == null) return GirisEkrani(api: api);
  if (k.resit == null) return YasEkrani(api: api);
  if (k.aileId == null) return AileEkrani(api: api, ben: k);
  if (k.cocuk && yeni) return IzinEkrani(api: api, ben: k);
  return AnaKabuk(api: api, ben: k);
}

/// Geri dönülemeyecek biçimde [ekran]a geçer.
void ekranaGec(BuildContext context, Widget ekran) => Navigator.of(context)
    .pushAndRemoveUntil(
      MaterialPageRoute<void>(builder: (_) => ekran),
      (_) => false,
    );
