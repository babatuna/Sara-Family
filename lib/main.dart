import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'api.dart';
import 'ekranlar/acilis_ekrani.dart';
import 'tema.dart';
import 'tercihler.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  // Seçili tema ilk görüntüde hazır olsun.
  await Tercihler.tek.oku();
  runApp(const SaraFamilyUygulamasi(api: CevrimdisiApi()));
}

class SaraFamilyUygulamasi extends StatefulWidget {
  const SaraFamilyUygulamasi({super.key, required this.api});

  final Api api;

  @override
  State<SaraFamilyUygulamasi> createState() => _SaraFamilyUygulamasiState();
}

class _SaraFamilyUygulamasiState extends State<SaraFamilyUygulamasi>
    with WidgetsBindingObserver {
  final _t = Tercihler.tek;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _t.addListener(_yenidenCiz);
    _temaSec();
  }

  @override
  void dispose() {
    _t.removeListener(_yenidenCiz);
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangePlatformBrightness() => _yenidenCiz();

  void _temaSec() => Renkler.temaSec(
    _t.renk,
    koyu: switch (_t.tema) {
      TemaTuru.acik => false,
      TemaTuru.koyu => true,
      TemaTuru.sistem =>
        WidgetsBinding.instance.platformDispatcher.platformBrightness ==
            Brightness.dark,
    },
  );

  /// Renkler her yerden doğrudan okunduğu için açık sayfaların hepsi
  /// yeniden çizilir; gezinme ve yazılanlar kaybolmaz.
  void _yenidenCiz() {
    _temaSec();
    setState(() {});
    void ciz(Element e) {
      e.markNeedsBuild();
      e.visitChildren(ciz);
    }

    (context as Element).visitChildren(ciz);
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Sara Family',
      debugShowCheckedModeBanner: false,
      theme: saraTemasi(),
      builder: (context, sayfa) {
        if (!_t.buyukYazi) return sayfa!;
        final olcek = MediaQuery.textScalerOf(context).scale(16) / 16;
        return MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(olcek * 1.15)),
          child: sayfa!,
        );
      },
      home: AcilisEkrani(api: widget.api),
    );
  }
}
