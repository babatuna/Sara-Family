import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../api.dart';
import '../bilesenler.dart';
import '../tema.dart';
import 'gecis.dart';

/// Doğum tarihini bir kez sorar. Sonradan değiştirilemez.
class YasEkrani extends StatefulWidget {
  const YasEkrani({super.key, required this.api});

  final Api api;

  @override
  State<YasEkrani> createState() => _YasEkraniState();
}

class _YasEkraniState extends State<YasEkrani> {
  final _tarih = TextEditingController();
  String? _hata;
  bool _bekliyor = false;

  @override
  void dispose() {
    _tarih.dispose();
    super.dispose();
  }

  /// "05.05.1985" → 5 Mayıs 1985; olmayan veya gelecekteki günlerde null.
  static DateTime? _coz(String yazi) {
    final m = RegExp(r'^(\d{2})\.(\d{2})\.(\d{4})$').firstMatch(yazi);
    if (m == null) return null;
    final [gun, ay, yil] = [for (var i = 1; i <= 3; i++) int.parse(m[i]!)];
    final t = DateTime(yil, ay, gun);
    final gercek = t.day == gun && t.month == ay && yil >= 1900;
    return gercek && !t.isAfter(DateTime.now()) ? t : null;
  }

  Future<void> _kaydet() async {
    if (_bekliyor) return;
    final dogum = _coz(_tarih.text);
    setState(
      () => _hata = dogum == null ? 'Geçerli bir doğum tarihi gir.' : null,
    );
    if (dogum == null) return;
    FocusScope.of(context).unfocus();
    if (!await _dogruMu() || !mounted) return;
    setState(() => _bekliyor = true);
    try {
      final k = await widget.api.yasKaydet(dogum);
      if (!mounted) return;
      ekranaGec(context, siradakiEkran(widget.api, k, yeni: true));
    } on ApiHatasi catch (h) {
      if (!mounted) return;
      setState(() => _hata = h.mesaj);
    } finally {
      if (mounted) setState(() => _bekliyor = false);
    }
  }

  Future<bool> _dogruMu() => onayIste(
    context,
    baslik: _tarih.text,
    metin: 'Doğum tarihin doğru mu? Sonradan değiştirilemez.',
    dugme: 'Doğru',
    vazgec: 'Düzelt',
  );

  @override
  Widget build(BuildContext context) {
    return SaraSayfasi(
      ust: 230 / 844,
      children: [
        Text(
          'ne zaman\ndoğdun?',
          textAlign: TextAlign.center,
          style: Yazilar.baslik,
        ),
        const SizedBox(height: 14),
        HapAlan(
          key: const Key('dogum'),
          denetleyici: _tarih,
          ipucu: 'GG.AA.YYYY',
          hata: _hata,
          ortala: true,
          klavye: TextInputType.number,
          eylem: TextInputAction.done,
          bicimler: const [TarihBicimi()],
          bitince: (_) => _kaydet(),
        ),
        const SizedBox(height: 15),
        HapDugme(yazi: 'Devam Et', onPressed: _bekliyor ? null : _kaydet),
        const SizedBox(height: 14),
        Text(
          'Aileyi yetişkinler kurar, ekran süresi çocuk hesapları içindir. '
          'Bu yüzden yaşını soruyoruz. Doğum tarihini ailendekilere '
          'göstermeyiz.',
          textAlign: TextAlign.center,
          style: Yazilar.metin,
        ),
      ],
    );
  }
}

/// Yazılan rakamların arasına nokta koyar: 05051985 → 05.05.1985
class TarihBicimi extends TextInputFormatter {
  const TarihBicimi();

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue eski,
    TextEditingValue yeni,
  ) {
    final rakam = yeni.text.replaceAll(RegExp(r'\D'), '');
    final yazi = StringBuffer();
    for (var i = 0; i < rakam.length && i < 8; i++) {
      if (i == 2 || i == 4) yazi.write('.');
      yazi.write(rakam[i]);
    }
    return TextEditingValue(
      text: '$yazi',
      selection: TextSelection.collapsed(offset: yazi.length),
    );
  }
}
