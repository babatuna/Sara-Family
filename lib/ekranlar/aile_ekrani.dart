import 'package:material_ui/material_ui.dart';

import '../api.dart';
import '../bilesenler.dart';
import '../koruma.dart';
import '../tema.dart';
import 'gecis.dart';
import 'hesap_ekrani.dart';
import 'yakin_katil_ekrani.dart';

/// Yeni aile oluşturma veya davet koduyla katılma.
class AileEkrani extends StatefulWidget {
  const AileEkrani({super.key, required this.api, required this.ben});

  final Api api;
  final Kullanici ben;

  @override
  State<AileEkrani> createState() => _AileEkraniState();
}

class _AileEkraniState extends State<AileEkrani> {
  final _kod = TextEditingController();
  String? _kodHatasi;
  bool _bekliyor = false;

  @override
  void initState() {
    super.initState();
    // Aileden çıkarılan çocuğun telefonundaki koruma kalkar.
    Koruma.esitle(widget.ben);
  }

  @override
  void dispose() {
    _kod.dispose();
    super.dispose();
  }

  bool get _kodVar => _kod.text.trim().isNotEmpty;

  Future<void> _aileOlustur() => _yap(widget.api.aileOlustur);

  Future<void> _katil() => _yap(() => widget.api.aileyeKatil(_kod.text.trim()));

  /// Yakındaki yetişkinin telefonundan gelen davetle katılır.
  Future<void> _yakindanKatil() async {
    final davet = await Navigator.of(
      context,
    ).push(MaterialPageRoute<String>(builder: (_) => const YakinKatilEkrani()));
    if (davet == null || !mounted) return;
    _kod.text = davet;
    await _katil();
  }

  Future<void> _yap(Future<void> Function() islem) async {
    if (_bekliyor) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _bekliyor = true;
      _kodHatasi = null;
    });
    try {
      await islem();
      final ben = await widget.api.oturum();
      if (!mounted) return;
      ekranaGec(context, siradakiEkran(widget.api, ben, yeni: true));
    } on ApiHatasi catch (h) {
      if (!mounted) return;
      if (h.kod == 'kod_gecersiz') {
        setState(() => _kodHatasi = h.mesaj);
      } else {
        bilgiGoster(context, h.mesaj);
      }
    } finally {
      if (mounted) setState(() => _bekliyor = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final resit = widget.ben.resit ?? false;
    return SaraSayfasi(
      ust: 300 / 844,
      children: [
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            resit ? 'aile oluştur.' : 'ailene katıl.',
            style: Yazilar.baslik.copyWith(fontSize: 48, height: 61 / 48),
          ),
        ),
        const SizedBox(height: 11),
        if (resit) ...[
          HapDugme(
            yazi: 'Devam Et',
            onPressed: _bekliyor ? null : _aileOlustur,
          ),
          const SizedBox(height: 10),
          Text('veya bir aileye katıl.', style: Yazilar.metin),
        ] else
          Text(
            'Ailendeki bir yetişkinden davet kodu iste.',
            textAlign: TextAlign.center,
            style: Yazilar.metin,
          ),
        const SizedBox(height: 10),
        HapAlan(
          key: const Key('davetKodu'),
          denetleyici: _kod,
          ipucu: 'Davet Kodunu buraya gir.',
          hata: _kodHatasi,
          ortala: true,
          buyukHarf: TextCapitalization.characters,
          eylem: TextInputAction.done,
          degisince: (_) => setState(() {}),
          bitince: (_) {
            if (_kodVar) _katil();
          },
        ),
        const SizedBox(height: 10),
        HapDugme(
          yazi: 'Katıl',
          genislik: 143,
          yukseklik: 46,
          onPressed: _kodVar && !_bekliyor ? _katil : null,
        ),
        const SizedBox(height: 10),
        YaziDugme(
          yazi: 'Yakındaki Telefonla Katıl',
          onPressed: _bekliyor ? null : _yakindanKatil,
        ),
        HesapDugmesi(api: widget.api, ben: widget.ben),
      ],
    );
  }
}
