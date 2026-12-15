import 'package:material_ui/material_ui.dart';

import '../aile_durumu.dart';
import '../api.dart';
import '../bilesenler.dart';
import '../connect.dart';
import '../ekran_suresi.dart';
import '../koruma.dart';
import '../tema.dart';
import '../tercihler.dart';
import 'ana_kabuk.dart';
import 'bildirim_ekrani.dart';
import 'izin_ekrani.dart';
import 'uye_ekrani.dart';
import 'uye_satiri.dart';

/// Günün özeti: kalan süre, bekleyen onaylar, görevler ve aile.
class AnaMenu extends StatefulWidget {
  const AnaMenu({
    super.key,
    required this.durum,
    required this.yenile,
    required this.git,
    required this.connectAc,
  });

  final AileDurumu durum;
  final Future<void> Function() yenile;

  /// Alt menüdeki sayfayı açar.
  final ValueChanged<int> git;
  final VoidCallback connectAc;

  @override
  State<AnaMenu> createState() => _AnaMenuState();
}

class _AnaMenuState extends State<AnaMenu> with IslemYapan {
  AileDurumu get _d => widget.durum;

  Future<void> _adSor() async {
    final ad = await yaziIste(
      context,
      baslik: 'Ailen seni nasıl görsün?',
      ipucu: 'İsmin',
    );
    if (ad == null || !mounted) return;
    await yap(() => _d.api.adYaz(ad));
    await widget.yenile();
  }

  Future<void> _sureIste() async {
    final istek = await showDialog<(int, String)>(
      context: context,
      builder: (_) => const _SureIstePenceresi(),
    );
    if (istek == null || !mounted) return;
    await yap(() async {
      _d.gunlukYaz(await _d.api.sureIste(istek.$1, istek.$2));
      if (mounted) bilgiGoster(context, 'İsteğin yetişkinlere gönderildi.');
    });
  }

  Future<void> _imdat() async {
    final onay = await onayIste(
      context,
      baslik: 'Yardım çağrılsın mı?',
      metin:
          'Ailendeki herkese "yardım istiyor" bildirimi gider. Bildirim '
          'birkaç dakika gecikebilir. Tehlikedeysen önce 112\'yi ara.',
      dugme: 'Gönder',
    );
    if (!onay || !mounted) return;
    await yap(() async {
      await _d.api.imdat();
      if (mounted) bilgiGoster(context, 'Yardım çağrın ailene gönderildi.');
    });
  }

