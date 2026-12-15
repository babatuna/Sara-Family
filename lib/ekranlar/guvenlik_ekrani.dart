import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../api.dart';
import '../bilesenler.dart';
import '../guvenlik.dart';
import '../koruma.dart';
import '../paylas.dart';
import '../tema.dart';
import '../titresim.dart';
import 'ana_kabuk.dart';
import 'sifre_ekrani.dart';

/// Şifre, doğrulama uygulaması, Google ve açık oturumlar.
class GuvenlikEkrani extends StatefulWidget {
  const GuvenlikEkrani({super.key, required this.api, required this.ben});

  final Api api;
  final Kullanici ben;

  @override
  State<GuvenlikEkrani> createState() => _GuvenlikEkraniState();
}

class _GuvenlikEkraniState extends State<GuvenlikEkrani> with IslemYapan {
  late Kullanici _ben = widget.ben;
  List<Oturum>? _oturumlar;

  @override
  void initState() {
    super.initState();
    _yenile();
  }

  Future<void> _yenile() async {
    try {
      final o = await widget.api.oturumlar();
      final k = await widget.api.oturum();
      if (!mounted) return;
      setState(() {
        _oturumlar = o;
        _ben = k ?? _ben;
      });
    } on ApiHatasi catch (h) {
      if (mounted) bilgiGoster(context, h.mesaj);
    }
  }

  void _sifre() => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => SifreEkrani(api: widget.api, eposta: _ben.eposta),
    ),
  );

  Future<void> _ikiAdim() async {
    if (!_ben.sifreli) {
      bilgiGoster(context, 'Önce hesabına bir şifre belirle.');
      return;
    }
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => _ben.ikiAdim
            ? IkiAdimKapatEkrani(api: widget.api)
            : IkiAdimEkrani(api: widget.api),
      ),
    );
    if (mounted) await _yenile();
  }

  Future<void> _kapat([Oturum? o]) async {
    final onay = await onayIste(
      context,
      baslik: o == null
          ? 'Öteki telefonlardan çıkılsın mı?'
          : 'Bu oturum kapatılsın mı?',
      metin: o == null
          ? 'Bu telefon dışında açık olan bütün oturumların kapanır.'
          : '${o.cihaz ?? 'O telefon'} bir daha giriş yapmadan hesabını '
                'kullanamaz.',
      dugme: 'Kapat',
    );
    if (!onay || !mounted) return;
    await yap(() async {
      final l = await widget.api.oturumKapat(o?.id);
      if (mounted) setState(() => _oturumlar = l);
      Titresim.basari.cal();
    });
  }

  @override
  Widget build(BuildContext context) {
    final oturumlar = _oturumlar;
    return SaraSayfasi(
      geri: true,
      children: [
        SayfaBasligi(baslik: 'güvenlik.', alt: _ben.eposta),
        KartGrubu(
          children: [
            KartSatiri(
              simge: Icons.password,
              baslik: _ben.sifreli ? 'Şifremi yenile' : 'Şifre belirle',
              alt: 'E-postana gelen kodla',
              onTap: _sifre,
            ),
            KartSatiri(
              simge: Icons.verified_user_outlined,
              baslik: 'Doğrulama uygulaması',
              alt: _ben.ikiAdim
                  ? 'Açık, girişte kod da sorulur'
                  : 'Kapalı. Şifreni bilen biri bile giremesin diye aç.',
              onTap: _ikiAdim,
            ),
            KartSatiri(
              simge: Icons.link,
              baslik: 'Google hesabı',
              alt: _ben.google
                  ? 'Bağlı, Google ile girebilirsin'
                  : 'Giriş ekranında "Google ile devam et"e basınca bağlanır',
            ),
          ],
        ),
        const BolumBasligi('Açık oturumlar'),
        if (oturumlar == null)
          LinearProgressIndicator(color: Renkler.ana)
        else ...[
          KartGrubu(
            children: [
              for (final o in oturumlar)
                KartSatiri(
                  simge: Icons.smartphone,
                  baslik: o.cihaz ?? 'Bilinmeyen telefon',
                  alt: o.bu
                      ? 'Bu telefon'
                      : 'Son kullanım ${onceYazi(o.zaman)}',
                  sag: o.bu || _ben.cocuk
                      ? null
                      : TextButton(
                          onPressed: bekliyor ? null : () => _kapat(o),
                          child: const Text('Kapat'),
                        ),
                ),
            ],
          ),
          if (oturumlar.length > 1 && !_ben.cocuk)
            Center(
              child: YaziDugme(
                yazi: 'Öteki telefonların hepsinden çık',
                onPressed: bekliyor ? null : _kapat,
              ),
            ),
        ],
        const SizedBox(height: 8),
        Text(
          'Hesabına yeni bir yerden girilince ve bu ayarlar değişince e-posta '
          'göndeririz.',
          style: Yazilar.kartAlt,
        ),
      ],
    );
  }
}

