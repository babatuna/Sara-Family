import 'package:material_ui/material_ui.dart';

import '../aile_durumu.dart';
import '../bilesenler.dart';
import '../tema.dart';
import 'aile_kodu_ekrani.dart';
import 'ana_kabuk.dart';
import 'uye_ekrani.dart';
import 'uye_satiri.dart';

/// Aile üyeleri, davet ve aile ayarları.
class AileSayfasi extends StatefulWidget {
  const AileSayfasi({
    super.key,
    required this.durum,
    required this.yenile,
    required this.connectAc,
  });

  final AileDurumu durum;
  final Future<void> Function() yenile;
  final VoidCallback connectAc;

  @override
  State<AileSayfasi> createState() => _AileSayfasiState();
}

class _AileSayfasiState extends State<AileSayfasi> with IslemYapan {
  AileDurumu get _d => widget.durum;

  Future<void> _ac(Widget ekran) async {
    await Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => ekran));
    if (mounted) await widget.yenile();
  }

  Future<void> _adSor() async {
    final ad = await yaziIste(
      context,
      baslik: 'Ailen seni nasıl görsün?',
      baslangic: _d.kendim.ad ?? '',
      ipucu: 'İsmin',
    );
    if (ad == null || !mounted) return;
    await yap(() => _d.api.adYaz(ad));
    await widget.yenile();
  }

  @override
  Widget build(BuildContext context) {
    final aile = _d.aile!;
    final ben = _d.ben;
    return SaraSayfasi(
      yenile: widget.yenile,
      children: [
        SayfaBasligi(
          baslik: 'ailem.',
          alt: '${aile.ad} · ${aile.uyeler.length} kişi',
        ),
        KartGrubu(
          children: [
            for (final u in aile.uyeler)
              UyeSatiri(
                uye: u,
                ben: u.id == ben.id,
                ac: u.id == ben.id
                    ? _adSor
                    : ben.yetiskin && u.sure != null
                    ? () => _ac(
                        UyeEkrani(
                          api: _d.api,
                          uye: u,
                          yenilenmeSaati: aile.yenilenmeSaati,
                        ),
                      )
                    : null,
              ),
          ],
        ),
        if (ben.yetiskin) ...[
          const BolumBasligi('Yeni kişi ekle'),
          Kutu(
            ic: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  aile.uyeler.length == 1
                      ? 'Ailende henüz yalnızca sen varsın. Bir kod oluşturup '
                            'ailendekilerle paylaş.'
                      : 'Kodu paylaş, yeni telefona yazılınca ailene '
                            'eklensin.',
                  style: Yazilar.kartMetin,
                ),
                const SizedBox(height: 14),
                HapDugme(
                  yazi: 'Aile Kodu Oluştur',
                  onPressed: () => _ac(AileKoduEkrani(api: _d.api, aile: aile)),
                ),
              ],
            ),
          ),
        ],
        const BolumBasligi('Yakındakiler'),
        KartGrubu(
          children: [
            KartSatiri(
              simge: Icons.bluetooth,
              baslik: 'Sara Connect',
              alt: 'İnternetsiz dosya gönder, yeni telefon ekle',
              onTap: widget.connectAc,
            ),
          ],
        ),
      ],
    );
  }
}
