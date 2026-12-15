import 'package:material_ui/material_ui.dart';

import '../aile_durumu.dart';
import '../api.dart';
import '../bilesenler.dart';
import '../harita.dart';
import '../koruma.dart';
import '../tema.dart';
import 'ana_kabuk.dart';
import 'bolge_ekrani.dart';
import 'konum_durum_ekrani.dart';
import 'konum_riza_ekrani.dart';
import 'uye_satiri.dart';

/// Aile haritası: son konumlar ve güvenli bölgeler.
class HaritaSayfasi extends StatefulWidget {
  const HaritaSayfasi({super.key, required this.durum});

  final AileDurumu durum;

  @override
  State<HaritaSayfasi> createState() => _HaritaSayfasiState();
}

class _HaritaSayfasiState extends State<HaritaSayfasi> with IslemYapan {
  /// Hiç konum yokken Türkiye görünür.
  static const _turkiye = Nokta(39.0, 35.2);

  final _kumanda = HaritaKumandasi(_turkiye, 5);
  bool _sigdirildi = false;

  AileDurumu get _d => widget.durum;

  @override
  void dispose() {
    _kumanda.dispose();
    super.dispose();
  }

  Future<void> _paylas() async {
    final onay = await Navigator.of(context)
        .push(MaterialPageRoute<bool>(builder: (_) => const KonumRizaEkrani()));
    if (!(onay ?? false) || !mounted) return;
    final oldu = await yap(
      () async => _d.aileYaz(
        await _d.api.konumPaylas(true, riza: KonumRizaEkrani.surum),
      ),
    );
    if (!oldu) return;
    await Koruma.konumGonder(true);
    await Koruma.konumIste();
    await _d.korumaOku();
    if (mounted && _d.koruma != null) await _kontrol();
  }

