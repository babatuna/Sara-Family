import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../api.dart';
import '../bilesenler.dart';
import '../ekran_suresi.dart';
import '../koruma.dart';
import '../tema.dart';
import 'gorev_sayfasi.dart';

/// Yetişkinin gördüğü çocuk sayfası: günlük süre, bugünkü kullanım, koruma
/// durumu ve aileden çıkarma.
class UyeEkrani extends StatefulWidget {
  const UyeEkrani({
    super.key,
    required this.api,
    required this.uye,
    this.yenilenmeSaati = 0,
  });

  final Api api;
  final Kullanici uye;
  final int yenilenmeSaati;

  @override
  State<UyeEkrani> createState() => _UyeEkraniState();
}

class _UyeEkraniState extends State<UyeEkrani> {
  static const _secenekler = <int?>[null, 0, 30, 60, 90, 120, 180, 240, 300];

  late Kullanici _uye = widget.uye;
  late String? _ad = widget.uye.ad;
  Sure get _sure => _uye.sure!;
  String get _gorunenAd => _ad ?? _uye.gorunenAd;
  bool _bekliyor = false;

  Future<void> _yap(Future<void> Function() islem) async {
    if (_bekliyor) return;
    setState(() => _bekliyor = true);
    try {
      await islem();
    } on ApiHatasi catch (h) {
      if (mounted) bilgiGoster(context, h.mesaj);
    } finally {
      if (mounted) setState(() => _bekliyor = false);
    }
  }

  Future<void> _sinirla(int? dakika) => _yap(() async {
    final aile = await widget.api.sureAyarla(widget.uye.id, dakika);
    if (!mounted) return;
    _guncelle(aile);
    bilgiGoster(
      context,
      'Kaydedildi. Çocuğun telefonuna birkaç dakika içinde ulaşır.',
    );
  });

  void _guncelle(Aile aile) {
    final uye = aile.uye(widget.uye.id);
    if (uye?.sure != null) setState(() => _uye = uye!);
  }

  Future<void> _ozelSure() async {
    final dakika = await showDialog<int>(
      context: context,
      builder: (_) => _OzelSurePenceresi(dakika: _sure.gunlukDakika ?? 60),
    );
    if (dakika != null && mounted) await _sinirla(dakika);
  }

  Future<void> _ekSure(int dakika) => _yap(() async {
    final aile = await widget.api.sureEkle(widget.uye.id, dakika);
    if (!mounted) return;
    _guncelle(aile);
    bilgiGoster(context, 'Bugün için $dakika dakika eklendi.');
  });

  Future<void> _adSor() async {
    final ad = await yaziIste(
      context,
      baslik: 'Çocuğun adı',
      baslangic: _ad ?? '',
    );
    if (ad == null || !mounted) return;
    await _yap(() async {
      await widget.api.adYaz(ad, uyeId: widget.uye.id);
      if (mounted) setState(() => _ad = ad);
    });
  }

  Future<void> _konumKapat() async {
    final onay = await onayIste(
      context,
      baslik: 'Konum paylaşımı kapatılsın mı?',
      metin:
          '$_gorunenAd haritada görünmez, son konumu silinir. Yeniden açmak '
          'için onun telefonu gerekir.',
      dugme: 'Kapat',
    );
    if (!onay || !mounted) return;
    await _yap(() async {
      final aile = await widget.api.konumPaylas(false, uyeId: widget.uye.id);
      if (mounted) _guncelle(aile);
    });
  }

  Future<void> _cikar() async {
    final onay = await onayIste(
      context,
      baslik: 'Aileden çıkarılsın mı?',
      metin:
          '$_gorunenAd aileden çıkar. Telefonundaki süre sınırı ve '
          'silme koruması kalkar.',
      dugme: 'Çıkar',
    );
    if (!onay || !mounted) return;
    await _yap(() async {
      await widget.api.uyeCikar(widget.uye.id);
      if (mounted) Navigator.of(context).pop();
    });
  }

  String get _korumaMetni {
    final son = _sure.sonBildirim;
    if (son == null) {
      return 'Çocuğun telefonu henüz bağlanmadı. Onun telefonunda Sara '
          'Family\'yi açıp izinleri verin.';
    }
    if (!_sure.koruma) {
      return 'Koruma eksik! Çocuğun telefonunda Sara Family\'yi açıp '
          'izinleri tamamlayın.';
    }
    final gecen = DateTime.now().difference(son);
    if (gecen.inHours >= 24) {
      return 'Telefondan ${gecen.inDays} gündür haber yok. Kapalı, '
          'internetsiz veya koruma durmuş olabilir.';
    }
    return gecen.inMinutes < 5
        ? 'Koruma açık.'
        : 'Koruma açık. Telefondan son haber ${sureYazi(gecen.inMinutes)} önce geldi.';
  }

