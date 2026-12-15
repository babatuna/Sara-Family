import 'package:material_ui/material_ui.dart';

import '../api.dart';
import '../bilesenler.dart';
import '../koruma.dart';
import '../tema.dart';

/// Aile üyesinin adı, durumu ve pili.
class UyeSatiri extends StatelessWidget {
  const UyeSatiri({
    super.key,
    required this.uye,
    required this.ben,
    this.konumlu = false,
    this.ac,
  });

  final Kullanici uye;
  final bool ben;

  /// Rol ve süre yerine son konumu yazar.
  final bool konumlu;
  final VoidCallback? ac;

  String get _altYazi {
    if (konumlu) return konumYazi(uye);
    final rol = uye.yetiskin ? 'Yetişkin' : 'Çocuk';
    if (ben) return '$rol (sen)';
    final sure = uye.sure;
    if (sure == null) return rol;
    final sinir = sure.bugunSinir;
    final bugun = sureYazi(sure.bugunDakika);
    return sinir == null
        ? '$rol · bugün $bugun'
        : '$rol · bugün $bugun / ${sureYazi(sinir)}';
  }

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: KartSatiri(
      bas: Avatar(ad: uye.gorunenAd, no: uye.id),
      baslik: konumlu && ben ? '${uye.gorunenAd} (sen)' : uye.gorunenAd,
      alt: _altYazi,
      onTap: ac,
      sag: uye.pil == null ? null : PilYazisi(pil: uye.pil!),
    ),
  );
}

/// "Ev · 5 dk önce" veya neden konum olmadığı.
String konumYazi(Kullanici u) {
  final k = u.konum;
  if (!u.konumAcik) return 'Konum paylaşmıyor';
  final eski = k == null || DateTime.now().difference(k.zaman).inMinutes >= 15;
  final sorun = switch (u.konumSorunu) {
    'izin' => 'Telefonunda konum izni kapalı',
    'servis' => 'Telefonunun konumu kapalı',
    'arkaplan' when eski => 'Konum yalnızca uygulama açıkken geliyor',
    'alinamadi' when eski => 'Telefonu konum bulamıyor',
    _ => null,
  };
  if (k == null) return sorun ?? 'Konum bekleniyor';
  final son = 'son güncelleme ${onceYazi(k.zaman)}';
  return '${sorun ?? k.bolge ?? 'Haritada'} · $son';
}

class PilYazisi extends StatelessWidget {
  const PilYazisi({super.key, required this.pil});

  final Pil pil;

  @override
  Widget build(BuildContext context) {
    final az = pil.yuzde <= 15 && !pil.sarj;
    final renk = az ? Renkler.hata : Renkler.soluk;
    // Uzun süredir haber yoksa yüzde güncel değildir.
    final eski = DateTime.now().difference(pil.zaman).inHours >= 1;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              pil.sarj
                  ? Icons.battery_charging_full
                  : az
                  ? Icons.battery_alert
                  : Icons.battery_std,
              size: 18,
              color: renk,
              semanticLabel: pil.sarj ? 'Şarjda' : 'Pil',
            ),
            Text('%${pil.yuzde}', style: Yazilar.etiket.copyWith(color: renk)),
          ],
        ),
        if (eski)
          Text(
            onceYazi(pil.zaman),
            style: Yazilar.menu.copyWith(color: Renkler.soluk),
          ),
      ],
    );
  }
}
