import 'package:material_ui/material_ui.dart';

import '../aile_durumu.dart';
import '../api.dart';
import '../bilesenler.dart';
import '../connect.dart';
import '../efekt.dart';
import '../koruma.dart';
import '../tema.dart';
import '../titresim.dart';
import 'ana_kabuk.dart';

/// Sara Connect: yakındaki aile üyeleri, dosya gönderme ve yeni telefon ekleme.
class ConnectEkrani extends StatefulWidget {
  const ConnectEkrani({super.key, required this.durum});

  final AileDurumu durum;

  @override
  State<ConnectEkrani> createState() => _ConnectEkraniState();
}

class _ConnectEkraniState extends State<ConnectEkrani> with IslemYapan {
  final _c = Connect.tek;
  AileDurumu get _d => widget.durum;

  @override
  void initState() {
    super.initState();
    _izleyici = ConnectHissi(_c.value);
    _c.addListener(_hisset);
    _c.oku();
  }

  @override
  void dispose() {
    _c.removeListener(_hisset);
    super.dispose();
  }

  late final ConnectHissi _izleyici;

  void _hisset() {
    if (mounted) _izleyici.degisti(context, _c.value);
  }

  Future<void> _ac() async {
    await _c.ac(true);
    await _c.iste();
  }

  /// Kodlar aynıysa seçilen rol için davet oluşturup öteki telefona yollar.
  Future<void> _davet(String rol) => yap(() async {
    final davet = await _d.api.davetOlustur(rol);
    await _c.davetYolla(davet.kod);
  });

  String _ad(int? id) => _d.adi(id);

  List<Widget> _eslesme(ConnectOturumu o) => switch (o.asama) {
    'kod' => [
      const YanYana(bagli: true),
      const SizedBox(height: 12),
      Text(
        'Yeni telefonda da bu kod yazıyor mu?',
        textAlign: TextAlign.center,
        style: Yazilar.metinKalin,
      ),
      const SizedBox(height: 8),
      KodYazisi(kod: o.kod!),
      const SizedBox(height: 8),
      if (bekliyor)
        const CircularProgressIndicator()
      else ...[
        Text(
          'Kod aynıysa kimi eklediğini seç. Çocuk eklemek için onun velisi '
          'olmalı veya velisinden izin almalısın.',
          textAlign: TextAlign.center,
          style: Yazilar.metin,
        ),
        const SizedBox(height: 10),
        HapDugme(yazi: 'Çocuk', onPressed: () => _davet('cocuk')),
        const SizedBox(height: 10),
        HapDugme(yazi: 'Yetişkin', onPressed: () => _davet('yetiskin')),
        YaziDugme(yazi: 'Kod farklı, vazgeç', onPressed: _c.iptal),
      ],
    ],
    'bitti' => [
      const YanYana(bagli: true),
      const SizedBox(height: 12),
      Text(
        'Davet öteki telefona ulaştı. Orada "Aileye Katıl"a basılınca ailene '
        'eklenecek.',
        textAlign: TextAlign.center,
        style: Yazilar.metinKalin,
      ),
      const SizedBox(height: 10),
      HapDugme(yazi: 'Tamam', onPressed: _c.iptal),
    ],
    _ => [
      const YanYana(bagli: true),
      const SizedBox(height: 12),
      ..._bekle('Yeni telefona bağlanılıyor…'),
    ],
  };

  List<Widget> _bekle(String yazi) => [
    Text(yazi, textAlign: TextAlign.center, style: Yazilar.metinKalin),
    const SizedBox(height: 12),
    LinearProgressIndicator(color: Renkler.ana),
    YaziDugme(yazi: 'Vazgeç', onPressed: _c.iptal),
  ];

