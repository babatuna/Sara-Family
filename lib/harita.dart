import 'dart:async';
import 'dart:io';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'tema.dart';

/// Enlem ve boylam.
@immutable
class Nokta {
  const Nokta(this.enlem, this.boylam);

  final double enlem;
  final double boylam;

  /// Web Mercator'da dünyanın tamamı 0-1 aralığındadır.
  Offset get dunya {
    final s = sin(enlem.clamp(-85.0, 85.0) * pi / 180);
    return Offset(boylam / 360 + 0.5, 0.5 - log((1 + s) / (1 - s)) / (4 * pi));
  }

  static Nokta dunyadan(Offset d) =>
      Nokta(atan(_sinh(pi * (1 - 2 * d.dy))) * 180 / pi, (d.dx - 0.5) * 360);

  static double _sinh(double x) => (exp(x) - exp(-x)) / 2;

  @override
  bool operator ==(Object other) =>
      other is Nokta && other.enlem == enlem && other.boylam == boylam;

  @override
  int get hashCode => Object.hash(enlem, boylam);
}

class HaritaIsareti {
  const HaritaIsareti({required this.yer, required this.child});

  final Nokta yer;

  /// Alt orta noktası [yer]in üstüne gelir.
  final Widget child;
}

class HaritaDairesi {
  const HaritaDairesi({required this.yer, required this.metre, this.ad});

  final Nokta yer;
  final double metre;
  final String? ad;
}

/// Haritayı dışarıdan taşımak ve ortasını okumak için.
class HaritaKumandasi extends ChangeNotifier {
  HaritaKumandasi(this._merkez, [this._yakinlik = 15]);

  static const enUzak = 3.0;
  static const enYakin = 18.0;

  Nokta _merkez;
  double _yakinlik;

  Nokta get merkez => _merkez;
  double get yakinlik => _yakinlik;

  void git(Nokta merkez, [double? yakinlik]) {
    _merkez = merkez;
    _yakinlik = (yakinlik ?? _yakinlik).clamp(enUzak, enYakin);
    notifyListeners();
  }

  /// Bütün noktaları [boyut] içine sığdırır.
  void sigdir(Iterable<Nokta> noktalar, Size boyut) {
    if (noktalar.isEmpty) return;
    final d = [for (final n in noktalar) n.dunya];
    final sol = d.map((o) => o.dx).reduce(min);
    final sag = d.map((o) => o.dx).reduce(max);
    final ust = d.map((o) => o.dy).reduce(min);
    final alt = d.map((o) => o.dy).reduce(max);
    final gerek = max(
      (sag - sol) / max(1, boyut.width - 100),
      (alt - ust) / max(1, boyut.height - 140),
    );
    final z = gerek <= 0 ? 16.0 : log(1 / (gerek * 256)) / ln2;
    git(Nokta.dunyadan(Offset((sol + sag) / 2, (ust + alt) / 2)), min(z, 16));
  }
}

/// OpenStreetMap döşemeleriyle kaydırılabilir harita.
class Harita extends StatefulWidget {
  const Harita({
    super.key,
    required this.kumanda,
    this.isaretler = const [],
    this.daireler = const [],
    this.ust,
  });

  final HaritaKumandasi kumanda;
  final List<HaritaIsareti> isaretler;
  final List<HaritaDairesi> daireler;

  /// Haritanın üstünde sabit duran parça (ör. ortadaki iğne).
  final Widget? ust;

  @override
  State<Harita> createState() => _HaritaState();
}

class _HaritaState extends State<Harita> {
  HaritaKumandasi get _k => widget.kumanda;
  late double _basYakinlik;
  late Offset _tutulan;

  @override
  void initState() {
    super.initState();
    _k.addListener(_ciz);
  }

  @override
  void didUpdateWidget(Harita eski) {
    super.didUpdateWidget(eski);
    if (eski.kumanda != _k) {
      eski.kumanda.removeListener(_ciz);
      _k.addListener(_ciz);
    }
  }

  @override
  void dispose() {
    _k.removeListener(_ciz);
    super.dispose();
  }

  void _ciz() => setState(() {});

  double _olcek(double yakinlik) => 256 * pow(2, yakinlik).toDouble();

