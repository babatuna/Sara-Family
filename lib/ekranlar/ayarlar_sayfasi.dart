import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../aile_durumu.dart';
import '../bilesenler.dart';
import '../connect.dart';
import '../koruma.dart';
import '../tema.dart';
import '../tercihler.dart';
import '../titresim.dart';
import 'ana_kabuk.dart';
import 'gorev_sayfasi.dart';
import 'guvenlik_ekrani.dart';
import 'hesap_ekrani.dart';
import 'izin_ekrani.dart';

/// Profil, görünüm, bildirimler, gizlilik ve aile tercihleri.
class AyarlarSayfasi extends StatefulWidget {
  const AyarlarSayfasi({
    super.key,
    required this.durum,
    required this.yenile,
    required this.git,
    required this.connectAc,
  });

  /// pubspec.yaml ile aynıdır.
  static const surum = '1.7.0';
  static const destek = 'destek@sarasecurity.com.tr';

  final AileDurumu durum;
  final Future<void> Function() yenile;

  /// Alt menüdeki sayfayı açar.
  final ValueChanged<int> git;
  final VoidCallback connectAc;

  @override
  State<AyarlarSayfasi> createState() => _AyarlarSayfasiState();
}

class _AyarlarSayfasiState extends State<AyarlarSayfasi> with IslemYapan {
  final _t = Tercihler.tek;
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

  Future<void> _aileAdiSor() async {
    final ad = await yaziIste(
      context,
      baslik: 'Ailenin adı',
      baslangic: _d.aile!.ad,
    );
    if (ad == null || !mounted) return;
    await yap(() async => _d.aileYaz(await _d.api.aileAdiYaz(ad)));
  }

