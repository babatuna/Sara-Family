import 'package:material_ui/material_ui.dart';

import '../api.dart';
import '../bilesenler.dart';
import '../koruma.dart';
import '../tema.dart';
import 'gecis.dart';

/// Çocuk telefonunda ekran süresi için gereken izinler. Her izin ayrı ayrı,
/// nedeni yazılarak istenir.
class IzinEkrani extends StatefulWidget {
  const IzinEkrani({super.key, required this.api, required this.ben});

  final Api api;
  final Kullanici ben;

  @override
  State<IzinEkrani> createState() => _IzinEkraniState();
}

class _IzinEkraniState extends State<IzinEkrani> {
  late final AppLifecycleListener _dinleyici;
  KorumaDurumu? _durum;

  @override
  void initState() {
    super.initState();
    // Ayarlardan dönünce izinler yeniden okunur.
    _dinleyici = AppLifecycleListener(onResume: _oku);
    _oku();
  }

  @override
  void dispose() {
    _dinleyici.dispose();
    super.dispose();
  }

  Future<void> _oku() async {
    await Koruma.esitle(widget.ben);
    final durum = await Koruma.durum();
    if (mounted) setState(() => _durum = durum);
  }

  Future<void> _iste(Future<void> Function() islem) async {
    try {
      await islem();
    } on Exception {
      if (mounted) bilgiGoster(context, 'Bu ayar bu telefonda açılamadı.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final durum = _durum;
    final tamam = durum?.tamam ?? false;
    // Yukarıdaki yazıyı okuyup geçti.
    Future<void> bitir() async {
      await Koruma.uygulamaBildir();
      if (context.mounted) {
        ekranaGec(context, siradakiEkran(widget.api, widget.ben));
      }
    }

    return SaraSayfasi(
      ust: 110 / 844,
      children: [
        Text(
          'bir kaç izine\nihtiyacımız var.',
          textAlign: TextAlign.center,
          style: Yazilar.baslik.copyWith(fontSize: 36, height: 46 / 36),
        ),
        const SizedBox(height: 10),
        Text(
          'Ailendeki yetişkinler günlük ekran süreni belirler ve bugün ne '
          'kadar kullandığını ve hangi uygulamada ne kadar kaldığını görür. '
          'Uygulamaların içinde ne yaptığını görmezler. '
          'Bu adımları bir yetişkinle birlikte yap.',
          textAlign: TextAlign.center,
          style: Yazilar.metin,
        ),
        const SizedBox(height: 14),
        if (durum != null) ...[
          for (final i in KorumaIzni.values)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(
                durum.verildi(i) ? Icons.check_circle : Icons.circle_outlined,
                color: Renkler.ana,
              ),
              title: Text(i.ad, style: Yazilar.metinKalin),
              subtitle: Text(i.neden, style: Yazilar.metin),
              trailing: durum.verildi(i)
                  ? null
                  : Icon(Icons.chevron_right, color: Renkler.ana),
              onTap: durum.verildi(i)
                  ? null
                  : () => _iste(() => Koruma.iste(i)),
            ),
          if (!tamam) ...[
            const SizedBox(height: 8),
            Text(
              '"Kısıtlanmış ayar" uyarısı çıkarsa uygulama bilgisini aç, sağ '
              'üstteki üç noktadan "Kısıtlanmış ayarlara izin ver"i seç ve '
              'tekrar dene.',
              textAlign: TextAlign.center,
              style: Yazilar.metin,
            ),
            YaziDugme(
              yazi: 'Uygulama bilgisini aç',
              onPressed: () => _iste(Koruma.uygulamaBilgisi),
            ),
          ],
        ],
        const SizedBox(height: 10),
        if (tamam)
          HapDugme(yazi: 'Devam Et', onPressed: bitir)
        else
          TextButton(
            onPressed: bitir,
            child: Text('Atla', style: Yazilar.atla),
          ),
      ],
    );
  }
}
