import 'package:material_ui/material_ui.dart';

import '../api.dart';
import '../bilesenler.dart';
import '../google_dugmesi.dart';
import '../guvenlik.dart';
import '../tema.dart';
import '../titresim.dart';
import 'gecis.dart';
import 'kod_ekrani.dart';
import 'sifre_ekrani.dart';
import 'yasal_ekrani.dart';

final _epostaBicimi = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');

String? epostaDenetle(String eposta) =>
    _epostaBicimi.hasMatch(eposta) ? null : 'Geçerli bir e-posta adresi gir.';

String? sifreDenetle(String sifre) =>
    sifre.length >= 8 ? null : 'Şifre en az 8 karakter olmalı.';

/// Giriş ve kayıt aynı formdadır. Giriş olmazsa sunucu hesabın olup olmadığını
/// söylemez; kullanıcı isterse aynı bilgilerle yeni hesap açar.
class GirisEkrani extends StatefulWidget {
  const GirisEkrani({super.key, required this.api});

  final Api api;

  @override
  State<GirisEkrani> createState() => _GirisEkraniState();
}

class _GirisEkraniState extends State<GirisEkrani> {
  final _eposta = TextEditingController();
  final _sifre = TextEditingController();
  String? _epostaHatasi;
  String? _sifreHatasi;
  bool _bekliyor = false;
  late final AppLifecycleListener _dinleyici;

  @override
  void initState() {
    super.initState();
    // Google girişi tarayıcıda yapılır, dönünce buradan sürer.
    _dinleyici = AppLifecycleListener(onResume: _googleDondu);
    WidgetsBinding.instance.addPostFrameCallback((_) => _googleDondu());
  }

  @override
  void dispose() {
    _dinleyici.dispose();
    _eposta.dispose();
    _sifre.dispose();
    super.dispose();
  }

  Future<void> _devamEt() async {
    if (_bekliyor) return;
    setState(() {
      _epostaHatasi = epostaDenetle(_eposta.text.trim());
      _sifreHatasi = sifreDenetle(_sifre.text);
    });
    if (_epostaHatasi != null || _sifreHatasi != null) return;
    FocusScope.of(context).unfocus();
    final eposta = _eposta.text.trim();
    final sifre = _sifre.text;

    await _yap(() async {
      try {
        _girildi(await widget.api.giris(eposta, sifre));
      } on ApiHatasi catch (h) {
        if (h.kod != 'sifre_yanlis' || !mounted) rethrow;
        Titresim.hata.cal();
        final yeni = await onayIste(
          context,
          baslik: 'Giriş yapılamadı',
          metin:
              'E-posta veya şifre yanlış. Hesabın yoksa yazdığın bilgilerle '
              'yeni bir hesap açabilirsin.',
          vazgec: 'Yeniden Dene',
          dugme: 'Yeni Hesap Aç',
        );
        if (!yeni) rethrow;
        if (!await _hesapAcilsinMi(eposta)) return;
        await widget.api.kayitKodu(eposta, sifre);
        if (!mounted) return;
        await Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => KodEkrani.kayit(
              api: widget.api,
              eposta: eposta,
              onayla: (kod) => widget.api.kayit(
                eposta,
                sifre,
                YasalMetin.kosullarSurumu,
                kod,
              ),
              yeniden: () => widget.api.kayitKodu(eposta, sifre),
            ),
          ),
        );
      }
    });
  }

  void _girildi(Kullanici k) {
    if (!mounted) return;
    Titresim.basari.cal();
    ekranaGec(context, siradakiEkran(widget.api, k, yeni: true));
  }

  /// Aynı anda tek işlem yapar, hatayı ilgili alanda gösterir.
  Future<void> _yap(Future<void> Function() islem) async {
    if (_bekliyor) return;
    setState(() => _bekliyor = true);
    try {
      await islem();
    } on ApiHatasi catch (h) {
      if (!mounted) return;
      if (h.kod == 'iki_adim') return ikiAdimAc(context, widget.api, h);
      setState(() {
        switch (h.kod) {
          case 'sifre_yanlis' || 'sifre_kisa' || 'sifre_uzun' || 'sifre_zayif':
            _sifreHatasi = h.mesaj;
          case 'eposta_gecersiz' || 'eposta_kayitli':
            _epostaHatasi = h.mesaj;
          default:
            bilgiGoster(context, h.mesaj);
        }
      });
    } finally {
      if (mounted) setState(() => _bekliyor = false);
    }
  }

  Future<bool> _hesapAcilsinMi(String eposta) async {
    final cevap = await showDialog<bool>(
      context: context,
      builder: (_) => _KayitPenceresi(eposta: eposta),
    );
    return cevap ?? false;
  }

  void _sifremiUnuttum() => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => SifreEkrani(api: widget.api, eposta: _eposta.text.trim()),
    ),
  );

  Future<void> _googleIleDevamEt() => _yap(() async {
    final sinav = await Guvenlik.googleHazirla();
    if (sinav == null) {
      throw const ApiHatasi('google', 'Bu cihazda Google ile girilemiyor.');
    }
    final adres = await widget.api.googleBasla(sinav);
    if (!await Guvenlik.ac(adres)) {
      throw const ApiHatasi('google', 'Google girişi için tarayıcı açılamadı.');
    }
  });

  /// Tarayıcıdan dönüldüyse girişi tamamlar. Yeni hesapta koşulları, şifreli
  /// hesapta şifreyi sorar.
  Future<void> _googleDondu() async {
    if (_bekliyor || !mounted) return;
    final s = await Guvenlik.googleSonuc();
    if (s == null || !mounted) return;
    await _yap(() async {
      String? kosullar;
      String? sifre;
      try {
        while (true) {
          try {
            final k = await widget.api.googleBitir(
              s.kod,
              s.dogrulayici,
              kosullar: kosullar,
              sifre: sifre,
            );
            return _girildi(k);
          } on ApiHatasi catch (h) {
            if (!mounted) return;
            final eposta = '${h.veri['eposta'] ?? ''}';
            if (h.kod == 'hesap_yok' && kosullar == null) {
              if (!await _hesapAcilsinMi(eposta)) return;
              kosullar = YasalMetin.kosullarSurumu;
            } else if (h.kod == 'google_bagla' || h.kod == 'sifre_yanlis') {
              sifre = await _baglamaSifresi(h);
              if (sifre == null) return;
            } else {
              rethrow;
            }
            if (!mounted) return;
          }
        }
      } finally {
        await Guvenlik.googleTemizle();
      }
    });
  }

  Future<String?> _baglamaSifresi(ApiHatasi h) async {
    final alan = TextEditingController();
    final sifre = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        scrollable: true,
        title: const Text('Google hesabını bağla'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Bu e-postayla şifreli bir hesabın var. Bağlamak için bir kez '
              'Sara Family şifreni yaz.',
            ),
            const SizedBox(height: 16),
            SifreAlani(
              key: const Key('baglaSifre'),
              denetleyici: alan,
              etiket: 'Şifre',
              hata: h.kod == 'sifre_yanlis' ? h.mesaj : null,
              bitince: (y) => Navigator.of(context).pop(y),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Vazgeç'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(alan.text),
            child: const Text('Bağla'),
          ),
        ],
      ),
    );
    return (sifre ?? '').isEmpty ? null : sifre;
  }

  @override
  Widget build(BuildContext context) {
    return SaraSayfasi(
      ust: 277.5 / 844,
      children: [
        Text('merhaba,', style: Yazilar.selam),
        Text(
          'giriş yap ya\nda kayıt ol.',
          textAlign: TextAlign.center,
          style: Yazilar.baslik,
        ),
        const SizedBox(height: 3),
        AutofillGroup(
          child: Column(
            children: [
              HapAlan(
                key: const Key('eposta'),
                denetleyici: _eposta,
                etiket: 'E-Posta',
                hata: _epostaHatasi,
                klavye: TextInputType.emailAddress,
                eylem: TextInputAction.next,
                otomatikDoldurma: const [AutofillHints.email],
              ),
              const SizedBox(height: 8),
              SifreAlani(
                key: const Key('sifre'),
                denetleyici: _sifre,
                etiket: 'Şifre',
                hata: _sifreHatasi,
                bitince: (_) => _devamEt(),
              ),
            ],
          ),
        ),
        YaziDugme(yazi: 'Şifremi unuttum', onPressed: _sifremiUnuttum),
        const SizedBox(height: 4),
        HapDugme(yazi: 'Devam Et', onPressed: _bekliyor ? null : _devamEt),
        const SizedBox(height: 12),
        Text('ya da;', style: Yazilar.metin),
        const SizedBox(height: 12),
        GoogleDugmesi(onPressed: _bekliyor ? null : _googleIleDevamEt),
        const SizedBox(height: 12),
        Wrap(
          alignment: WrapAlignment.center,
          children: [
            for (final m in YasalMetin.values)
              YaziDugme(
                yazi: m.baslik,
                kucuk: true,
                onPressed: () => m.ac(context),
              ),
          ],
        ),
      ],
    );
  }
}