  Future<void> _saatSor() async {
    final saat = await showDialog<int>(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('Günlük süre ve görevler saat kaçta yenilensin?'),
        children: [
          for (var s = 0; s < 24; s++)
            SimpleDialogOption(
              onPressed: () => Navigator.of(context).pop(s),
              child: Text(
                saatYazi(s),
                style: s == _d.aile!.yenilenmeSaati
                    ? Yazilar.metinKalin
                    : Yazilar.kartMetin,
              ),
            ),
        ],
      ),
    );
    if (saat == null || !mounted) return;
    await yap(() async => _d.aileYaz(await _d.api.saatYaz(saat)));
  }

  Future<void> _destek() async {
    await Clipboard.setData(const ClipboardData(text: AyarlarSayfasi.destek));
    if (mounted) bilgiGoster(context, 'Destek adresi kopyalandı.');
  }

  Widget _profil() {
    final ben = _d.kendim;
    return Kutu(
      onTap: bekliyor ? null : _adSor,
      ic: const EdgeInsets.all(18),
      child: Row(
        children: [
          Avatar(ad: ben.gorunenAd, no: ben.id, boy: 62),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(ben.gorunenAd, style: Yazilar.bolum),
                Text(
                  ben.eposta,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Yazilar.kartAlt,
                ),
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: Renkler.anaSoluk,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    ben.cocuk ? 'Çocuk hesabı' : 'Yetişkin hesabı',
                    style: Yazilar.menu,
                  ),
                ),
              ],
            ),
          ),
          Icon(Icons.edit_outlined, color: Renkler.ana),
        ],
      ),
    );
  }

  Widget _gorunum() => KartGrubu(
    children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Tema', style: Yazilar.kart),
            const SizedBox(height: 10),
            Row(
              children: [
                for (final (i, t) in TemaTuru.values.indexed) ...[
                  if (i > 0) const SizedBox(width: 8),
                  Expanded(
                    child: _TemaKutusu(
                      tema: t,
                      secili: _t.tema == t,
                      onTap: () {
                        Titresim.tik.cal();
                        _t.tema = t;
                      },
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Renk', style: Yazilar.kart),
            Text(_t.renk.ad, style: Yazilar.kartAlt),
            const SizedBox(height: 6),
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              children: [
                for (final r in RenkSecimi.values)
                  _RenkNoktasi(
                    renk: r,
                    secili: _t.renk == r,
                    onTap: () {
                      Titresim.tik.cal();
                      _t.renk = r;
                    },
                  ),
              ],
            ),
          ],
        ),
      ),
      AnahtarSatiri(
        simge: Icons.format_size,
        baslik: 'Büyük yazı',
        acik: _t.buyukYazi,
        degisince: (b) => _t.buyukYazi = b,
      ),
      AnahtarSatiri(
        simge: Icons.vibration,
        baslik: 'Titreşimli dokunuşlar',
        alt: 'Düğmelerde, görevlerde ve Sara Connect\'te',
        acik: _t.titresim,
        degisince: (b) {
          _t.titresim = b;
          if (b) Titresim.kutlama.cal();
        },
      ),
    ],
  );

  Widget _gizlilik() {
    final ben = _d.kendim;
    final k = _d.koruma;
    final connect = Connect.tek.value;
    return KartGrubu(
      children: [
        KartSatiri(
          simge: Icons.lock_outline,
          baslik: 'Giriş güvenliği',
          alt: _d.ben.ikiAdim
              ? 'Doğrulama uygulaması açık'
              : 'Şifre, doğrulama uygulaması ve açık oturumlar',
          onTap: () => _ac(GuvenlikEkrani(api: _d.api, ben: _d.ben)),
        ),
        KartSatiri(
          simge: Icons.location_on_outlined,
          baslik: 'Konum paylaşımı',
          alt: !ben.konumAcik
              ? 'Kapalı'
              : k?.konum == 'yok'
              ? 'Açık ama telefonun izni eksik'
              : 'Açık, yalnızca ailen görür',
          onTap: () => widget.git(2),
        ),
        KartSatiri(
          simge: Icons.bluetooth,
          baslik: 'Sara Connect',
          alt: connect?.calisiyor ?? false
              ? 'Açık, yakındaki ailen seni görür'
              : 'Kapalı',
          onTap: widget.connectAc,
        ),
        if (ben.cocuk)
          KartSatiri(
            simge: Icons.shield_outlined,
            baslik: 'Ekran süresi izinleri',
            alt: k?.tamam ?? false ? 'Tamam' : 'Eksik izin var',
            onTap: () => _ac(IzinEkrani(api: _d.api, ben: _d.ben)),
          ),
        KartSatiri(
          simge: Icons.manage_accounts_outlined,
          baslik: 'Hesap ve gizlilik',
          alt: ben.cocuk
              ? 'Koşullar ve KVKK'
              : 'Koşullar, KVKK, çıkış ve hesap silme',
          onTap: () => _ac(HesapEkrani(api: _d.api, ben: _d.ben)),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([_t, Connect.tek]),
    builder: (context, _) {
      final aile = _d.aile!;
      return SaraSayfasi(
        children: [
          const SayfaBasligi(baslik: 'ayarlar.'),
          _profil(),
          const BolumBasligi('Görünüm'),
          _gorunum(),
          const BolumBasligi('Ana ekranda göster'),
          KartGrubu(
            children: [
              for (final b in AnaBolum.values)
                AnahtarSatiri(
                  baslik: b.ad,
                  acik: _t.gorunur(b),
                  degisince: (a) => _t.gorunurYaz(b, a),
                ),
            ],
          ),
          const BolumBasligi('Bildirimler'),
          KartGrubu(
            children: [
              for (final b in BildirimTercihi.values)
                // Pil uyarısı yalnızca yetişkinlere gelir.
                if (b != BildirimTercihi.pil || _d.ben.yetiskin)
                  AnahtarSatiri(
                    baslik: b.ad,
                    alt: b.aciklama,
                    acik: _t.bildirimAcik(b),
                    degisince: (a) => _t.bildirimYaz(b, a),
                  ),
              const KartSatiri(
                simge: Icons.sos,
                baslik: 'Yardım çağrısı hep açık',
                alt: 'Koruma uyarısı da kapatılamaz.',
              ),
              const KartSatiri(
                simge: Icons.notifications_active_outlined,
                baslik: 'Ses ve telefonun bildirim ayarları',
                onTap: Koruma.bildirimAyari,
              ),
            ],
          ),
          if (_d.ben.yetiskin) ...[
            const BolumBasligi('Aile tercihleri'),
            KartGrubu(
              children: [
                KartSatiri(
                  simge: Icons.family_restroom,
                  baslik: 'Ailenin adı',
                  sag: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 130),
                    child: Text(
                      aile.ad,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Yazilar.etiket,
                    ),
                  ),
                  onTap: bekliyor ? null : _aileAdiSor,
                ),
                KartSatiri(
                  simge: Icons.update,
                  baslik: 'Yenilenme saati',
                  alt: 'Günlük süre ve görevler',
                  sag: Text(
                    saatYazi(aile.yenilenmeSaati),
                    style: Yazilar.etiket,
                  ),
                  onTap: bekliyor ? null : _saatSor,
                ),
              ],
            ),
          ],
          const BolumBasligi('Gizlilik ve güvenlik'),
          _gizlilik(),
          const BolumBasligi('Hakkında'),
          KartGrubu(
            children: [
              KartSatiri(
                simge: Icons.support_agent,
                baslik: 'Destek',
                alt: AyarlarSayfasi.destek,
                sag: Icon(Icons.copy, size: 20, color: Renkler.soluk),
                onTap: _destek,
              ),
              KartSatiri(
                simge: Icons.info_outline,
                baslik: 'Sürüm',
                sag: Text(AyarlarSayfasi.surum, style: Yazilar.etiket),
              ),
            ],
          ),
        ],
      );
    },
  );
}

class _TemaKutusu extends StatelessWidget {
  const _TemaKutusu({
    required this.tema,
    required this.secili,
    required this.onTap,
  });

  final TemaTuru tema;
  final bool secili;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    selected: secili,
    button: true,
    child: Material(
      color: secili ? Renkler.anaSoluk : Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: secili ? Renkler.ana : Renkler.kartKenari,
          width: secili ? 2 : 1,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
          child: Column(
            children: [
              Icon(tema.simge, color: secili ? Renkler.ana : Renkler.soluk),
              const SizedBox(height: 6),
              Text(
                tema.ad,
                textAlign: TextAlign.center,
                style: Yazilar.menu.copyWith(
                  color: secili ? Renkler.ana : Renkler.yazi,
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class _RenkNoktasi extends StatelessWidget {
  const _RenkNoktasi({
    required this.renk,
    required this.secili,
    required this.onTap,
  });

  final RenkSecimi renk;
  final bool secili;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    label: renk.ad,
    selected: secili,
    button: true,
    child: InkResponse(
      radius: 26,
      onTap: onTap,
      child: SizedBox.square(
        dimension: 48,
        child: Center(
          child: Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: Renkler.koyu ? renk.koyu : renk.acik,
              shape: BoxShape.circle,
              border: secili
                  ? Border.all(color: Renkler.yazi, width: 2.5)
                  : null,
            ),
            child: secili
                ? Icon(Icons.check, size: 20, color: Renkler.anaUstu)
                : null,
          ),
        ),
      ),
    ),
  );
}
