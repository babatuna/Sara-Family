import 'dart:math';

import 'package:material_ui/material_ui.dart';

import 'tema.dart';
import 'titresim.dart';

const _renkler = [
  Color(0xFFFFC107),
  Color(0xFFFF5C8A),
  Color(0xFF2ECC71),
  Color(0xFF8E6CFF),
  Color(0xFF29B6F6),
];

bool _hareketsiz(BuildContext context) =>
    MediaQuery.maybeDisableAnimationsOf(context) ?? false;

/// Ekranın üstünden konfeti patlatır ve kutlama titreşimini çalar. Telefonun
/// animasyonları kapalıysa yalnızca titreşim olur.
void kutla(BuildContext context) {
  Titresim.kutlama.cal();
  if (_hareketsiz(context)) return;
  final katman = Overlay.of(context, rootOverlay: true);
  late final OverlayEntry girdi;
  girdi = OverlayEntry(
    builder: (_) => _Konfeti(
      bitince: () {
        girdi.remove();
        girdi.dispose();
      },
    ),
  );
  katman.insert(girdi);
}

class _Konfeti extends StatefulWidget {
  const _Konfeti({required this.bitince});

  final VoidCallback bitince;

  @override
  State<_Konfeti> createState() => _KonfetiState();
}

class _KonfetiState extends State<_Konfeti>
    with SingleTickerProviderStateMixin {
  late final _kumanda = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1900),
  );
  final _parcalar = [for (var i = 0; i < 70; i++) _Parca(Random())];

  @override
  void initState() {
    super.initState();
    _kumanda.forward().whenComplete(widget.bitince);
  }

  @override
  void dispose() {
    _kumanda.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: ExcludeSemantics(
      child: CustomPaint(
        size: Size.infinite,
        painter: _KonfetiCizimi(_kumanda, _parcalar),
      ),
    ),
  );
}

class _Parca {
  _Parca(Random r)
    : aci = -pi / 2 + (r.nextDouble() - .5) * 2.2,
      hiz = .55 + r.nextDouble() * .75,
      donus = (r.nextDouble() - .5) * 16,
      boy = 6 + r.nextDouble() * 7,
      yuvarlak = r.nextInt(3) == 0,
      renk = r.nextInt(_renkler.length + 1);

  final double aci;
  final double hiz;
  final double donus;
  final double boy;
  final bool yuvarlak;
  final int renk;
}

class _KonfetiCizimi extends CustomPainter {
  _KonfetiCizimi(this.t, this.parcalar) : super(repaint: t);

  final Animation<double> t;
  final List<_Parca> parcalar;

  @override
  void paint(Canvas canvas, Size size) {
    final s = t.value * 1.9;
    final firca = Paint();
    final birim = size.shortestSide;
    for (final p in parcalar) {
      // Yukarı fırlar, yer çekimiyle süzülür.
      final x = size.width / 2 + cos(p.aci) * p.hiz * birim * s * .8;
      final y =
          size.height * .42 +
          sin(p.aci) * p.hiz * birim * s +
          birim * .62 * s * s;
      final ana = p.renk == _renkler.length ? Renkler.ana : _renkler[p.renk];
      firca.color = ana.withValues(
        alpha: (1 - (t.value - .65).clamp(0, 1) / .35).clamp(0, 1),
      );
      canvas
        ..save()
        ..translate(x, y)
        ..rotate(p.donus * s);
      if (p.yuvarlak) {
        canvas.drawCircle(Offset.zero, p.boy / 2, firca);
      } else {
        // Dönerken incelip kalınlaşan kağıt parçası.
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(
              center: Offset.zero,
              width: p.boy,
              height: p.boy * (.35 + .65 * cos(p.donus * s * 1.3).abs()),
            ),
            const Radius.circular(1.5),
          ),
          firca,
        );
      }
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_KonfetiCizimi eski) => false;
}

/// İki telefonun yan yana gelişini gösterir. [bagli] ise telefonlar birleşik
/// durur ve aralarından halkalar yayılır.
class YanYana extends StatefulWidget {
  const YanYana({super.key, this.bagli = false});

  final bool bagli;

  @override
  State<YanYana> createState() => _YanYanaState();
}

