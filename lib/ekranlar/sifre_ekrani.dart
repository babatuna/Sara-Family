import 'package:material_ui/material_ui.dart';

import '../api.dart';
import '../bilesenler.dart';
import '../tema.dart';
import 'gecis.dart';
import 'giris_ekrani.dart';

/// Şifremi unuttum: önce e-postaya kod istenir, sonra kodla yeni şifre konur.
class SifreEkrani extends StatefulWidget {
  const SifreEkrani({super.key, required this.api, this.eposta = ''});

  final Api api;
  final String eposta;

  @override
  State<SifreEkrani> createState() => _SifreEkraniState();
}

class _SifreEkraniState extends State<SifreEkrani> {
  late final _eposta = TextEditingController(text: widget.eposta);
  final _kod = TextEditingController();
  final _sifre = TextEditingController();
  String? _epostaHatasi;
  String? _kodHatasi;
  String? _sifreHatasi;

  /// Kodun gönderildiği adres. Null ise henüz kod istenmemiştir.
  String? _gonderilen;
  bool _bekliyor = false;

  @override
  void dispose() {
    _eposta.dispose();
    _kod.dispose();
    _sifre.dispose();
    super.dispose();
  }

  Future<void> _yap(Future<void> Function() islem) async {
    if (_bekliyor) return;
    FocusScope.of(context).unfocus();
    setState(() => _bekliyor = true);
    try {
      await islem();
    } on ApiHatasi catch (h) {
      if (!mounted) return;
      if (h.kod == 'iki_adim') return ikiAdimAc(context, widget.api, h);
      setState(() {
        switch (h.kod) {
          case 'eposta_gecersiz' when _gonderilen == null:
            _epostaHatasi = h.mesaj;
          case 'kod_gecersiz':
            _kodHatasi = h.mesaj;
          case 'sifre_kisa' || 'sifre_uzun' || 'sifre_zayif':
            _sifreHatasi = h.mesaj;
          default:
            bilgiGoster(context, h.mesaj);
        }
      });
    } finally {
      if (mounted) setState(() => _bekliyor = false);
    }
  }

  Future<void> _kodIste() async {
    final yeniden = _gonderilen != null;
    final eposta = _gonderilen ?? _eposta.text.trim();
    setState(() => _epostaHatasi = epostaDenetle(eposta));
    if (_epostaHatasi != null) return;
    await _yap(() async {
      await widget.api.sifreUnuttum(eposta);
      if (!mounted) return;
      setState(() {
        _gonderilen = eposta;
        _kodHatasi = null;
        _kod.clear();
      });
      if (yeniden) bilgiGoster(context, 'Yeni kod gönderildi.');
    });
  }

  Future<void> _yenile() async {
    setState(() {
      _kodHatasi = RegExp(r'^\d{6}$').hasMatch(_kod.text.trim())
          ? null
          : '6 haneli kodu gir.';
      _sifreHatasi = sifreDenetle(_sifre.text);
    });
    if (_kodHatasi != null || _sifreHatasi != null) return;
    await _yap(() async {
      final k = await widget.api.sifreYenile(
        _gonderilen!,
        _kod.text.trim(),
        _sifre.text,
      );
      if (!mounted) return;
      ekranaGec(context, siradakiEkran(widget.api, k, yeni: true));
    });
  }

  @override
  Widget build(BuildContext context) {
    final gonderilen = _gonderilen;
    return SaraSayfasi(
      ust: 230 / 844,
      geri: true,
      children: [
        Text(
          'şifreni\nyenile.',
          textAlign: TextAlign.center,
          style: Yazilar.baslik,
        ),
        const SizedBox(height: 10),
        Text(
          gonderilen == null
              ? 'Hesabının e-posta adresine 6 haneli bir kod göndereceğiz.'
              : '$gonderilen ile kayıtlı bir hesap varsa kodu gönderdik. '
                    'Gelmediyse spam klasörüne de bak.',
          textAlign: TextAlign.center,
          style: Yazilar.metin,
        ),
        const SizedBox(height: 14),
        if (gonderilen == null) ...[
          HapAlan(
            key: const Key('sifirlaEposta'),
            denetleyici: _eposta,
            etiket: 'E-Posta',
            hata: _epostaHatasi,
            klavye: TextInputType.emailAddress,
            eylem: TextInputAction.done,
            otomatikDoldurma: const [AutofillHints.email],
            bitince: (_) => _kodIste(),
          ),
          const SizedBox(height: 15),
          HapDugme(yazi: 'Kod Gönder', onPressed: _bekliyor ? null : _kodIste),
        ] else ...[
          HapAlan(
            key: const Key('sifirlaKod'),
            denetleyici: _kod,
            etiket: 'Kod',
            hata: _kodHatasi,
            klavye: TextInputType.number,
            eylem: TextInputAction.next,
            otomatikDoldurma: const [AutofillHints.oneTimeCode],
          ),
          const SizedBox(height: 8),
          SifreAlani(
            key: const Key('yeniSifre'),
            denetleyici: _sifre,
            etiket: 'Yeni Şifre',
            hata: _sifreHatasi,
            yeni: true,
            bitince: (_) => _yenile(),
          ),
          const SizedBox(height: 15),
          HapDugme(
            yazi: 'Şifreyi Yenile',
            onPressed: _bekliyor ? null : _yenile,
          ),
          const SizedBox(height: 6),
          YaziDugme(
            yazi: 'Kodu yeniden gönder',
            onPressed: _bekliyor ? null : _kodIste,
          ),
        ],
      ],
    );
  }
}