/// Doğrulama uygulaması açık hesapta kodu sorar.
void ikiAdimAc(BuildContext context, Api api, ApiHatasi h) =>
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => KodEkrani.ikiAdim(
          api: api,
          onayla: (kod) => api.girisKod('${h.veri['bilet']}', kod),
        ),
      ),
    );

/// Yeni hesap onayı. Koşullar kabul edilmeden hesap açılmaz; aydınlatma metni
/// yalnızca bilgilendirir, onay istenmez (KVKK ilke kararı 2026/347).
class _KayitPenceresi extends StatefulWidget {
  const _KayitPenceresi({required this.eposta});

  final String eposta;

  @override
  State<_KayitPenceresi> createState() => _KayitPenceresiState();
}

class _KayitPenceresiState extends State<_KayitPenceresi> {
  bool _kabul = false;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      scrollable: true,
      title: const Text('Yeni hesap açılsın mı?'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('${widget.eposta} için yeni bir Sara Family hesabı açılacak.'),
          const SizedBox(height: 12),
          CheckboxListTile(
            value: _kabul,
            onChanged: (v) => setState(() => _kabul = v ?? false),
            controlAffinity: ListTileControlAffinity.leading,
            contentPadding: EdgeInsets.zero,
            title: const Text(
              "Kullanım Koşulları'nı okudum ve kabul ediyorum. 18 yaşından "
              'küçüksem velimin izni var.',
              style: TextStyle(fontSize: 14),
            ),
          ),
          YaziDugme(
            yazi: "Kullanım Koşulları'nı oku",
            onPressed: () => YasalMetin.kosullar.ac(context),
          ),
          const Divider(height: 24),
          const Text(
            "Kişisel verilerini nasıl işlediğimizi Aydınlatma Metni'nde "
            'anlatıyoruz.',
            style: TextStyle(fontSize: 14),
          ),
          YaziDugme(
            yazi: "Aydınlatma Metni'ni oku",
            onPressed: () => YasalMetin.aydinlatma.ac(context),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Vazgeç'),
        ),
        TextButton(
          onPressed: _kabul ? () => Navigator.of(context).pop(true) : null,
          child: const Text('Hesap Aç'),
        ),
      ],
    );
  }
}