  @override
  Widget build(BuildContext context) {
    final sinir = _sure.gunlukDakika;
    final ek = _sure.ekDakika;
    final ozel = sinir != null && !_secenekler.contains(sinir);
    return SaraSayfasi(
      geri: true,
      children: [
        SayfaBasligi(
          baslik: '$_gorunenAd.',
          alt: _uye.eposta,
          sag: Avatar(ad: _gorunenAd, no: _uye.id, boy: 52),
        ),
        Kutu(
          ic: const EdgeInsets.all(20),
          child: Column(
            children: [
              SureHalkasi(
                oran: sinir == null
                    ? 0
                    : _sure.bugunSinir == 0
                    ? 1
                    : _sure.bugunDakika / _sure.bugunSinir!,
                doldu: sinir != null && _sure.bugunDakika >= _sure.bugunSinir!,
                yazi: sureYazi(_sure.bugunDakika),
                alt: 'bugün',
              ),
              const SizedBox(height: 14),
              Text(
                sinir == null
                    ? 'Bugün: ${sureYazi(_sure.bugunDakika)}'
                    : 'Bugün: ${sureYazi(_sure.bugunDakika)} / '
                          '${sureYazi(_sure.bugunSinir!)}',
                textAlign: TextAlign.center,
                style: Yazilar.kart,
              ),
              const SizedBox(height: 6),
              Text(
                _korumaMetni,
                textAlign: TextAlign.center,
                style: Yazilar.kartAlt.copyWith(
                  color: _sure.koruma ? null : Renkler.hata,
                ),
              ),
            ],
          ),
        ),
        const BolumBasligi('Uygulama süreleri'),
        Kutu(
          child: uygulamaYokYazisi(_sure) == null
              ? UygulamaListesi(uygulamalar: _sure.uygulamalar!)
              : Text(uygulamaYokYazisi(_sure)!, style: Yazilar.kartAlt),
        ),
        const BolumBasligi('Günlük süre'),
        Kutu(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              HapSecim<int?>(
                // -1, kendi yazılan süredir.
                secenekler: const [..._secenekler, -1],
                yazi: (d) => switch (d) {
                  null => 'Sınırsız',
                  0 => 'Şimdi kilitle',
                  -1 => ozel ? 'Özel: ${sureYazi(sinir)}' : 'Özel…',
                  _ => sureYazi(d),
                },
                secili: ozel ? -1 : sinir,
                secince: _bekliyor
                    ? null
                    : (d) {
                        if (d == -1) {
                          _ozelSure();
                        } else if (d != sinir) {
                          _sinirla(d);
                        }
                      },
              ),
              const SizedBox(height: 10),
              Text(
                'Süre her gün saat ${saatYazi(widget.yenilenmeSaati)} olunca '
                'yenilenir. Dolunca telefon kilitlenir. Arama yapmak, 112 ve '
                'Sara Family açık kalır.',
                style: Yazilar.kartAlt,
              ),
            ],
          ),
        ),
        if (sinir != null) ...[
          const BolumBasligi('Yalnızca bugün için ek süre'),
          Kutu(
            child: Column(
              children: [
                if (ek > 0)
                  Text(
                    'Bugün ${sureYazi(ek)} ek süre verildi.',
                    style: Yazilar.kartAlt,
                  ),
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 6,
                  children: [
                    for (final d in const [10, 15, 30, 60])
                      FilledButton.tonal(
                        style: FilledButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                        ),
                        onPressed: _bekliyor ? null : () => _ekSure(d),
                        child: Text('+${sureYazi(d)}'),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
        const BolumBasligi('Hesap'),
        KartGrubu(
          children: [
            KartSatiri(
              simge: Icons.edit_outlined,
              baslik: 'Adını değiştir',
              onTap: _adSor,
            ),
            if (_uye.konumAcik)
              KartSatiri(
                simge: Icons.location_off_outlined,
                baslik: 'Konum paylaşımını kapat',
                onTap: _bekliyor ? null : _konumKapat,
              ),
            KartSatiri(
              simge: Icons.person_remove_outlined,
              baslik: 'Aileden çıkar',
              tehlike: true,
              onTap: _bekliyor ? null : _cikar,
            ),
          ],
        ),
      ],
    );
  }
}

/// Saat ve dakika yazarak günlük süre belirler.
class _OzelSurePenceresi extends StatefulWidget {
  const _OzelSurePenceresi({required this.dakika});

  final int dakika;

  @override
  State<_OzelSurePenceresi> createState() => _OzelSurePenceresiState();
}

class _OzelSurePenceresiState extends State<_OzelSurePenceresi> {
  late final _saat = TextEditingController(text: '${widget.dakika ~/ 60}');
  late final _dakika = TextEditingController(text: '${widget.dakika % 60}');
  String? _hata;

  @override
  void dispose() {
    _saat.dispose();
    _dakika.dispose();
    super.dispose();
  }

  void _tamam() {
    final sa = int.tryParse(_saat.text.isEmpty ? '0' : _saat.text);
    final dk = int.tryParse(_dakika.text.isEmpty ? '0' : _dakika.text);
    final toplam = (sa ?? 0) * 60 + (dk ?? 0);
    if (sa == null || dk == null || dk > 59 || toplam < 1 || toplam > 1440) {
      return setState(() => _hata = '1 dakika ile 24 saat arasında yaz.');
    }
    Navigator.of(context).pop(toplam);
  }

  Widget _alan(String ad, TextEditingController c) => Expanded(
    child: TextField(
      key: Key(ad),
      controller: c,
      keyboardType: TextInputType.number,
      textAlign: TextAlign.center,
      inputFormatters: [
        FilteringTextInputFormatter.digitsOnly,
        LengthLimitingTextInputFormatter(2),
      ],
      decoration: InputDecoration(labelText: ad),
    ),
  );

  @override
  Widget build(BuildContext context) => AlertDialog(
    scrollable: true,
    title: const Text('Günlük süre'),
    content: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            _alan('Saat', _saat),
            const SizedBox(width: 16),
            _alan('Dakika', _dakika),
          ],
        ),
        if (_hata != null)
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Text(
              _hata!,
              style: Yazilar.metin.copyWith(color: Renkler.hata),
            ),
          ),
      ],
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.of(context).pop(),
        child: const Text('Vazgeç'),
      ),
      TextButton(onPressed: _tamam, child: const Text('Kaydet')),
    ],
  );
}