  Future<void> _ac(Widget ekran) async {
    await Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => ekran));
    if (mounted) await widget.yenile();
  }

  List<Widget> _cocukSuresi(Sure sure) {
    final sinir = sure.bugunSinir;
    final kullanilan = _d.koruma?.kullanilan ?? sure.bugunDakika;
    final kalan = sinir == null ? null : (sinir - kullanilan).clamp(0, sinir);
    final istek = _d.gunluk.istekler.firstOrNull;
    final koruma = _d.koruma;
    return [
      if (!(koruma?.tamam ?? true))
        _DugmeliKart(
          simge: Icons.gpp_maybe_outlined,
          tehlike: true,
          yazi:
              'Ekran süresinin çalışması için bir yetişkinle birlikte izinleri '
              'tamamla.',
          dugme: 'İzinleri Tamamla',
          onTap: () => _ac(IzinEkrani(api: _d.api, ben: _d.ben)),
        )
      else if (!(koruma?.uygulamaBilindi ?? true))
        _DugmeliKart(
          simge: Icons.visibility_outlined,
          yazi:
              'Yeni: Ailendeki yetişkinler bugün hangi uygulamayı ne kadar '
              'kullandığını görecek. Uygulamaların içinde ne yaptığını, '
              'mesajlarını veya fotoğraflarını görmezler.',
          dugme: 'Anladım',
          onTap: () async {
            await Koruma.uygulamaBildir();
            await _d.korumaOku();
          },
        ),
      Kutu(
        ic: const EdgeInsets.all(20),
        child: Column(
          children: [
            SureHalkasi(
              oran: sinir == null
                  ? 0
                  : sinir == 0
                  ? 1
                  : kullanilan / sinir,
              doldu: kalan == 0,
              yazi: sureYazi(kalan ?? kullanilan),
              alt: kalan == null ? 'kullandın' : 'kaldı',
            ),
            const SizedBox(height: 14),
            Text(
              kalan == null
                  ? 'Bugün ${sureYazi(kullanilan)} kullandın.'
                  : 'Bugün ${sureYazi(kalan)} süren kaldı.',
              textAlign: TextAlign.center,
              style: Yazilar.kart,
            ),
            if (sinir != null) ...[
              Text(
                '${sureYazi(sinir)} sürenin ${sureYazi(kullanilan)} kadarını '
                'kullandın',
                textAlign: TextAlign.center,
                style: Yazilar.kartAlt,
              ),
              const SizedBox(height: 14),
              if (istek?.bekliyor ?? false)
                Text(
                  '${istek!.dakika} dakikalık isteğin yanıt bekliyor.',
                  textAlign: TextAlign.center,
                  style: Yazilar.etiket,
                )
              else
                HapDugme(
                  yazi: 'Ek Süre İste',
                  onPressed: bekliyor ? null : _sureIste,
                ),
            ],
          ],
        ),
      ),
      if (sure.uygulamalar != null &&
          Tercihler.tek.gorunur(AnaBolum.sureler)) ...[
        const BolumBasligi('Bugün kullandıkların'),
        Kutu(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (uygulamaYokYazisi(sure) case final yok?)
                Text(yok, style: Yazilar.kartAlt)
              else
                UygulamaListesi(uygulamalar: sure.uygulamalar!, enCok: 8),
              const SizedBox(height: 4),
              Text(
                'Bu listeyi ailendeki yetişkinler de görür.',
                style: Yazilar.kartAlt,
              ),
            ],
          ),
        ),
      ],
    ];
  }

  List<Widget> _bekleyenler() => [
    for (final i in _d.bekleyenIstekler)
      _OnayKutusu(
        yazi: '${_d.adi(i.uyeId)} ${i.dakika} dakika ek süre istiyor.',
        alt: i.sebep,
        onayYazi: '${i.dakika} dk Ver',
        onayla: bekliyor
            ? null
            : () => yap(
                () async =>
                    _d.gunlukYaz(await _d.api.sureYanitla(i.id, i.dakika)),
              ),
        reddet: bekliyor
            ? null
            : () => yap(
                () async => _d.gunlukYaz(await _d.api.sureYanitla(i.id, 0)),
              ),
      ),
    for (final g in _d.onayBekleyenler)
      _OnayKutusu(
        yazi: '${_d.adi(g.yapanId)} bitirdi: ${g.baslik}',
        alt: 'Onaylarsan ${g.odulDakika} dakika ek süre kazanır.',
        onayYazi: 'Onayla',
        onayla: bekliyor
            ? null
            : () => yap(
                () async => _d.gunlukYaz(await _d.api.gorevOnayla(g.id, true)),
              ),
        reddet: bekliyor
            ? null
            : () => yap(
                () async => _d.gunlukYaz(await _d.api.gorevOnayla(g.id, false)),
              ),
      ),
  ];

  Widget _ustBilgi(Kullanici ben) => SayfaBasligi(
    baslik: 'merhaba, ${ben.gorunenAd}.',
    alt: _tarih(DateTime.now()),
    sag: IconButton.filled(
      tooltip: 'Bildirimler',
      style: IconButton.styleFrom(
        backgroundColor: Renkler.anaSoluk,
        foregroundColor: Renkler.ana,
        fixedSize: const Size(48, 48),
      ),
      icon: const Icon(Icons.notifications_outlined),
      onPressed: () => _ac(BildirimEkrani(api: _d.api)),
    ),
  );

  Widget _kisayollar(bool yetiskin) => Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _Kisayol(
          simge: yetiskin ? Icons.add_task : Icons.task_alt,
          yazi: yetiskin ? 'Görev ekle' : 'Görevlerim',
          onTap: () => widget.git(1),
        ),
        _Kisayol(
          simge: Icons.place_outlined,
          yazi: 'Konumlar',
          onTap: () => widget.git(2),
        ),
        _Kisayol(
          simge: Icons.send_to_mobile_outlined,
          yazi: 'Dosya gönder',
          onTap: widget.connectAc,
        ),
        _Kisayol(
          simge: Icons.sos,
          yazi: 'Yardım çağır',
          tehlike: true,
          onTap: bekliyor ? null : _imdat,
        ),
      ],
    ),
  );

  List<Widget> _cocuklar() {
    final cocuklar = [
      for (final u in _d.aile!.uyeler)
        if (u.sure != null) u,
    ];
    return [
      const BolumBasligi('Çocukların ekran süresi'),
      for (final u in cocuklar)
        CocukSureKarti(
          uye: u,
          ac: () => _ac(
            UyeEkrani(
              api: _d.api,
              uye: u,
              yenilenmeSaati: _d.aile!.yenilenmeSaati,
            ),
          ),
        ),
      if (cocuklar.isEmpty)
        Kutu(
          onTap: () => widget.git(3),
          ic: EdgeInsets.zero,
          child: const KartSatiri(
            simge: Icons.child_care,
            baslik: 'Henüz çocuk eklenmedi',
            alt:
                'Aile kodu oluşturup çocuğunun telefonunu eklersen, hangi '
                'uygulamada ne kadar kaldığını burada görürsün.',
          ),
        ),
    ];
  }

  Widget _gorevOzeti(List<Gorev> gorevler) {
    final biten = gorevler.where((g) => g.tamam).length;
    return Kutu(
      onTap: () => widget.git(1),
      child: gorevler.isEmpty
          ? Text('Bugün için görev yok.', style: Yazilar.kartAlt)
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  '$biten / ${gorevler.length} tamam',
                  style: Yazilar.kartAlt,
                ),
                const SizedBox(height: 6),
                SureCubugu(oran: biten / gorevler.length, boy: 6),
                const SizedBox(height: 6),
                for (final g in gorevler.take(3))
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 5),
                    child: Row(
                      children: [
                        Icon(
                          g.tamam
                              ? Icons.check_circle
                              : g.onayBekliyor
                              ? Icons.hourglass_top
                              : Icons.circle_outlined,
                          size: 21,
                          color: g.tamam ? Renkler.ana : Renkler.soluk,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            g.baslik,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Yazilar.kartMetin,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          g.atananId == null ? 'Herkes' : _d.adi(g.atananId),
                          style: Yazilar.kartAlt,
                        ),
                      ],
                    ),
                  ),
              ],
            ),
    );
  }

  Widget _yanYana() => ValueListenableBuilder(
    valueListenable: Connect.tek,
    builder: (_, c, _) {
      final adlar = [
        for (final u in _d.aile!.uyeler)
          if (c?.yakin[u.id] ?? false) u.gorunenAd,
      ];
      if (adlar.isEmpty || !c!.calisiyor) return const SizedBox();
      return Kutu(
        kenar: Renkler.ana,
        ic: EdgeInsets.zero,
        child: KartSatiri(
          simge: Icons.people,
          baslik: '${adlar.join(', ')} ile yan yanasınız!',
          alt: 'Dosya göndermek için dokun',
          onTap: widget.connectAc,
        ),
      );
    },
  );

  @override
  Widget build(BuildContext context) {
    final ben = _d.kendim;
    final t = Tercihler.tek;
    return SaraSayfasi(
      yenile: widget.yenile,
      children: [
        _ustBilgi(ben),
        if (_d.hata != null)
          Padding(
            padding: const EdgeInsets.only(left: 4, bottom: 12),
            child: Text(
              '${_d.hata!} Son bilinen bilgiler gösteriliyor.',
              style: Yazilar.kartAlt.copyWith(color: Renkler.hata),
            ),
          ),
        if (ben.ad == null)
          Kutu(
            ic: EdgeInsets.zero,
            child: KartSatiri(
              simge: Icons.badge_outlined,
              baslik: 'İsmini yaz',
              alt: 'Ailen seni e-posta adresinle değil isminle görsün.',
              onTap: _adSor,
            ),
          ),
        if (ben.cocuk && ben.sure != null) ..._cocukSuresi(ben.sure!),
        if (ben.yetiskin) ..._bekleyenler(),
        _yanYana(),
        _kisayollar(ben.yetiskin),
        if (ben.yetiskin && t.gorunur(AnaBolum.sureler)) ..._cocuklar(),
        if (t.gorunur(AnaBolum.gorevler)) ...[
          const BolumBasligi('Bugünün görevleri'),
          _gorevOzeti(_d.gunluk.gorevler),
        ],
        if (t.gorunur(AnaBolum.aile)) ...[
          const BolumBasligi('Ailem'),
          KartGrubu(
            children: [
              for (final u in _d.aile!.uyeler)
                UyeSatiri(uye: u, ben: u.id == ben.id, konumlu: true),
            ],
          ),
        ],
      ],
    );
  }
}