/// Doğrulama uygulamasını açar: şifre, anahtar, ilk kod, kurtarma kodları.
class IkiAdimEkrani extends StatefulWidget {
  const IkiAdimEkrani({super.key, required this.api});

  final Api api;

  @override
  State<IkiAdimEkrani> createState() => _IkiAdimEkraniState();
}

class _IkiAdimEkraniState extends State<IkiAdimEkrani> {
  final _alan = TextEditingController();
  ({String gizli, String adres})? _kurulum;
  List<String>? _kurtarma;
  String? _hata;
  bool _bekliyor = false;

  @override
  void dispose() {
    _alan.dispose();
    super.dispose();
  }

  Future<void> _ilerle() async {
    if (_bekliyor) return;
    setState(() {
      _bekliyor = true;
      _hata = null;
    });
    try {
      final yazi = _alan.text.trim();
      if (_kurulum == null) {
        if (_alan.text.isEmpty) {
          throw const ApiHatasi('sifre', 'Şifreni gir.');
        }
        _kurulum = await widget.api.ikiAdimKur(_alan.text);
      } else {
        if (!RegExp(r'^\d{6}$').hasMatch(yazi)) {
          throw const ApiHatasi('kod', '6 haneli kodu gir.');
        }
        _kurtarma = await widget.api.ikiAdimAc(yazi);
        Titresim.kutlama.cal();
      }
      _alan.clear();
    } on ApiHatasi catch (h) {
      _hata = h.mesaj;
      Titresim.hata.cal();
    } finally {
      if (mounted) setState(() => _bekliyor = false);
    }
  }

  Future<void> _kopyala(String yazi, String bilgi) async {
    await Clipboard.setData(ClipboardData(text: yazi));
    if (mounted) bilgiGoster(context, bilgi);
  }

  Future<void> _uygulamayiAc() async {
    if (await Guvenlik.ac(_kurulum!.adres) || !mounted) return;
    bilgiGoster(
      context,
      'Doğrulama uygulaması bulunamadı. Google Authenticator gibi bir uygulama '
      'kur veya anahtarı elle yaz.',
    );
  }

  List<Widget> _sifreAdimi() => [
    Text(
      'Google Authenticator, Microsoft Authenticator veya benzeri bir '
      'uygulama her 30 saniyede yeni bir kod üretir. Açınca girişte şifrenle '
      'birlikte bu kod da sorulur.',
      textAlign: TextAlign.center,
      style: Yazilar.metin,
    ),
    const SizedBox(height: 14),
    SifreAlani(
      key: const Key('ikiAdimSifre'),
      denetleyici: _alan,
      etiket: 'Şifren',
      hata: _hata,
      bitince: (_) => _ilerle(),
    ),
    const SizedBox(height: 15),
    HapDugme(yazi: 'Başla', onPressed: _bekliyor ? null : _ilerle),
  ];

  /// Elle yazması kolay olsun diye dörderli bölünmüş anahtar.
  static String _bol(String s) =>
      RegExp('.{1,4}').allMatches(s).map((m) => m[0]).join(' ');

  List<Widget> _kodAdimi(({String gizli, String adres}) k) => [
    Text(
      'Anahtarı doğrulama uygulamana ekle, sonra orada gördüğün kodu yaz.',
      textAlign: TextAlign.center,
      style: Yazilar.metin,
    ),
    const SizedBox(height: 14),
    HapDugme(yazi: 'Uygulamada Aç', onPressed: _uygulamayiAc),
    const SizedBox(height: 14),
    Kutu(
      onTap: () => _kopyala(k.gizli, 'Anahtar kopyalandı.'),
      child: Column(
        children: [
          Text('Elle eklemek için anahtar', style: Yazilar.kartAlt),
          const SizedBox(height: 6),
          Text(
            _bol(k.gizli),
            textAlign: TextAlign.center,
            style: Yazilar.metinKalin,
          ),
          const SizedBox(height: 6),
          Text('Kopyalamak için dokun', style: Yazilar.etiket),
        ],
      ),
    ),
    HapAlan(
      key: const Key('ikiAdimKod'),
      denetleyici: _alan,
      etiket: 'Uygulamadaki Kod',
      hata: _hata,
      klavye: TextInputType.number,
      eylem: TextInputAction.done,
      bitince: (_) => _ilerle(),
    ),
    const SizedBox(height: 15),
    HapDugme(yazi: 'Aç', onPressed: _bekliyor ? null : _ilerle),
  ];

