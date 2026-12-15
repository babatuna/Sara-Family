import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../tema.dart';

enum YasalMetin {
  kosullar('Kullanım Koşulları', 'kosullar'),
  aydinlatma('KVKK Aydınlatma Metni', 'aydinlatma');

  const YasalMetin(this.baslik, this._dosya);

  /// Kayıtta sunucuya gönderilir. kosullar.txt değişince güncellenir.
  static const kosullarSurumu = '6';

  final String baslik;
  final String _dosya;

  String get yol => 'varliklar/yasal/$_dosya.txt';

  void ac(BuildContext context) => Navigator.of(context)
      .push(MaterialPageRoute<void>(builder: (_) => YasalEkrani(metin: this)));
}

/// Uygulamayla gelen yasal metni gösterir. "## " başlık, "- " madde demektir.
class YasalEkrani extends StatefulWidget {
  const YasalEkrani({super.key, required this.metin});

  final YasalMetin metin;

  @override
  State<YasalEkrani> createState() => _YasalEkraniState();
}

class _YasalEkraniState extends State<YasalEkrani> {
  late final Future<String> _icerik = rootBundle.loadString(widget.metin.yol);

  static Widget _satir(String s) {
    if (s.startsWith('## ')) {
      return Padding(
        padding: const EdgeInsets.only(top: 18, bottom: 4),
        child: Semantics(
          header: true,
          child: Text(s.substring(3), style: Yazilar.metinKalin),
        ),
      );
    }
    final madde = s.startsWith('- ');
    final yazi = Text(madde ? s.substring(2) : s, style: Yazilar.okuma);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: madde
          ? Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ExcludeSemantics(child: Text('•  ', style: Yazilar.okuma)),
                Expanded(child: yazi),
              ],
            )
          : yazi,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Renkler.zemin,
        foregroundColor: Renkler.ana,
        title: Text(widget.metin.baslik, style: Yazilar.marka),
      ),
      body: FutureBuilder<String>(
        future: _icerik,
        builder: (context, sonuc) => SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            26,
            8,
            26,
            40 + MediaQuery.paddingOf(context).bottom,
          ),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 600),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final s in (sonuc.data ?? '').split('\n'))
                    if (s.trim().isNotEmpty) _satir(s.trim()),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
