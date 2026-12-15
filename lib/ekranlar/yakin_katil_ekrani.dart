import 'package:material_ui/material_ui.dart';

import '../bilesenler.dart';
import '../connect.dart';
import '../efekt.dart';
import '../koruma.dart';
import '../tema.dart';
import 'connect_ekrani.dart';

/// Ailesi olmayan telefonu yakındaki yetişkine gösterir. Davet gelip
/// onaylanınca davet kodunu döndürür.
class YakinKatilEkrani extends StatefulWidget {
  const YakinKatilEkrani({super.key});

  @override
  State<YakinKatilEkrani> createState() => _YakinKatilEkraniState();
}

class _YakinKatilEkraniState extends State<YakinKatilEkrani> {
  final _c = Connect.tek;

  @override
  void initState() {
    super.initState();
    _izleyici = ConnectHissi(_c.value);
    _c.addListener(_hisset);
    _basla();
  }

  late final ConnectHissi _izleyici;

  void _hisset() {
    if (mounted) _izleyici.degisti(context, _c.value);
  }

  Future<void> _basla() async {
    await _c.yeni(true);
    await _c.oku();
    final d = _c.value;
    if (mounted && d != null && d.destek && !d.hazir) await _c.iste();
  }

  @override
  void dispose() {
    _c.removeListener(_hisset);
    _c.yeni(false);
    super.dispose();
  }

  List<Widget> _icerik(ConnectDurumu? d) {
    if (d == null || !d.destek) {
      return [
        Text(
          'Bu telefon yakındaki telefonla katılamıyor. Android 10 veya üstü '
          've Bluetooth gerekir. Geri dönüp davet kodunu yazabilirsin.',
          textAlign: TextAlign.center,
          style: Yazilar.metin,
        ),
      ];
    }
    if (!d.hazir) {
      return [
        Text(
          d.izin
              ? 'Bluetooth kapalı.'
              : 'Ailendeki telefonu bulmak için "yakındaki cihazlar" izni '
                    'gerekiyor.',
          textAlign: TextAlign.center,
          style: Yazilar.metin,
        ),
        const SizedBox(height: 14),
        HapDugme(
          yazi: d.izin ? 'Bluetooth\'u Aç' : 'İzin Ver',
          onPressed: _c.iste,
        ),
        if (!d.izin)
          YaziDugme(
            yazi: 'Uygulama bilgisini aç',
            onPressed: Koruma.uygulamaBilgisi,
          ),
      ];
    }
    final o = d.oturum;
    if (o == null || o.tur != 'katil') {
      return [
        const YanYana(),
        const SizedBox(height: 14),
        const Adimlar([
          'Ailendeki yetişkin telefonunda Sara Family\'yi açsın.',
          'İki telefonu yan yana koyun.',
          'Onun ekranında "Bunu siz mi kurmaya çalışıyorsunuz?" sorusu çıkınca '
              '"Evet"e bassın.',
        ]),
        LinearProgressIndicator(
          color: Renkler.ana,
          borderRadius: BorderRadius.circular(4),
        ),
        const SizedBox(height: 16),
        Text(
          d.yayinSorunu
              ? 'Bu telefon ötekilere görünemiyor. Bluetooth\'u kapatıp '
                    'açmayı dene.'
              : 'Soru çıkmazsa yetişkinin telefonunda Aile sayfasından Sara '
                    'Connect\'i aç.',
          textAlign: TextAlign.center,
          style: Yazilar.metin,
        ),
      ];
    }
    if (o.asama == 'hata') {
      return [
        Text(
          o.hata!,
          textAlign: TextAlign.center,
          style: Yazilar.metinKalin.copyWith(color: Renkler.hata),
        ),
        const SizedBox(height: 14),
        HapDugme(yazi: 'Yeniden Dene', onPressed: _c.iptal),
      ];
    }
    final geldi = o.asama == 'bitti' && o.davet != null;
    return [
      const YanYana(bagli: true),
      const SizedBox(height: 12),
      Text(
        geldi
            ? '${(o.kimden ?? '').isEmpty ? 'Yakındaki yetişkin' : o.kimden} '
                  'seni ailesine ekliyor. Onun ekranında da bu kod yazıyorsa '
                  'katıl.'
            : 'Yetişkinin ekranında da bu kod yazmalı.',
        textAlign: TextAlign.center,
        style: Yazilar.metinKalin,
      ),
      const SizedBox(height: 12),
      KodYazisi(kod: o.kod!),
      const SizedBox(height: 14),
      if (geldi)
        HapDugme(
          yazi: 'Aileye Katıl',
          onPressed: () => Navigator.of(context).pop(o.davet),
        )
      else
        Text('Onaylaması bekleniyor…', style: Yazilar.metin),
      YaziDugme(yazi: 'Kod farklı, vazgeç', onPressed: _c.iptal),
    ];
  }

  @override
  Widget build(BuildContext context) => SaraSayfasi(
    ust: 110 / 844,
    geri: true,
    children: [
      Text(
        'ailen\nyakında mı?',
        textAlign: TextAlign.center,
        style: Yazilar.baslik,
      ),
      const SizedBox(height: 16),
      ValueListenableBuilder(
        valueListenable: _c,
        builder: (_, d, _) => Column(children: _icerik(d)),
      ),
    ],
  );
}