  Future<void> _kontrol() async {
    await Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => const KonumDurumEkrani()));
    await _d.korumaOku();
  }

  Future<void> _kapat() async {
    final onay = await onayIste(
      context,
      baslik: 'Konum paylaşımı kapatılsın mı?',
      metin: 'Ailen artık konumunu görmez, son konumun da silinir.',
      dugme: 'Kapat',
    );
    if (!onay || !mounted) return;
    await yap(() async => _d.aileYaz(await _d.api.konumPaylas(false)));
    await Koruma.konumGonder(false);
  }

  Future<void> _bolgeEkle() async {
    final a = await Navigator.of(context).push(
      MaterialPageRoute<Aile>(
        builder: (_) => BolgeEkrani(
          api: _d.api,
          merkez: _kumanda.yakinlik < 10 ? null : _kumanda.merkez,
          aile: _d.aile!,
        ),
      ),
    );
    if (a != null) _d.aileYaz(a);
  }

  Future<void> _bolgeSil(Bolge b) async {
    final onay = await onayIste(
      context,
      baslik: 'Güvenli bölge silinsin mi?',
      metin: '"${b.ad}" için artık bildirim gelmez.',
      dugme: 'Sil',
    );
    if (!onay || !mounted) return;
    await yap(() async => _d.aileYaz(await _d.api.bolgeSil(b.id)));
  }

  static Nokta _yer(Konum k) => Nokta(k.enlem, k.boylam);

  /// Konum paylaşılıyor ama telefon izin vermiyorsa ne yapılacağı.
  Widget? _izinUyarisi() {
    final k = _d.koruma;
    if (k == null || !_d.kendim.konumAcik) return null;
    if (k.konumTamam) return null;
    final engel = k.konum != 'hep' || !k.konumServisi;
    final yazi = switch (k.konum) {
      _ when !k.konumServisi => 'Telefonunun konumu kapalı, konumun gitmiyor.',
      'yok' => 'Konum izni verilmediği için konumun gitmiyor.',
      'acikken' => 'Konumun yalnızca uygulama açıkken güncelleniyor.',
      _ when !k.konumKesin => 'Ailen konumunu ancak yaklaşık görüyor.',
      _ => 'Telefonun pil tasarrufu için konumunu durdurabilir.',
    };
    return Kutu(
      kenar: engel ? Renkler.hata : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(yazi, style: Yazilar.metin),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: _kontrol,
              child: const Text('Kontrol Et ve Düzelt'),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final aile = _d.aile!;
    final ben = _d.kendim;
    final gorunen = [
      for (final u in aile.uyeler)
        if (u.konum != null) u,
    ];
    final uyari = _izinUyarisi();
    return AnnotatedRegion(
      value: cubukStili,
      child: ColoredBox(
        color: Renkler.sayfa,
        child: SafeArea(
          bottom: false,
          child: Column(
            children: [
              Expanded(
                flex: 5,
                child: LayoutBuilder(
                  builder: (context, kisit) {
                    if (!_sigdirildi && gorunen.isNotEmpty) {
                      _sigdirildi = true;
                      _kumanda.sigdir([
                        for (final u in gorunen) _yer(u.konum!),
                      ], kisit.biggest);
                    }
                    return Harita(
                      kumanda: _kumanda,
                      daireler: [
                        for (final b in aile.bolgeler)
                          HaritaDairesi(
                            yer: Nokta(b.enlem, b.boylam),
                            metre: b.yaricap.toDouble(),
                            ad: b.ad,
                          ),
                      ],
                      isaretler: [
                        for (final u in gorunen)
                          HaritaIsareti(
                            yer: _yer(u.konum!),
                            child: _UyeIsareti(uye: u),
                          ),
                      ],
                    );
                  },
                ),
              ),
              Expanded(
                flex: 4,
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
                  children: [
                    if (!ben.konumAcik)
                      Kutu(
                        ic: EdgeInsets.zero,
                        child: KartSatiri(
                          simge: Icons.share_location,
                          baslik: 'Konumunu ailenle paylaş',
                          onTap: bekliyor ? null : _paylas,
                        ),
                      ),
                    ?uyari,
                    KartGrubu(
                      children: [
                        for (final u in aile.uyeler)
                          UyeSatiri(
                            uye: u,
                            ben: u.id == ben.id,
                            konumlu: true,
                            ac: u.konum == null
                                ? null
                                : () => _kumanda.git(_yer(u.konum!), 16),
                          ),
                      ],
                    ),
                    const BolumBasligi('Güvenli bölgeler'),
                    for (final b in aile.bolgeler)
                      Kutu(
                        ic: EdgeInsets.zero,
                        child: KartSatiri(
                          simge: Icons.place_outlined,
                          baslik: '${b.ad} · ${b.yaricap} m',
                          onTap: () =>
                              _kumanda.git(Nokta(b.enlem, b.boylam), 16),
                          sag: !ben.yetiskin
                              ? null
                              : IconButton(
                                  tooltip: 'Bölgeyi sil',
                                  color: Renkler.soluk,
                                  icon: const Icon(Icons.delete_outline),
                                  onPressed: bekliyor
                                      ? null
                                      : () => _bolgeSil(b),
                                ),
                        ),
                      ),
                    if (aile.bolgeler.isEmpty)
                      Padding(
                        padding: EdgeInsets.only(bottom: 10),
                        child: Text(
                          'Ev veya okul gibi bir yer eklenince, ailenden biri '
                          'oraya girip çıktığında bildirim gelir.',
                          style: Yazilar.kartAlt,
                        ),
                      ),
                    if (ben.yetiskin)
                      Center(
                        child: HapDugme(
                          yazi: 'Güvenli Bölge Ekle',
                          onPressed: bekliyor ? null : _bolgeEkle,
                        ),
                      ),
                    if (ben.konumAcik && _d.koruma != null)
                      Center(
                        child: YaziDugme(
                          yazi: 'Konum kontrolü',
                          onPressed: _kontrol,
                        ),
                      ),
                    if (ben.konumAcik && ben.yetiskin)
                      Center(
                        child: YaziDugme(
                          yazi: 'Konum paylaşımımı kapat',
                          onPressed: bekliyor ? null : _kapat,
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Üyenin baş harfi ve altında sivri uç.
class _UyeIsareti extends StatelessWidget {
  const _UyeIsareti({required this.uye});

  final Kullanici uye;

  @override
  Widget build(BuildContext context) => Semantics(
    label: uye.gorunenAd,
    child: ExcludeSemantics(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 40,
            height: 40,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: Avatar.renk(uye.id),
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 3),
              boxShadow: const [
                BoxShadow(color: Color(0x55000000), blurRadius: 5),
              ],
            ),
            child: Text(
              basHarf(uye.gorunenAd),
              textScaler: TextScaler.noScaling,
              style: Yazilar.metinKalin.copyWith(color: Colors.white),
            ),
          ),
          Container(width: 4, height: 9, color: Avatar.renk(uye.id)),
        ],
      ),
    ),
  );
}