  List<Widget> _oturum(ConnectOturumu o) {
    if (o.asama == 'hata') {
      return [
        Text(
          o.hata ?? 'Bağlantı koptu.',
          textAlign: TextAlign.center,
          style: Yazilar.metinKalin.copyWith(color: Renkler.hata),
        ),
        const SizedBox(height: 10),
        HapDugme(yazi: 'Tamam', onPressed: _c.iptal),
      ];
    }
    if (o.eslesme) return _eslesme(o);
    final al = o.tur == 'al';
    final ad = _ad(o.uye);
    return switch (o.asama) {
      'soru' => [
        Text(
          '$ad sana dosya gönderiyor: ${o.dosya} (${boyutYazi(o.boyut)})',
          textAlign: TextAlign.center,
          style: Yazilar.metinKalin,
        ),
        const SizedBox(height: 10),
        HapDugme(yazi: 'Kabul Et', onPressed: () => _c.dosyaYanitla(true)),
        YaziDugme(yazi: 'Reddet', onPressed: () => _c.dosyaYanitla(false)),
      ],
      'bekliyor' => _bekle('$ad dosyayı kabul etsin diye bekliyoruz…'),
      'aktariliyor' => [
        Text(
          '${al ? 'Alınıyor' : 'Gönderiliyor'}: ${o.dosya}',
          textAlign: TextAlign.center,
          style: Yazilar.metinKalin,
        ),
        const SizedBox(height: 10),
        LinearProgressIndicator(
          value: o.boyut == 0 ? null : o.gecen / o.boyut,
          minHeight: 12,
          color: Renkler.ana,
          backgroundColor: Renkler.alan,
        ),
        const SizedBox(height: 6),
        Text(
          '${boyutYazi(o.gecen)} / ${boyutYazi(o.boyut)}',
          style: Yazilar.metin,
        ),
        YaziDugme(yazi: 'Durdur', onPressed: _c.iptal),
      ],
      'bitti' => [
        Text(
          al
              ? '${o.dosya} geldi. İndirilenler içindeki Sara Family '
                    'klasöründe.'
              : '${o.dosya}, $ad telefonuna gönderildi.',
          textAlign: TextAlign.center,
          style: Yazilar.metinKalin,
        ),
        const SizedBox(height: 10),
        HapDugme(yazi: 'Tamam', onPressed: _c.iptal),
      ],
      _ => _bekle('$ad telefonuna bağlanılıyor…'),
    };
  }

  List<Widget> _kurulum(ConnectDurumu? d) {
    if (d == null || !d.destek) {
      return [
        Text(
          'Sara Connect bu telefonda çalışmıyor. Android 10 veya üstü ve '
          'Bluetooth gerekir. Aileye eklemek için aile kodunu kullanabilirsin.',
          textAlign: TextAlign.center,
          style: Yazilar.metin,
        ),
      ];
    }
    return [
      const YanYana(),
      const SizedBox(height: 10),
      Text(
        'Yakındaki ailenle internet olmadan dosya paylaş, yeni telefonları '
        'kod yazmadan ailene ekle.',
        textAlign: TextAlign.center,
        style: Yazilar.metin,
      ),
      const SizedBox(height: 14),
      HapDugme(
        yazi: !d.acik || !d.izin ? 'Sara Connect\'i Aç' : 'Bluetooth\'u Aç',
        onPressed: _ac,
      ),
      if (!d.izin) ...[
        const SizedBox(height: 10),
        Text(
          'Telefon "yakındaki cihazlar" iznini soracak. Sormazsa uygulama '
          'bilgisinden izni açabilirsin.',
          textAlign: TextAlign.center,
          style: Yazilar.metin,
        ),
        YaziDugme(
          yazi: 'Uygulama bilgisini aç',
          onPressed: Koruma.uygulamaBilgisi,
        ),
      ],
    ];
  }

