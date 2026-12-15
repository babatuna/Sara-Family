import 'package:material_ui/material_ui.dart';

import '../aile_durumu.dart';
import '../api.dart';
import '../bilesenler.dart';
import '../efekt.dart';
import '../ekran_suresi.dart';
import '../koruma.dart';
import '../tema.dart';
import 'ana_kabuk.dart';

/// Her gün yenilenen aile görevleri.
class GorevSayfasi extends StatefulWidget {
  const GorevSayfasi({super.key, required this.durum, required this.yenile});

  final AileDurumu durum;
  final Future<void> Function() yenile;

  @override
  State<GorevSayfasi> createState() => _GorevSayfasiState();
}

class _GorevSayfasiState extends State<GorevSayfasi> with IslemYapan {
  AileDurumu get _d => widget.durum;

  Future<bool> _gunluk(Future<Gunluk> Function() islem) =>
      yap(() async => _d.gunlukYaz(await islem()));

  Future<void> _yap(Gorev g, bool yapildi) async {
    final oldu = await _gunluk(() => _d.api.gorevYap(g.id, yapildi));
    if (oldu && yapildi && mounted) kutla(context);
  }

  Future<void> _ekle() async {
    final g = await showDialog<_YeniGorev>(
      context: context,
      builder: (_) => _GorevPenceresi(uyeler: _d.aile!.uyeler),
    );
    if (g == null || !mounted) return;
    await _gunluk(
      () => _d.api.gorevEkle(
        g.baslik,
        atananId: g.atananId,
        odulDakika: g.odulDakika,
      ),
    );
  }

  Future<void> _sil(Gorev g) async {
    final onay = await onayIste(
      context,
      baslik: 'Görev silinsin mi?',
      metin: '"${g.baslik}" artık her gün listeye gelmez.',
      dugme: 'Sil',
    );
    if (onay && mounted) await _gunluk(() => _d.api.gorevSil(g.id));
  }

  String _altYazi(Gorev g) {
    final kim = g.atananId == null ? 'Herkes' : _d.adi(g.atananId);
    final odul = g.odulDakika > 0 ? ' · ödül ${sureYazi(g.odulDakika)}' : '';
    return switch (g.durum) {
      'bekliyor' => '${_d.adi(g.yapanId)} yaptı, onay bekliyor',
      'tamam' => '${_d.adi(g.yapanId)} tamamladı',
      _ => '$kim$odul',
    };
  }