  Offset _dunya(Offset ekran, Size boyut) =>
      _k.merkez.dunya +
      (ekran - boyut.center(Offset.zero)) / _olcek(_k.yakinlik);

  /// [dunya] noktası [ekran]da kalacak biçimde taşır.
  void _tasi(Offset dunya, Offset ekran, Size boyut, double yakinlik) {
    final z = yakinlik.clamp(HaritaKumandasi.enUzak, HaritaKumandasi.enYakin);
    final m = dunya - (ekran - boyut.center(Offset.zero)) / _olcek(z);
    _k.git(Nokta.dunyadan(Offset(m.dx % 1, m.dy.clamp(0.0, 1.0))), z);
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, kisit) {
      final boyut = kisit.biggest;
      final olcek = _olcek(_k.yakinlik);
      final merkez = _k.merkez.dunya;
      Offset ekran(Nokta n) =>
          (n.dunya - merkez) * olcek + boyut.center(Offset.zero);

      // Ekranın yoğunluğuna göre bir kademe ayrıntılı döşeme alınır.
      final z = _k.yakinlik.round().clamp(0, 18);
      final adet = 1 << z;
      final kenar = olcek / adet;
      final sol = merkez * olcek - boyut.center(Offset.zero);
      return ClipRect(
        child: Stack(
          children: [
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onScaleStart: (a) {
                _basYakinlik = _k.yakinlik;
                _tutulan = _dunya(a.localFocalPoint, boyut);
              },
              onScaleUpdate: (a) => _tasi(
                _tutulan,
                a.localFocalPoint,
                boyut,
                _basYakinlik + log(a.scale) / ln2,
              ),
              onDoubleTapDown: (a) => _tasi(
                _dunya(a.localPosition, boyut),
                a.localPosition,
                boyut,
                _k.yakinlik + 1,
              ),
              onDoubleTap: () {},
              child: ColoredBox(
                color: Renkler.alan,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    for (
                      var y = max(0, (sol.dy / kenar).floor());
                      y < adet && y * kenar < sol.dy + boyut.height;
                      y++
                    )
                      for (
                        var x = (sol.dx / kenar).floor();
                        x * kenar < sol.dx + boyut.width;
                        x++
                      )
                        Positioned(
                          key: ValueKey((z, x, y)),
                          left: x * kenar - sol.dx,
                          top: y * kenar - sol.dy,
                          // Döşemeler arasında çizgi kalmasın.
                          width: kenar + 0.5,
                          height: kenar + 0.5,
                          child: _tema(
                            Image(
                              image: KaroGorseli(z, x % adet, y),
                              fit: BoxFit.fill,
                              gaplessPlayback: true,
                              excludeFromSemantics: true,
                              errorBuilder: (_, _, _) => const SizedBox(),
                            ),
                          ),
                        ),
                    CustomPaint(
                      painter: _DaireCizici([
                        for (final d in widget.daireler)
                          (
                            ekran(d.yer),
                            d.metre *
                                olcek /
                                (40075017 * cos(d.yer.enlem * pi / 180)),
                            d.ad,
                          ),
                      ]),
                    ),
                  ],
                ),
              ),
            ),
            for (final i in widget.isaretler)
              Positioned(
                left: ekran(i.yer).dx,
                top: ekran(i.yer).dy,
                child: FractionalTranslation(
                  translation: const Offset(-0.5, -1),
                  child: i.child,
                ),
              ),
            if (widget.ust != null)
              Positioned.fill(child: IgnorePointer(child: widget.ust)),
            Positioned(
              right: 8,
              top: 8,
              child: Column(
                children: [
                  for (final (simge, ad, fark) in [
                    (Icons.add, 'Yakınlaştır', 1.0),
                    (Icons.remove, 'Uzaklaştır', -1.0),
                  ])
                    IconButton.filled(
                      tooltip: ad,
                      style: IconButton.styleFrom(
                        backgroundColor: Renkler.kart,
                        foregroundColor: Renkler.ana,
                      ),
                      icon: Icon(simge),
                      onPressed: () =>
                          _k.git(_k.merkez, _k.yakinlik.roundToDouble() + fark),
                    ),
                ],
              ),
            ),
            // OpenStreetMap'in kullanım koşulu.
            Positioned(
              right: 0,
              bottom: 0,
              child: ColoredBox(
                color: Renkler.kart.withValues(alpha: 0.8),
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  child: Text(
                    '© OpenStreetMap katkıcıları',
                    style: TextStyle(fontSize: 11, color: Renkler.yazi),
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    },
  );
}

/// Koyu temada döşemenin aydınlığını ters çevirir, renkleri korur.
Widget _tema(Widget karo) => Renkler.koyu
    ? ColorFiltered(
        colorFilter: const ColorFilter.matrix([
          0.574, -1.43, -0.144, 0, 255, //
          -0.426, -0.43, -0.144, 0, 255,
          -0.426, -1.43, 0.856, 0, 255,
          0, 0, 0, 1, 0,
        ]),
        child: karo,
      )
    : karo;

class _DaireCizici extends CustomPainter {
  _DaireCizici(this.daireler);

  final List<(Offset, double, String?)> daireler;
  final _renk = Renkler.ana;

  @override
  void paint(Canvas canvas, Size size) {
    final ic = Paint()..color = Renkler.ana.withValues(alpha: 0.15);
    final kenar = Paint()
      ..color = Renkler.ana
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    for (final (yer, r, ad) in daireler) {
      canvas
        ..drawCircle(yer, r, ic)
        ..drawCircle(yer, r, kenar);
      if (ad == null || r < 12) continue;
      final yazi = TextPainter(
        text: TextSpan(
          text: ad,
          style: Yazilar.etiket.copyWith(
            backgroundColor: Renkler.kart.withValues(alpha: 0.7),
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      yazi.paint(canvas, yer + Offset(-yazi.width / 2, r + 3));
      yazi.dispose();
    }
  }

  @override
  bool shouldRepaint(_DaireCizici eski) =>
      eski._renk != _renk || !listEquals(eski.daireler, daireler);
}

/// Bir harita döşemesi. Telefonda bir hafta saklanır, yeniden indirilmez.
@immutable
class KaroGorseli extends ImageProvider<KaroGorseli> {
  const KaroGorseli(this.z, this.x, this.y);

  final int z;
  final int x;
  final int y;

  static const _omur = Duration(days: 7);
  static final _istemci = HttpClient()
    ..connectionTimeout = const Duration(seconds: 15)
    ..maxConnectionsPerHost = 4
    ..userAgent = 'SaraFamily/1.7 (tr.com.sarasecurity.sarafamily)';

  @override
  Future<KaroGorseli> obtainKey(ImageConfiguration configuration) =>
      SynchronousFuture(this);

  @override
  ImageStreamCompleter loadImage(
    KaroGorseli key,
    ImageDecoderCallback decode,
  ) => MultiFrameImageStreamCompleter(codec: _yukle(decode), scale: 1);

  Future<ui.Codec> _yukle(ImageDecoderCallback decode) async =>
      decode(await ui.ImmutableBuffer.fromUint8List(await _oku()));

  Future<Uint8List> _oku() async {
    final dosya = File('${Directory.systemTemp.path}/harita/$z-$x-$y.png');
    final bilgi = await dosya.stat();
    final var_ = bilgi.type == FileSystemEntityType.file && bilgi.size > 0;
    if (var_ && DateTime.now().difference(bilgi.modified) < _omur) {
      return dosya.readAsBytes();
    }
    try {
      final istek = await _istemci.getUrl(
        Uri.parse('https://tile.openstreetmap.org/$z/$x/$y.png'),
      );
      final yanit = await istek.close().timeout(const Duration(seconds: 20));
      final veri = await consolidateHttpClientResponseBytes(yanit);
      if (yanit.statusCode != 200) {
        throw HttpException('Harita ${yanit.statusCode}');
      }
      try {
        await dosya.parent.create(recursive: true);
        await dosya.writeAsBytes(veri);
      } on FileSystemException {
        // Yer yoksa saklanmaz.
      }
      return veri;
    } on Exception {
      // İnternet yoksa eski döşeme de iş görür.
      if (var_) return dosya.readAsBytes();
      rethrow;
    }
  }

  @override
  bool operator ==(Object other) =>
      other is KaroGorseli && other.z == z && other.x == x && other.y == y;

  @override
  int get hashCode => Object.hash(z, x, y);
}