/// "Cumartesi, 12 Aralık"
String _tarih(DateTime t) {
  const gunler = [
    'Pazartesi',
    'Salı',
    'Çarşamba',
    'Perşembe',
    'Cuma',
    'Cumartesi',
    'Pazar', //
  ];
  const aylar = [
    'Ocak', 'Şubat', 'Mart', 'Nisan', 'Mayıs', 'Haziran', 'Temmuz', //
    'Ağustos', 'Eylül', 'Ekim', 'Kasım', 'Aralık',
  ];
  return '${gunler[t.weekday - 1]}, ${t.day} ${aylar[t.month - 1]}';
}

class _Kisayol extends StatelessWidget {
  const _Kisayol({
    required this.simge,
    required this.yazi,
    required this.onTap,
    this.tehlike = false,
  });

  final IconData simge;
  final String yazi;
  final VoidCallback? onTap;
  final bool tehlike;

  @override
  Widget build(BuildContext context) => Expanded(
    child: MergeSemantics(
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 2),
          child: Column(
            children: [
              Container(
                width: 54,
                height: 54,
                decoration: BoxDecoration(
                  color: tehlike ? Renkler.hata : Renkler.ana,
                  borderRadius: BorderRadius.circular(19),
                ),
                child: Icon(simge, size: 26, color: Renkler.anaUstu),
              ),
              const SizedBox(height: 6),
              Text(
                yazi,
                textAlign: TextAlign.center,
                style: Yazilar.menu.copyWith(
                  color: tehlike ? Renkler.hata : Renkler.yazi,
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class _DugmeliKart extends StatelessWidget {
  const _DugmeliKart({
    required this.simge,
    required this.yazi,
    required this.dugme,
    required this.onTap,
    this.tehlike = false,
  });

  final IconData simge;
  final String yazi;
  final String dugme;
  final VoidCallback onTap;
  final bool tehlike;

  @override
  Widget build(BuildContext context) => Kutu(
    kenar: tehlike ? Renkler.hata : Renkler.ana,
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SimgeKutusu(simge, tehlike: tehlike),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(yazi, style: Yazilar.kartMetin),
              TextButton(
                style: TextButton.styleFrom(padding: EdgeInsets.zero),
                onPressed: onTap,
                child: Text(dugme, style: Yazilar.etiket),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _OnayKutusu extends StatelessWidget {
  const _OnayKutusu({
    required this.yazi,
    required this.alt,
    required this.onayYazi,
    required this.onayla,
    required this.reddet,
  });

  final String yazi;
  final String? alt;
  final String onayYazi;
  final VoidCallback? onayla;
  final VoidCallback? reddet;

  @override
  Widget build(BuildContext context) => Kutu(
    kenar: Renkler.ana,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            const SimgeKutusu(Icons.notification_important_outlined),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(yazi, style: Yazilar.kart),
                  if (alt != null) Text(alt!, style: Yazilar.kartAlt),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Wrap(
          alignment: WrapAlignment.end,
          spacing: 8,
          children: [
            TextButton(onPressed: reddet, child: const Text('Şimdi Değil')),
            FilledButton(onPressed: onayla, child: Text(onayYazi)),
          ],
        ),
      ],
    ),
  );
}

class _SureIstePenceresi extends StatefulWidget {
  const _SureIstePenceresi();

  @override
  State<_SureIstePenceresi> createState() => _SureIstePenceresiState();
}

class _SureIstePenceresiState extends State<_SureIstePenceresi> {
  final _sebep = TextEditingController();
  int _dakika = 15;

  @override
  void dispose() {
    _sebep.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    scrollable: true,
    title: const Text('Ne kadar ek süre istiyorsun?'),
    content: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        HapSecim<int>(
          secenekler: const [15, 30, 45, 60],
          yazi: sureYazi,
          secili: _dakika,
          secince: (d) => setState(() => _dakika = d),
        ),
        TextField(
          key: const Key('sebep'),
          controller: _sebep,
          maxLength: 100,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(hintText: 'Neden? (istersen)'),
        ),
      ],
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.of(context).pop(),
        child: const Text('Vazgeç'),
      ),
      TextButton(
        onPressed: () =>
            Navigator.of(context).pop((_dakika, _sebep.text.trim())),
        child: const Text('İste'),
      ),
    ],
  );
}
