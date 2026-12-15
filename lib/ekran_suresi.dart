import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import 'api.dart';
import 'bilesenler.dart';
import 'koruma.dart';
import 'tema.dart';

/// Uygulamanın simgesi. Bu telefonda kurulu değilse baş harfi gösterilir.
class UygulamaSimgesi extends StatelessWidget {
  const UygulamaSimgesi({super.key, required this.uygulama});

  final UygulamaSuresi uygulama;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: 36,
    child: FutureBuilder<Uint8List?>(
      future: Koruma.simge(uygulama.paket),
      builder: (_, s) => s.data != null
          ? Image.memory(
              s.data!,
              gaplessPlayback: true,
              excludeFromSemantics: true,
            )
          : ExcludeSemantics(
              child: Container(
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: Avatar.renk(
                    uygulama.paket.codeUnits.fold(0, (t, c) => t + c),
                  ),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Text(
                  basHarf(uygulama.ad),
                  textScaler: TextScaler.noScaling,
                  style: Yazilar.kart.copyWith(color: Colors.white),
                ),
              ),
            ),
    ),
  );
}

/// Uygulama uygulama bugünkü süre, çoktan aza.
class UygulamaListesi extends StatelessWidget {
  const UygulamaListesi({super.key, required this.uygulamalar, this.enCok});

  final List<UygulamaSuresi> uygulamalar;
  final int? enCok;

  @override
  Widget build(BuildContext context) {
    final enUzun = uygulamalar.isEmpty ? 1 : uygulamalar.first.dakika;
    return Column(
      children: [
        for (final u in uygulamalar.take(enCok ?? uygulamalar.length))
          MergeSemantics(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(
                children: [
                  UygulamaSimgesi(uygulama: u),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                u.ad,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: Yazilar.kartMetin,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              sureYazi(u.dakika),
                              style: Yazilar.kartAlt.copyWith(
                                color: Renkler.yazi,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 5),
                        SureCubugu(oran: u.dakika / enUzun, boy: 6),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class SureCubugu extends StatelessWidget {
  const SureCubugu({
    super.key,
    required this.oran,
    this.boy = 10,
    this.doldu = false,
  });

  final double oran;
  final double boy;
  final bool doldu;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: LinearProgressIndicator(
      value: oran.clamp(0, 1).toDouble(),
      minHeight: boy,
      borderRadius: BorderRadius.circular(boy / 2),
      color: doldu ? Renkler.hata : Renkler.ana,
      backgroundColor: Renkler.anaSoluk,
    ),
  );
}

/// Ortasında yazı olan süre halkası.
class SureHalkasi extends StatelessWidget {
  const SureHalkasi({
    super.key,
    required this.oran,
    required this.yazi,
    required this.alt,
    this.doldu = false,
    this.boy = 148,
  });

  final double oran;
  final String yazi;
  final String alt;
  final bool doldu;
  final double boy;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: SizedBox.square(
      dimension: boy,
      child: Stack(
        fit: StackFit.expand,
        children: [
          // Çizgi kenarın dışına taşmasın.
          Padding(
            padding: const EdgeInsets.all(6.5),
            child: CircularProgressIndicator(
              value: oran.clamp(0, 1).toDouble(),
              strokeWidth: 13,
              strokeCap: StrokeCap.round,
              color: doldu ? Renkler.hata : Renkler.ana,
              backgroundColor: Renkler.anaSoluk,
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(20),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    yazi,
                    style: Yazilar.sayi.copyWith(
                      color: doldu ? Renkler.hata : null,
                    ),
                  ),
                  Text(alt, style: Yazilar.kartAlt),
                ],
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

/// Uygulama listesi yoksa nedeni.
String? uygulamaYokYazisi(Sure s) => s.uygulamalar == null
    ? 'Uygulama süreleri henüz gelmedi. Bu telefonda Sara Family\'nin son '
          'sürümü kurulu olmalı. Uygulamayı açıp çıkan bilgilendirmeyi onaylayın.'
    : s.uygulamalar!.isEmpty
    ? 'Bugün henüz bir dakikadan uzun kullanılan uygulama yok.'
    : null;

/// Ana ekranda bir çocuğun bugünkü süresi ve en çok kullandığı uygulamalar.
class CocukSureKarti extends StatelessWidget {
  const CocukSureKarti({super.key, required this.uye, required this.ac});

  final Kullanici uye;
  final VoidCallback ac;

  static const _gosterilen = 4;

  @override
  Widget build(BuildContext context) {
    final s = uye.sure!;
    final sinir = s.bugunSinir;
    final doldu = sinir != null && s.bugunDakika >= sinir;
    final yok = uygulamaYokYazisi(s);
    final fazla = (s.uygulamalar?.length ?? 0) - _gosterilen;
    return Kutu(
      onTap: ac,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Avatar(ad: uye.gorunenAd, no: uye.id),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(uye.gorunenAd, style: Yazilar.kart),
                    Text(
                      s.sonBildirim == null
                          ? 'Telefonu henüz bağlanmadı'
                          : 'Son güncelleme ${onceYazi(s.sonBildirim!)}',
                      style: Yazilar.kartAlt,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 130),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        sureYazi(s.bugunDakika),
                        style: Yazilar.metinKalin.copyWith(
                          color: doldu ? Renkler.hata : null,
                        ),
                      ),
                      Text(
                        sinir == null ? 'sınırsız' : '/ ${sureYazi(sinir)}',
                        style: Yazilar.kartAlt,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          if (sinir != null) ...[
            const SizedBox(height: 12),
            SureCubugu(
              oran: sinir == 0 ? 1 : s.bugunDakika / sinir,
              doldu: doldu,
            ),
          ],
          if (s.sonBildirim != null && !s.koruma) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                Icon(Icons.gpp_maybe_outlined, size: 18, color: Renkler.hata),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'Telefonunda izin eksik, koruma çalışmayabilir.',
                    style: Yazilar.kartAlt.copyWith(color: Renkler.hata),
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: 8),
          if (yok != null)
            Text(yok, style: Yazilar.kartAlt)
          else ...[
            UygulamaListesi(uygulamalar: s.uygulamalar!, enCok: _gosterilen),
            if (fazla > 0)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  '$fazla uygulama daha',
                  textAlign: TextAlign.center,
                  style: Yazilar.etiket,
                ),
              ),
          ],
        ],
      ),
    );
  }
}
