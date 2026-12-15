import 'package:material_ui/material_ui.dart';

import '../bilesenler.dart';
import '../koruma.dart';
import '../tema.dart';
import '../titresim.dart';

/// Konumun neden gitmediğini gösterir ve tek tek düzelttirir.
class KonumDurumEkrani extends StatefulWidget {
  const KonumDurumEkrani({super.key});

  @override
  State<KonumDurumEkrani> createState() => _KonumDurumEkraniState();
}

class _KonumDurumEkraniState extends State<KonumDurumEkrani> {
  late final AppLifecycleListener _dinleyici;
  KorumaDurumu? _k;
  bool _deniyor = false;
  String? _sonuc;
  bool _bulundu = false;

  @override
  void initState() {
    super.initState();
    // İzin penceresinden veya ayarlardan dönünce liste yenilenir.
    _dinleyici = AppLifecycleListener(onResume: _oku);
    _oku();
  }

  @override
  void dispose() {
    _dinleyici.dispose();
    super.dispose();
  }

  Future<void> _oku() async {
    final k = await Koruma.durum();
    if (!mounted) return;
    if (k != null && k.konumTamam && !(_k?.konumTamam ?? true)) {
      Titresim.basari.cal();
    }
    setState(() => _k = k);
  }

  Future<void> _dene() async {
    setState(() {
      _deniyor = true;
      _sonuc = null;
    });
    final metre = await Koruma.konumDene();
    if (!mounted) return;
    final k = _k;
    (metre != null ? Titresim.basari : Titresim.hata).cal();
    setState(() {
      _deniyor = false;
      _bulundu = metre != null;
      _sonuc = metre != null
          ? 'Konumun bulundu ($metre metre duyarlılıkla) ve ailene '
                'gönderiliyor.'
          : k?.konum == 'yok'
          ? 'Önce konum iznini ver.'
          : !(k?.konumServisi ?? true)
          ? 'Önce telefonun konumunu aç.'
          : 'Konum bulunamadı. Pencere kenarına veya dışarı çıkıp yeniden '
                'dene. İlk bulma birkaç dakika sürebilir.';
    });
  }

  Widget _satir({
    required IconData simge,
    required String baslik,
    required String alt,
    required bool tamam,
    required Future<void> Function() duzelt,
  }) => KartSatiri(
    simge: simge,
    baslik: baslik,
    alt: alt,
    onTap: tamam ? null : duzelt,
    sag: tamam
        ? const Icon(
            Icons.check_circle,
            color: Color(0xFF2E9E5B),
            semanticLabel: 'Tamam',
          )
        : Text('Düzelt', style: Yazilar.etiket),
  );

  @override
  Widget build(BuildContext context) {
    final k = _k;
    return SaraSayfasi(
      geri: true,
      children: [
        const SayfaBasligi(
          baslik: 'konum kontrolü.',
          alt: 'Hepsi tamamsa konumun uygulama kapalıyken de gider',
        ),
        if (k == null)
          Text('Bu telefonda konum durumu okunamadı.', style: Yazilar.kartAlt)
        else ...[
          KartGrubu(
            children: [
              _satir(
                simge: Icons.location_searching,
                baslik: 'Telefonun konumu',
                alt: k.konumServisi
                    ? 'Açık'
                    : 'Kapalı. Açılan sayfadan konumu aç.',
                tamam: k.konumServisi,
                duzelt: Koruma.konumServisiAc,
              ),
              _satir(
                simge: Icons.my_location,
                baslik: 'Kesin konum izni',
                alt: k.konum == 'yok'
                    ? 'İzin verilmedi'
                    : k.konumKesin
                    ? 'Verildi'
                    : 'Yalnızca yaklaşık konum verilmiş. "Kesin"i seç.',
                tamam: k.konum != 'yok' && k.konumKesin,
                duzelt: Koruma.konumIste,
              ),
              _satir(
                simge: Icons.all_inclusive,
                baslik: 'Her zaman izin ver',
                alt: k.konum == 'hep'
                    ? 'Verildi'
                    : 'Uygulama kapalıyken konum gitmez. Açılan sayfada '
                          '"Her zaman izin ver"i seç.',
                tamam: k.konum == 'hep',
                duzelt: Koruma.konumIste,
              ),
              _satir(
                simge: Icons.battery_saver,
                baslik: 'Pil kısıtlaması',
                alt: k.verildi(KorumaIzni.pil)
                    ? 'Kaldırıldı'
                    : 'Telefon pil için konumu durdurabilir.',
                tamam: k.verildi(KorumaIzni.pil),
                duzelt: () => Koruma.iste(KorumaIzni.pil),
              ),
              if (k.markaAyari)
                const KartSatiri(
                  simge: Icons.autorenew,
                  baslik: 'Otomatik başlatma',
                  alt:
                      'Telefonunun markası arka plandaki uygulamaları kapatır. '
                      'Açılan listede Sara Family\'yi aç.',
                  onTap: Koruma.markaAyariAc,
                ),
            ],
          ),
          const SizedBox(height: 10),
          if (_sonuc != null)
            Kutu(
              kenar: _bulundu ? const Color(0xFF2E9E5B) : Renkler.hata,
              child: Text(_sonuc!, style: Yazilar.kartMetin),
            ),
          if (_deniyor) ...[
            LinearProgressIndicator(color: Renkler.ana),
            const SizedBox(height: 12),
          ],
          Center(
            child: HapDugme(
              yazi: _deniyor ? 'Konum Aranıyor…' : 'Konumumu Şimdi Dene',
              onPressed: _deniyor ? null : _dene,
            ),
          ),
        ],
      ],
    );
  }
}
