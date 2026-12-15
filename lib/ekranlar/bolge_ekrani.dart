import 'package:material_ui/material_ui.dart';

import '../api.dart';
import '../bilesenler.dart';
import '../harita.dart';
import '../tema.dart';
import 'ana_kabuk.dart';

/// Haritada yer seçip güvenli bölge ekler. Eklenince güncel aile döner.
class BolgeEkrani extends StatefulWidget {
  const BolgeEkrani({
    super.key,
    required this.api,
    required this.aile,
    this.merkez,
  });

  final Api api;
  final Aile aile;

  /// null ise haritada bilinen bir konumdan başlanır.
  final Nokta? merkez;

  @override
  State<BolgeEkrani> createState() => _BolgeEkraniState();
}

class _BolgeEkraniState extends State<BolgeEkrani> with IslemYapan {
  late final HaritaKumandasi _kumanda;
  final _ad = TextEditingController();
  String? _hata;
  double _yaricap = 150;

  @override
  void initState() {
    super.initState();
    final bilinen = widget.aile.uyeler
        .map((u) => u.konum)
        .whereType<Konum>()
        .firstOrNull;
    final merkez =
        widget.merkez ??
        (bilinen == null ? null : Nokta(bilinen.enlem, bilinen.boylam));
    _kumanda = HaritaKumandasi(
      merkez ?? const Nokta(39.0, 35.2),
      merkez == null ? 5 : 16,
    )..addListener(_ciz);
  }

  void _ciz() => setState(() {});

  @override
  void dispose() {
    _kumanda.dispose();
    _ad.dispose();
    super.dispose();
  }

  Future<void> _kaydet() async {
    final ad = _ad.text.trim();
    if (ad.isEmpty) return setState(() => _hata = 'Bölgeye bir ad ver.');
    if (_kumanda.yakinlik < 12) {
      return bilgiGoster(context, 'Önce haritada yeri yakınlaştırıp seç.');
    }
    FocusScope.of(context).unfocus();
    await yap(() async {
      final m = _kumanda.merkez;
      final a = await widget.api.bolgeEkle(
        ad,
        m.enlem,
        m.boylam,
        _yaricap.round(),
      );
      if (mounted) Navigator.of(context).pop(a);
    });
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      backgroundColor: Renkler.zemin,
      foregroundColor: Renkler.ana,
      title: Text('Güvenli Bölge', style: Yazilar.marka),
    ),
    body: SafeArea(
      child: Column(
        children: [
          Expanded(
            child: Harita(
              kumanda: _kumanda,
              daireler: [HaritaDairesi(yer: _kumanda.merkez, metre: _yaricap)],
              ust: Center(
                child: Icon(Icons.add_location_alt, color: Renkler.ana),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(26, 12, 26, 16),
            child: Column(
              children: [
                Text(
                  'Haritayı kaydırıp yeri ortaya getir.',
                  style: Yazilar.metin,
                ),
                const SizedBox(height: 10),
                HapAlan(
                  key: const Key('bolgeAdi'),
                  denetleyici: _ad,
                  ipucu: 'Adı (Ev, Okul…)',
                  hata: _hata,
                  ortala: true,
                  buyukHarf: TextCapitalization.sentences,
                  eylem: TextInputAction.done,
                ),
                Row(
                  children: [
                    Expanded(
                      child: Slider(
                        min: 100,
                        max: 1000,
                        divisions: 18,
                        value: _yaricap,
                        label: '${_yaricap.round()} m',
                        onChanged: (v) => setState(() => _yaricap = v),
                      ),
                    ),
                    Text('${_yaricap.round()} m', style: Yazilar.metin),
                  ],
                ),
                HapDugme(
                  yazi: 'Ekle',
                  genislik: 143,
                  onPressed: bekliyor ? null : _kaydet,
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}