class _YanYanaState extends State<YanYana> with SingleTickerProviderStateMixin {
  /// Telefonların değdiği ve ayrıldığı an.
  static const _degme = .36;
  static const _ayrilma = .84;

  late final _kumanda = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 4200),
  )..addListener(_dinle);
  double _onceki = 0;
  int _titresim = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_hareketsiz(context)) {
      _kumanda.stop();
    } else if (!_kumanda.isAnimating) {
      _kumanda.repeat();
    }
  }

  /// İlk iki buluşmada telefon da hafifçe "değer".
  void _dinle() {
    final t = _kumanda.value;
    if (!widget.bagli && _titresim < 2 && _onceki < _degme && t >= _degme) {
      _titresim++;
      Titresim.basari.cal();
    }
    _onceki = t;
  }

  @override
  void dispose() {
    _kumanda.dispose();
    super.dispose();
  }

  /// 0: ayrı, 1: yan yana.
  double _yakinlik(double t) {
    if (widget.bagli || _hareketsiz(context)) return 1;
    if (t < .1) return 0;
    if (t < _degme) {
      return Curves.easeInOutCubic.transform((t - .1) / (_degme - .1));
    }
    if (t < _ayrilma) return 1;
    return 1 - Curves.easeInOut.transform((t - _ayrilma) / (1 - _ayrilma));
  }

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'İki telefon yan yana konuyor',
    image: true,
    child: ExcludeSemantics(
      child: SizedBox(
        width: 300,
        height: 190,
        child: AnimatedBuilder(
          animation: _kumanda,
          builder: (context, _) {
            final t = _kumanda.value;
            final y = _yakinlik(t);
            // Değdikten sonra geçen süre (0-1).
            final b = widget.bagli
                ? t
                : _hareketsiz(context)
                ? .5
                : ((t - _degme) / (_ayrilma - _degme)).clamp(0.0, 1.0);
            final uzak = 36 + (1 - y) * 62;
            final egim = (1 - y) * .16;
            // Değince küçük bir esneme.
            final esne = widget.bagli || b == 0 || b == 1
                ? 0.0
                : sin(min(b * 5, 1) * pi) * 3;
            return Stack(
              alignment: Alignment.center,
              clipBehavior: Clip.none,
              children: [
                Positioned.fill(
                  child: CustomPaint(
                    painter: _Halkalar(
                      b,
                      surekli: widget.bagli,
                      gorunur: y > .98,
                    ),
                  ),
                ),
                Transform.translate(
                  offset: Offset(-uzak - esne, 0),
                  child: Transform.rotate(
                    angle: -egim,
                    child: const _Telefon(simge: Icons.home_rounded),
                  ),
                ),
                Transform.translate(
                  offset: Offset(uzak + esne, 0),
                  child: Transform.rotate(
                    angle: egim,
                    child: const _Telefon(
                      simge: Icons.add_reaction_outlined,
                      dolu: true,
                    ),
                  ),
                ),
                if (y > .98)
                  Transform.scale(
                    scale: widget.bagli || _hareketsiz(context)
                        ? 1 + sin(t * 4 * pi) * .07
                        : Curves.elasticOut.transform(min(b * 3, 1)) *
                              (b > .9 ? (1 - b) * 10 : 1),
                    child: Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: Renkler.ana.withValues(alpha: .45),
                            blurRadius: 16,
                          ),
                        ],
                      ),
                      child: const Icon(
                        Icons.favorite_rounded,
                        size: 25,
                        color: Color(0xFFFF5C8A),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    ),
  );
}

class _Telefon extends StatelessWidget {
  const _Telefon({required this.simge, this.dolu = false});

  final IconData simge;
  final bool dolu;

  @override
  Widget build(BuildContext context) => Container(
    width: 66,
    height: 126,
    padding: const EdgeInsets.all(5),
    decoration: BoxDecoration(
      color: Renkler.koyu ? const Color(0xFF3A4450) : const Color(0xFF1E2A36),
      borderRadius: BorderRadius.circular(16),
      boxShadow: const [
        BoxShadow(
          color: Color(0x40000000),
          blurRadius: 14,
          offset: Offset(0, 7),
        ),
      ],
    ),
    child: Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(11),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: dolu
              ? [Renkler.ana, Color.lerp(Renkler.ana, Colors.black, .25)!]
              : [Colors.white, Color.lerp(Renkler.ana, Colors.white, .78)!],
        ),
      ),
      child: Column(
        children: [
          const SizedBox(height: 6),
          Container(
            width: 18,
            height: 4,
            decoration: BoxDecoration(
              color: const Color(0xFF1E2A36),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          Expanded(
            child: Icon(
              simge,
              size: 30,
              color: dolu ? Renkler.anaUstu : Renkler.ana,
            ),
          ),
        ],
      ),
    ),
  );
}

/// Telefonların arasından yayılan halkalar ve kıvılcımlar.
class _Halkalar extends CustomPainter {
  const _Halkalar(this.b, {required this.surekli, required this.gorunur});

  final double b;
  final bool surekli;
  final bool gorunur;

  @override
  void paint(Canvas canvas, Size size) {
    if (!gorunur) return;
    final orta = size.center(Offset.zero);
    for (var i = 0; i < 3; i++) {
      final h = surekli ? (b * 2 + i / 3) % 1.0 : b * 1.5 - i * .22;
      if (h <= 0 || h >= 1) continue;
      canvas.drawCircle(
        orta,
        40 + h * 95,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 5 * (1 - h) + 1
          ..color = Renkler.ana.withValues(alpha: .5 * (1 - h)),
      );
    }
    if (surekli || b >= .6) return;
    final k = Curves.easeOutCubic.transform(b / .6);
    for (var i = 0; i < 14; i++) {
      final aci = i / 14 * 2 * pi + .2;
      final uzak = 34 + k * (72 + (i % 3) * 16);
      canvas.drawCircle(
        orta + Offset(cos(aci) * uzak, sin(aci) * uzak * .8),
        (i.isEven ? 5 : 3.5) * (1 - k * .7),
        Paint()..color = _renkler[i % _renkler.length].withValues(alpha: 1 - k),
      );
    }
  }

  @override
  bool shouldRepaint(_Halkalar eski) =>
      eski.b != b || eski.gorunur != gorunur || eski.surekli != surekli;
}

/// Çevrede telefon ararken ortadaki [child]dan yayılan dalgalar.
class Radar extends StatefulWidget {
  const Radar({super.key, required this.child});

  final Widget child;

  @override
  State<Radar> createState() => _RadarState();
}

class _RadarState extends State<Radar> with SingleTickerProviderStateMixin {
  late final _kumanda = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2800),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_hareketsiz(context)) {
      _kumanda.value = .5;
    } else if (!_kumanda.isAnimating) {
      _kumanda.repeat();
    }
  }

  @override
  void dispose() {
    _kumanda.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: 180,
    child: CustomPaint(
      painter: _Dalgalar(_kumanda),
      child: Center(child: widget.child),
    ),
  );
}

class _Dalgalar extends CustomPainter {
  _Dalgalar(this.t) : super(repaint: t);

  final Animation<double> t;

  @override
  void paint(Canvas canvas, Size size) {
    for (var i = 0; i < 3; i++) {
      final h = (t.value + i / 3) % 1;
      canvas.drawCircle(
        size.center(Offset.zero),
        28 + h * (size.shortestSide / 2 - 28),
        Paint()..color = Renkler.ana.withValues(alpha: .22 * (1 - h)),
      );
    }
  }

  @override
  bool shouldRepaint(_Dalgalar eski) => true;
}

/// Numaralı kısa yönerge.
class Adimlar extends StatelessWidget {
  const Adimlar(this.adimlar, {super.key});

  final List<String> adimlar;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      for (final (i, a) in adimlar.indexed)
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Row(
            children: [
              Container(
                width: 32,
                height: 32,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: Renkler.anaSoluk,
                  shape: BoxShape.circle,
                ),
                child: Text(
                  '${i + 1}',
                  textScaler: TextScaler.noScaling,
                  style: Yazilar.metinKalin.copyWith(color: Renkler.ana),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(child: Text(a, style: Yazilar.metin)),
            ],
          ),
        ),
    ],
  );
}
