import 'package:material_ui/material_ui.dart';

import '../api.dart';
import '../bilesenler.dart';
import '../tema.dart';
import '../titresim.dart';
import 'gecis.dart';

/// Altı haneli kod ister: kayıtta e-postadaki, girişte doğrulama
/// uygulamasındaki.
class KodEkrani extends StatefulWidget {
  /// Yeni hesabın e-postasına gelen kod.
  const KodEkrani.kayit({
    super.key,
    required this.api,
    required String eposta,
    required this.onayla,
    required this.yeniden,
  }) : baslik = 'e-postana\nbak.',
       aciklama =
           '$eposta adresine 6 haneli bir kod gönderdik. Gelmediyse spam '
           'klasörüne de bak.',
       kurtarma = false;

  /// Girişin ikinci adımı.
  const KodEkrani.ikiAdim({super.key, required this.api, required this.onayla})
    : baslik = 'bir adım\nkaldı.',
      aciklama = 'Doğrulama uygulamandaki 6 haneli kodu yaz.',
      kurtarma = true,
      yeniden = null;

  final Api api;
  final String baslik;
  final String aciklama;
  final Future<Kullanici> Function(String kod) onayla;

  /// Yeni kod gönderir.
  final Future<void> Function()? yeniden;

  /// Altı hane yerine kurtarma kodu da yazılabilir mi?
  final bool kurtarma;

  @override
  State<KodEkrani> createState() => _KodEkraniState();
}

class _KodEkraniState extends State<KodEkrani> {
  final _kod = TextEditingController();
  String? _hata;
  bool _bekliyor = false;
  bool _kurtarma = false;

  @override
  void dispose() {
    _kod.dispose();
    super.dispose();
  }

  Future<void> _yap(Future<void> Function() islem) async {
    if (_bekliyor) return;
    setState(() {
      _bekliyor = true;
      _hata = null;
    });
    try {
      await islem();
    } on ApiHatasi catch (h) {
      if (!mounted) return;
      Titresim.hata.cal();
      if (h.kod == 'bilet_gecersiz') {
        bilgiGoster(context, h.mesaj);
        Navigator.of(context).pop();
        return;
      }
      setState(() => _hata = h.mesaj);
    } finally {
      if (mounted) setState(() => _bekliyor = false);
    }
  }

  Future<void> _onayla() => _yap(() async {
    final kod = _kod.text.trim();
    if (!_kurtarma && !RegExp(r'^\d{6}$').hasMatch(kod)) {
      throw const ApiHatasi('kod', '6 haneli kodu gir.');
    }
    final k = await widget.onayla(kod);
    if (!mounted) return;
    Titresim.basari.cal();
    ekranaGec(context, siradakiEkran(widget.api, k, yeni: true));
  });

  @override
  Widget build(BuildContext context) => SaraSayfasi(
    ust: 230 / 844,
    geri: true,
    children: [
      Text(widget.baslik, textAlign: TextAlign.center, style: Yazilar.baslik),
      const SizedBox(height: 10),
      Text(
        _kurtarma
            ? 'Doğrulama uygulamasını açarken sakladığın kurtarma kodlarından '
                  'birini yaz. Her kod bir kez geçer.'
            : widget.aciklama,
        textAlign: TextAlign.center,
        style: Yazilar.metin,
      ),
      const SizedBox(height: 14),
      HapAlan(
        key: const Key('kod'),
        denetleyici: _kod,
        etiket: _kurtarma ? 'Kurtarma Kodu' : 'Kod',
        hata: _hata,
        klavye: _kurtarma ? TextInputType.text : TextInputType.number,
        buyukHarf: _kurtarma
            ? TextCapitalization.characters
            : TextCapitalization.none,
        eylem: TextInputAction.done,
        otomatikDoldurma: const [AutofillHints.oneTimeCode],
        // Altıncı haneden sonra düğmeye basmak gerekmez.
        degisince: (y) {
          if (!_kurtarma && RegExp(r'^\d{6}$').hasMatch(y.trim())) _onayla();
        },
        bitince: (_) => _onayla(),
      ),
      const SizedBox(height: 15),
      HapDugme(yazi: 'Onayla', onPressed: _bekliyor ? null : _onayla),
      const SizedBox(height: 6),
      if (widget.yeniden != null)
        YaziDugme(
          yazi: 'Kodu yeniden gönder',
          onPressed: _bekliyor
              ? null
              : () => _yap(() async {
                  await widget.yeniden!();
                  if (!context.mounted) return;
                  _kod.clear();
                  bilgiGoster(context, 'Yeni kod gönderildi.');
                }),
        ),
      if (widget.kurtarma)
        YaziDugme(
          yazi: _kurtarma ? 'Uygulamadaki kodu yaz' : 'Uygulamama ulaşamıyorum',
          onPressed: () => setState(() {
            _kurtarma = !_kurtarma;
            _hata = null;
            _kod.clear();
          }),
        ),
    ],
  );
}
