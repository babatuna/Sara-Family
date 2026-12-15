import 'package:material_ui/material_ui.dart';

import '../bilesenler.dart';
import '../tema.dart';

/// Konum için ayrı açık rıza. Kutu işaretlenmeden devam edilemez, true döner.
class KonumRizaEkrani extends StatefulWidget {
  const KonumRizaEkrani({super.key});

  /// Metin değişince artırılır, sunucuda saklanır.
  static const surum = '1';

  @override
  State<KonumRizaEkrani> createState() => _KonumRizaEkraniState();
}

class _KonumRizaEkraniState extends State<KonumRizaEkrani> {
  bool _onay = false;

  @override
  Widget build(BuildContext context) => SaraSayfasi(
    ust: 110 / 844,
    geri: true,
    children: [
      Text(
        'konumunu paylaş.',
        textAlign: TextAlign.center,
        style: Yazilar.baslik,
      ),
      const SizedBox(height: 14),
      Text(
        'Sara Family, aile haritasını ve güvenli bölge bildirimlerini '
        'çalıştırmak için telefonunun konumunu toplar. Bunu uygulama '
        'kapalıyken veya kullanılmıyorken de yapar.',
        style: Yazilar.metinKalin,
      ),
      const SizedBox(height: 12),
      for (final m in const [
        'Konumunu yalnızca ailendeki üyeler görür.',
        'Yalnızca son konumun saklanır, geçmişin tutulmaz.',
        'Güvenli bölgeye girip çıktığında ailene bildirim gider.',
        'Paylaşım açıkken telefonunda sürekli bir bildirim durur.',
        'Yetişkinler paylaşımı istediği zaman kapatabilir. Çocuk hesabında '
            'ailedeki bir yetişkin kapatır. Kapatılınca son konum silinir.',
      ])
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ExcludeSemantics(child: Text('•  ', style: Yazilar.metin)),
              Expanded(child: Text(m, style: Yazilar.metin)),
            ],
          ),
        ),
      CheckboxListTile(
        contentPadding: EdgeInsets.zero,
        controlAffinity: ListTileControlAffinity.leading,
        value: _onay,
        onChanged: (v) => setState(() => _onay = v ?? false),
        title: Text(
          'Konumumun bu amaçla işlenmesine ve ailemle paylaşılmasına açık '
          'rıza veriyorum. Çocuk hesabıysa velim yanımda ve onaylıyor.',
          style: Yazilar.metin,
        ),
      ),
      const SizedBox(height: 10),
      HapDugme(
        yazi: 'Konumumu Paylaş',
        onPressed: _onay ? () => Navigator.of(context).pop(true) : null,
      ),
    ],
  );
}
