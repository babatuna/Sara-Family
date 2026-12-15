import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../aile_durumu.dart';
import '../api.dart';
import '../bilesenler.dart';
import '../connect.dart';
import '../tema.dart';
import '../titresim.dart';
import 'aile_sayfasi.dart';
import 'ana_menu.dart';
import 'ayarlar_sayfasi.dart';
import 'connect_ekrani.dart';
import 'gecis.dart';
import 'gorev_sayfasi.dart';
import 'harita_sayfasi.dart';

/// Alt menü ve sayfaları.
class AnaKabuk extends StatefulWidget {
  const AnaKabuk({super.key, required this.api, required this.ben});

  final Api api;
  final Kullanici ben;

  /// Uygulama açıkken verinin kendiliğinden yenilenme aralığı.
  static const yenilemeAraligi = Duration(seconds: 30);

  @override
  State<AnaKabuk> createState() => _AnaKabukState();
}

class _AnaKabukState extends State<AnaKabuk> {
  late final _durum = AileDurumu(widget.api, widget.ben);
  late final AppLifecycleListener _dinleyici;
  Timer? _zamanlayici;
  int _sayfa = 0;

  /// Sorulan yeni telefonlar ve dosyalar yeniden sorulmaz.
  final _sorulan = <String>{};
  bool _connectEkranda = false;

  @override
  void initState() {
    super.initState();
    _dinleyici = AppLifecycleListener(
      onResume: () {
        _yenile();
        _kur();
        Connect.tek.ara(true);
      },
      onPause: () {
        _zamanlayici?.cancel();
        Connect.tek.ara(false);
      },
    );
    Connect.tek.addListener(_connectDegisti);
    Connect.tek.ara(true);
    _yenile();
    _kur();
  }

  void _kur() {
    _zamanlayici?.cancel();
    _zamanlayici = Timer.periodic(AnaKabuk.yenilemeAraligi, (_) => _yenile());
  }

  @override
  void dispose() {
    Connect.tek.removeListener(_connectDegisti);
    Connect.tek.ara(false);
    _zamanlayici?.cancel();
    _dinleyici.dispose();
    _durum.dispose();
    super.dispose();
  }

  /// Yakında yeni bir telefon veya gelen dosya varsa hangi sayfada olursa
  /// olsun haber verir.
  Future<void> _connectDegisti() async {
    final d = Connect.tek.value;
    if (d == null || _connectEkranda || !mounted) return;
    if (d.oturum case ConnectOturumu(tur: 'al', asama: 'soru')) {
      Titresim.bulusma.cal();
      return _connectAc();
    }
    final yeni = _durum.ben.yetiskin && d.calisiyor && d.oturum == null
        ? d.yeniler.where((y) => !_sorulan.contains(y)).firstOrNull
        : null;
    if (yeni == null) return;
    _sorulan.add(yeni);
    Titresim.bulusma.cal();
    final evet = await onayIste(
      context,
      baslik: 'Yakında yeni bir telefon var',
      metin: 'Bunu siz mi kurmaya çalışıyorsunuz?',
      vazgec: 'Hayır',
      dugme: 'Evet, Aileme Ekle',
    );
    if (!evet || !mounted) return;
    await Connect.tek.ekle(yeni);
    await _connectAc();
  }

  Future<void> _connectAc() async {
    if (!mounted || _connectEkranda) return;
    _connectEkranda = true;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => ConnectEkrani(durum: _durum)),
    );
    _connectEkranda = false;
    if (mounted) await _yenile();
  }

  Future<void> _yenile() async {
    final ailede = await _durum.yenile();
    if (!mounted || ailede) return;
    ekranaGec(context, siradakiEkran(widget.api, _durum.sonKullanici));
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _durum,
    builder: (context, _) {
      final bekleyen = !_durum.ben.yetiskin
          ? 0
          : _durum.bekleyenIstekler.length + _durum.onayBekleyenler.length;
      return Scaffold(
        body: _durum.aile == null ? _bos() : _icerik(),
        bottomNavigationBar: NavigationBarTheme(
          data: NavigationBarThemeData(
            backgroundColor: Renkler.kart,
            surfaceTintColor: Colors.transparent,
            indicatorColor: Renkler.anaSoluk,
            labelTextStyle: WidgetStateProperty.resolveWith(
              (d) => Yazilar.menu.copyWith(
                color: d.contains(WidgetState.selected)
                    ? Renkler.ana
                    : Renkler.soluk,
              ),
            ),
            iconTheme: WidgetStateProperty.resolveWith(
              (d) => IconThemeData(
                color: d.contains(WidgetState.selected)
                    ? Renkler.ana
                    : Renkler.soluk,
              ),
            ),
          ),
          child: NavigationBar(
            selectedIndex: _sayfa,
            onDestinationSelected: _git,
            destinations: [
              NavigationDestination(
                icon: Badge(
                  isLabelVisible: bekleyen > 0,
                  label: Text('$bekleyen'),
                  child: const Icon(Icons.home_outlined),
                ),
                selectedIcon: const Icon(Icons.home),
                label: 'Ana Menü',
              ),
              const NavigationDestination(
                icon: Icon(Icons.task_alt_outlined),
                selectedIcon: Icon(Icons.task_alt),
                label: 'Görevler',
              ),
              const NavigationDestination(
                icon: Icon(Icons.map_outlined),
                selectedIcon: Icon(Icons.map),
                label: 'Harita',
              ),
              const NavigationDestination(
                icon: Icon(Icons.people_outline),
                selectedIcon: Icon(Icons.people),
                label: 'Aile',
              ),
              const NavigationDestination(
                icon: Icon(Icons.settings_outlined),
                selectedIcon: Icon(Icons.settings),
                label: 'Ayarlar',
              ),
            ],
          ),
        ),
      );
    },
  );

  void _git(int sayfa) {
    if (sayfa != _sayfa) Titresim.tik.cal();
    setState(() => _sayfa = sayfa);
  }

  Widget _icerik() => switch (_sayfa) {
    0 => AnaMenu(
      durum: _durum,
      yenile: _yenile,
      git: _git,
      connectAc: _connectAc,
    ),
    1 => GorevSayfasi(durum: _durum, yenile: _yenile),
    2 => HaritaSayfasi(durum: _durum),
    3 => AileSayfasi(durum: _durum, yenile: _yenile, connectAc: _connectAc),
    _ => AyarlarSayfasi(
      durum: _durum,
      yenile: _yenile,
      git: _git,
      connectAc: _connectAc,
    ),
  };

  Widget _bos() => SaraSayfasi(
    ust: 300 / 844,
    children: [
      if (_durum.hata == null)
        const CircularProgressIndicator()
      else ...[
        Text(_durum.hata!, textAlign: TextAlign.center, style: Yazilar.metin),
        const SizedBox(height: 14),
        HapDugme(
          yazi: 'Yeniden Dene',
          onPressed: _durum.yukleniyor ? null : _yenile,
        ),
      ],
    ],
  );
}

/// Sayfalardaki işlemler için ortak yardımcı: aynı anda tek işlem yapılır,
/// sunucu hatası altta gösterilir.
mixin IslemYapan<T extends StatefulWidget> on State<T> {
  bool bekliyor = false;

  Future<bool> yap(Future<void> Function() islem) async {
    if (bekliyor) return false;
    setState(() => bekliyor = true);
    try {
      await islem();
      return true;
    } on ApiHatasi catch (h) {
      Titresim.hata.cal();
      if (mounted) bilgiGoster(context, h.mesaj);
      return false;
    } finally {
      if (mounted) setState(() => bekliyor = false);
    }
  }
}