  List<Widget> _bitti(List<String> kodlar) => [
    Text(
      'Telefonunu kaybedersen hesabına bu kurtarma kodlarıyla girersin. Her '
      'biri bir kez geçer. Bir daha gösterilmez, şimdi güvenli bir yere sakla.',
      textAlign: TextAlign.center,
      style: Yazilar.metinKalin,
    ),
    const SizedBox(height: 14),
    Kutu(
      child: Wrap(
        alignment: WrapAlignment.center,
        spacing: 22,
        runSpacing: 10,
        children: [for (final k in kodlar) Text(k, style: Yazilar.metinKalin)],
      ),
    ),
    const SizedBox(height: 6),
    HapDugme(
      yazi: 'Kodları Sakla',
      onPressed: () async {
        final yazi = 'Sara Family kurtarma kodlarım:\n${kodlar.join('\n')}';
        try {
          await metinPaylas(yazi);
        } on Exception {
          await _kopyala(yazi, 'Kodlar kopyalandı.');
        }
      },
    ),
    YaziDugme(
      yazi: 'Kodları kopyala',
      onPressed: () => _kopyala(kodlar.join('\n'), 'Kodlar kopyalandı.'),
    ),
    YaziDugme(
      yazi: 'Sakladım, bitir',
      onPressed: () => Navigator.of(context).pop(),
    ),
  ];

  @override
  Widget build(BuildContext context) => SaraSayfasi(
    ust: 120 / 844,
    geri: true,
    children: [
      Text(
        _kurtarma != null ? 'artık daha\ngüvendesin.' : 'iki adımla\nkoru.',
        textAlign: TextAlign.center,
        style: Yazilar.baslik,
      ),
      const SizedBox(height: 12),
      ...switch ((_kurulum, _kurtarma)) {
        (_, final kodlar?) => _bitti(kodlar),
        (final k?, _) => _kodAdimi(k),
        _ => _sifreAdimi(),
      },
    ],
  );
}

class IkiAdimKapatEkrani extends StatefulWidget {
  const IkiAdimKapatEkrani({super.key, required this.api});

  final Api api;

  @override
  State<IkiAdimKapatEkrani> createState() => _IkiAdimKapatEkraniState();
}

class _IkiAdimKapatEkraniState extends State<IkiAdimKapatEkrani>
    with IslemYapan {
  final _kod = TextEditingController();

  @override
  void dispose() {
    _kod.dispose();
    super.dispose();
  }

  Future<void> _kapat() async {
    final oldu = await yap(() => widget.api.ikiAdimKapat(_kod.text.trim()));
    if (!oldu || !mounted) return;
    bilgiGoster(context, 'Doğrulama uygulaması kapatıldı.');
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) => SaraSayfasi(
    ust: 200 / 844,
    geri: true,
    children: [
      Text(
        'kapatılsın\nmı?',
        textAlign: TextAlign.center,
        style: Yazilar.baslik,
      ),
      const SizedBox(height: 12),
      Text(
        'Kapatınca hesabına yalnızca şifreyle girilir. Onaylamak için '
        'uygulamadaki kodu veya bir kurtarma kodunu yaz.',
        textAlign: TextAlign.center,
        style: Yazilar.metin,
      ),
      const SizedBox(height: 14),
      HapAlan(
        key: const Key('ikiAdimKapatKod'),
        denetleyici: _kod,
        etiket: 'Kod',
        buyukHarf: TextCapitalization.characters,
        eylem: TextInputAction.done,
        bitince: (_) => _kapat(),
      ),
      const SizedBox(height: 15),
      HapDugme(yazi: 'Doğrulamayı Kapat', onPressed: bekliyor ? null : _kapat),
    ],
  );
}