  Widget _satir(Gorev g) {
    final ben = _d.ben;
    final yapabilir =
        (g.durum == null && (g.atananId == null || g.atananId == ben.id)) ||
        (g.durum != null && g.yapanId == ben.id);
    return Kutu(
      ic: const EdgeInsets.fromLTRB(8, 8, 8, 8),
      child: Row(
        children: [
          Checkbox(
            value: g.durum != null,
            activeColor: g.onayBekliyor ? Renkler.pasif : Renkler.ana,
            onChanged: bekliyor || !yapabilir
                ? null
                : (v) => _yap(g, v ?? false),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  g.baslik,
                  style: Yazilar.kart.copyWith(
                    color: g.tamam ? Renkler.soluk : null,
                    decoration: g.tamam ? TextDecoration.lineThrough : null,
                    decorationColor: Renkler.soluk,
                  ),
                ),
                Text(_altYazi(g), style: Yazilar.kartAlt),
              ],
            ),
          ),
          if (ben.yetiskin)
            IconButton(
              tooltip: 'Görevi sil',
              color: Renkler.soluk,
              icon: const Icon(Icons.delete_outline),
              onPressed: bekliyor ? null : () => _sil(g),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final gorevler = _d.gunluk.gorevler;
    final yetiskin = _d.ben.yetiskin;
    final biten = gorevler.where((g) => g.tamam).length;
    return SaraSayfasi(
      yenile: widget.yenile,
      children: [
        SayfaBasligi(
          baslik: 'görevler.',
          alt:
              'Her gün saat ${saatYazi(_d.aile!.yenilenmeSaati)} olunca '
              'yenilenir',
        ),
        if (gorevler.isNotEmpty)
          Kutu(
            ic: const EdgeInsets.all(18),
            child: Row(
              children: [
                SureHalkasi(
                  boy: 92,
                  oran: biten / gorevler.length,
                  yazi: '$biten/${gorevler.length}',
                  alt: 'tamam',
                ),
                const SizedBox(width: 18),
                Expanded(
                  child: Text(
                    biten == gorevler.length
                        ? 'Bugünün bütün görevleri bitti!'
                        : 'Bugün ${gorevler.length - biten} görev kaldı.',
                    style: Yazilar.bolum,
                  ),
                ),
              ],
            ),
          ),
        if (gorevler.isEmpty)
          Kutu(
            ic: EdgeInsets.zero,
            child: KartSatiri(
              simge: Icons.task_alt,
              baslik: 'Henüz görev yok',
              alt: yetiskin
                  ? 'Her gün yapılacak bir görev ekle. İstersen çocuğa ödül '
                        'olarak ek ekran süresi ver.'
                  : 'Ailendeki yetişkinler henüz görev eklemedi.',
            ),
          ),
        for (final g in gorevler) _satir(g),
        const SizedBox(height: 6),
        if (yetiskin)
          HapDugme(yazi: 'Görev Ekle', onPressed: bekliyor ? null : _ekle),
      ],
    );
  }
}

/// 6 → "06.00"
String saatYazi(int saat) => '${'$saat'.padLeft(2, '0')}.00';

class _YeniGorev {
  const _YeniGorev(this.baslik, this.atananId, this.odulDakika);

  final String baslik;
  final int? atananId;
  final int odulDakika;
}

class _GorevPenceresi extends StatefulWidget {
  const _GorevPenceresi({required this.uyeler});

  final List<Kullanici> uyeler;

  @override
  State<_GorevPenceresi> createState() => _GorevPenceresiState();
}

class _GorevPenceresiState extends State<_GorevPenceresi> {
  final _baslik = TextEditingController();
  int? _atanan;
  int _odul = 0;
  bool _bos = false;

  @override
  void dispose() {
    _baslik.dispose();
    super.dispose();
  }

  bool get _odulOlur =>
      _atanan == null || widget.uyeler.any((u) => u.id == _atanan && u.cocuk);

  void _tamam() {
    final b = _baslik.text.trim();
    if (b.isEmpty) return setState(() => _bos = true);
    Navigator.of(context).pop(_YeniGorev(b, _atanan, _odulOlur ? _odul : 0));
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    scrollable: true,
    title: const Text('Günlük görev'),
    content: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          key: const Key('gorev'),
          controller: _baslik,
          autofocus: true,
          maxLength: 80,
          textCapitalization: TextCapitalization.sentences,
          decoration: InputDecoration(
            hintText: 'Örneğin: Odanı topla',
            errorText: _bos ? 'Görevi yaz.' : null,
          ),
        ),
        Text('Kim yapacak?', style: Yazilar.etiket),
        HapSecim<int?>(
          secenekler: [null, for (final u in widget.uyeler) u.id],
          yazi: (id) => id == null
              ? 'Herkes'
              : widget.uyeler.firstWhere((u) => u.id == id).gorunenAd,
          secili: _atanan,
          secince: (id) => setState(() => _atanan = id),
        ),
        if (_odulOlur) ...[
          const SizedBox(height: 10),
          Text('Çocuk yaparsa ek süre ödülü', style: Yazilar.etiket),
          HapSecim<int>(
            secenekler: const [0, 10, 15, 30, 60],
            yazi: (d) => d == 0 ? 'Yok' : sureYazi(d),
            secili: _odul,
            secince: (d) => setState(() => _odul = d),
          ),
        ],
      ],
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.of(context).pop(),
        child: const Text('Vazgeç'),
      ),
      TextButton(onPressed: _tamam, child: const Text('Ekle')),
    ],
  );
}