  List<Widget> _yakindakiler(ConnectDurumu d) {
    final uyeler = [
      for (final u in _d.aile?.uyeler ?? const <Kullanici>[])
        if (d.yakin.containsKey(u.id)) u,
    ];
    return [
      if (_d.ben.yetiskin)
        for (final y in d.yeniler)
          Kutu(
            kenar: Renkler.ana,
            ic: EdgeInsets.zero,
            child: KartSatiri(
              simge: Icons.phonelink_setup,
              baslik: 'Yeni telefon',
              sag: Text('Aileme ekle', style: Yazilar.etiket),
              onTap: () => _c.ekle(y),
            ),
          ),
      for (final u in uyeler)
        Kutu(
          ic: EdgeInsets.zero,
          child: KartSatiri(
            bas: Avatar(ad: u.gorunenAd, no: u.id),
            baslik: u.gorunenAd,
            alt: d.yakin[u.id]! ? 'yan yanasınız!' : 'yakınında',
            sag: Text('Dosya gönder', style: Yazilar.etiket),
            onTap: () => _c.dosyaSec(u.id),
          ),
        ),
      if (uyeler.isEmpty && d.yeniler.isEmpty) ...[
        Radar(
          child: Avatar(ad: _d.kendim.gorunenAd, no: _d.kendim.id, boy: 58),
        ),
        const SizedBox(height: 12),
        Text(
          'Yakındaki telefonlar aranıyor. Ailendekilerin telefonunda da Sara '
          'Connect açık olmalı.',
          textAlign: TextAlign.center,
          style: Yazilar.metin,
        ),
      ],
      const SizedBox(height: 10),
      if (d.konumEksik)
        Padding(
          padding: EdgeInsets.only(bottom: 10),
          child: Text(
            'Bu Android sürümünde arama için telefonun konum servisi de açık '
            'olmalı.',
            textAlign: TextAlign.center,
            style: Yazilar.metin,
          ),
        ),
      if (d.yayinSorunu)
        Padding(
          padding: EdgeInsets.only(bottom: 10),
          child: Text(
            'Bu telefon ötekilere görünemiyor. Bluetooth\'u kapatıp açmayı '
            'dene.',
            textAlign: TextAlign.center,
            style: Yazilar.metin,
          ),
        ),
      if (_d.ben.yetiskin)
        Kutu(
          ic: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: Column(
            children: [
              Text(
                'Yeni telefon nasıl eklenir?',
                textAlign: TextAlign.center,
                style: Yazilar.bolum,
              ),
              const SizedBox(height: 4),
              const FittedBox(child: YanYana()),
              const SizedBox(height: 10),
              const Adimlar([
                'Yeni telefona Sara Family\'yi kur ve hesap aç.',
                'Orada "Yakındaki Telefonla Katıl"a bas.',
                'İki telefonu yan yana koy, gelen soruya "Evet" de.',
                'İki ekranda aynı kod yazıyorsa onayla.',
              ]),
            ],
          ),
        ),
      YaziDugme(yazi: 'Sara Connect\'i kapat', onPressed: () => _c.ac(false)),
    ];
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([_c, _d]),
    builder: (context, _) {
      final d = _c.value;
      return SaraSayfasi(
        ust: 100 / 844,
        geri: true,
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text('sara connect.', style: Yazilar.baslik),
          ),
          const SizedBox(height: 14),
          if (d?.oturum != null)
            ..._oturum(d!.oturum!)
          else if (d == null || !d.calisiyor)
            ..._kurulum(d)
          else
            ..._yakindakiler(d),
        ],
      );
    },
  );
}

/// Sara Connect'te olanları titreşim ve konfetiyle hissettirir.
class ConnectHissi {
  ConnectHissi(ConnectDurumu? d)
    : _asama = d?.oturum?.asama,
      _yanYana = _yakinlar(d);

  String? _asama;
  Set<int> _yanYana;

  static Set<int> _yakinlar(ConnectDurumu? d) => {
    for (final y in d?.yakin.entries ?? const <MapEntry<int, bool>>[])
      if (y.value) y.key,
  };

  void degisti(BuildContext context, ConnectDurumu? d) {
    final asama = d?.oturum?.asama;
    final yakinlar = _yakinlar(d);
    if (asama != _asama) {
      switch (asama) {
        case 'kod':
          Titresim.bulusma.cal();
        // Yeni telefon daha "Aileye Katıl"a basmadı.
        case 'soru':
        case 'bitti' when d?.oturum?.tur == 'katil':
          Titresim.basari.cal();
        case 'bitti':
          kutla(context);
        case 'hata':
          Titresim.hata.cal();
      }
    } else if (yakinlar.difference(_yanYana).isNotEmpty) {
      Titresim.bulusma.cal();
    }
    _asama = asama;
    _yanYana = yakinlar;
  }
}

/// Karşılaştırılan dört haneli kod.
class KodYazisi extends StatelessWidget {
  const KodYazisi({super.key, required this.kod});

  final String kod;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.symmetric(vertical: 16),
    decoration: BoxDecoration(
      color: Renkler.alan,
      borderRadius: BorderRadius.circular(29),
      border: Border.all(color: Renkler.alanKenari),
    ),
    child: Text(
      kod,
      textAlign: TextAlign.center,
      semanticsLabel: kod.split('').join(' '),
      style: Yazilar.baslik.copyWith(letterSpacing: 8),
    ),
  );
}
