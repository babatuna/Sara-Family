import 'dart:math';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'tema.dart';
import 'titresim.dart';

/// Ekranın altında kısa bir bilgi gösterir.
void bilgiGoster(BuildContext context, String mesaj) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(mesaj)));
}

/// Tasarımdaki ortak sayfa düzeni: içerik ekranın [ust] oranından başlar
/// (kartlı sayfalarda hemen üstten),
/// küçük ekranda veya klavye açıkken kaydırılabilir.
class SaraSayfasi extends StatelessWidget {
  const SaraSayfasi({
    super.key,
    this.ust,
    required this.children,
    this.geri = false,
    this.yenile,
  });

  final double? ust;

  bool get _kartli => ust == null;

  /// Sol üstte geri düğmesi gösterir.
  final bool geri;

  /// Verilirse sayfa aşağı çekilince çağrılır.
  final RefreshCallback? yenile;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final bosluk = MediaQuery.paddingOf(context);
    final cubuk = bosluk.top + (geri ? kToolbarHeight : 0);
    final govde = SingleChildScrollView(
      physics: yenile == null ? null : const AlwaysScrollableScrollPhysics(),
      child: Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: _kartli ? 560 : 390),
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              _kartli ? 18 : 26,
              _kartli
                  ? (geri ? 0 : 18)
                  : max(0, MediaQuery.sizeOf(context).height * ust! - cubuk),
              _kartli ? 18 : 26,
              24 + bosluk.bottom,
            ),
            child: Column(
              crossAxisAlignment: _kartli
                  ? CrossAxisAlignment.stretch
                  : CrossAxisAlignment.center,
              children: children,
            ),
          ),
        ),
      ),
    );
    final zemin = _kartli ? Renkler.sayfa : Renkler.zemin;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: cubukStili,
      child: Scaffold(
        backgroundColor: zemin,
        appBar: geri
            ? AppBar(
                backgroundColor: zemin,
                foregroundColor: Renkler.ana,
                scrolledUnderElevation: 0,
              )
            : null,
        // Kaydırılan yazılar saatin ve kameranın altına girmez.
        body: SafeArea(
          bottom: false,
          child: yenile == null
              ? govde
              : RefreshIndicator(onRefresh: yenile!, child: govde),
        ),
      ),
    );
  }
}

/// Yuvarlak uçlu düğme. [onPressed] null ise tasarımdaki gri haliyle görünür.
class HapDugme extends StatelessWidget {
  const HapDugme({
    super.key,
    required this.yazi,
    required this.onPressed,
    this.genislik = 285,
    this.yukseklik = 49,
  });

  final String yazi;
  final VoidCallback? onPressed;
  final double genislik;
  final double yukseklik;

  @override
  Widget build(BuildContext context) {
    return FilledButton(
      onPressed: onPressed == null
          ? null
          : () {
              Titresim.dokun.cal();
              onPressed!();
            },
      style: FilledButton.styleFrom(
        minimumSize: Size(genislik, yukseklik),
        padding: const EdgeInsets.symmetric(horizontal: 24),
        backgroundColor: Renkler.ana,
        foregroundColor: Renkler.anaUstu,
        disabledBackgroundColor: Renkler.pasif,
        disabledForegroundColor: Renkler.anaUstu,
        shape: const StadiumBorder(),
        textStyle: Yazilar.dugme,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
      child: Text(yazi),
    );
  }
}

/// Altı çizili küçük yazı düğmesi.
class YaziDugme extends StatelessWidget {
  const YaziDugme({
    super.key,
    required this.yazi,
    required this.onPressed,
    this.renk,
    this.kucuk = false,
  });

  final String yazi;
  final VoidCallback? onPressed;
  final Color? renk;
  final bool kucuk;

  @override
  Widget build(BuildContext context) {
    final r = onPressed == null ? Renkler.pasif : renk ?? Renkler.ana;
    return TextButton(
      onPressed: onPressed,
      style: kucuk
          ? TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 8),
            )
          : null,
      child: Text(
        yazi,
        textAlign: TextAlign.center,
        style: Yazilar.metin.copyWith(
          color: r,
          fontSize: kucuk ? 13 : 15,
          decoration: TextDecoration.underline,
          decorationColor: r,
        ),
      ),
    );
  }
}

/// Göster/gizle düğmeli şifre alanı.
class SifreAlani extends StatefulWidget {
  const SifreAlani({
    super.key,
    required this.denetleyici,
    required this.etiket,
    this.hata,
    this.yeni = false,
    this.bitince,
  });

  final TextEditingController denetleyici;
  final String etiket;
  final String? hata;
  final bool yeni;
  final ValueChanged<String>? bitince;

  @override
  State<SifreAlani> createState() => _SifreAlaniState();
}

class _SifreAlaniState extends State<SifreAlani> {
  bool _gizli = true;

  @override
  Widget build(BuildContext context) {
    return HapAlan(
      denetleyici: widget.denetleyici,
      etiket: widget.etiket,
      hata: widget.hata,
      gizli: _gizli,
      eylem: TextInputAction.done,
      otomatikDoldurma: [
        widget.yeni ? AutofillHints.newPassword : AutofillHints.password,
      ],
      bitince: widget.bitince,
      sonEk: Padding(
        padding: const EdgeInsets.only(right: 12),
        child: IconButton(
          tooltip: _gizli ? 'Şifreyi göster' : 'Şifreyi gizle',
          color: Renkler.alanKenari,
          icon: Icon(_gizli ? Icons.visibility : Icons.visibility_off),
          onPressed: () => setState(() => _gizli = !_gizli),
        ),
      ),
    );
  }
}

/// Açık gri, ince mavi kenarlıklı yuvarlak metin alanı.
class HapAlan extends StatelessWidget {
  const HapAlan({
    super.key,
    required this.denetleyici,
    this.etiket,
    this.ipucu,
    this.hata,
    this.gizli = false,
    this.ortala = false,
    this.klavye,
    this.eylem,
    this.otomatikDoldurma,
    this.bicimler,
    this.buyukHarf = TextCapitalization.none,
    this.degisince,
    this.bitince,
    this.sonEk,
  });

  final TextEditingController denetleyici;
  final String? etiket;
  final String? ipucu;
  final String? hata;
  final bool gizli;
  final bool ortala;
  final TextInputType? klavye;
  final TextInputAction? eylem;
  final Iterable<String>? otomatikDoldurma;
  final List<TextInputFormatter>? bicimler;
  final TextCapitalization buyukHarf;
  final ValueChanged<String>? degisince;
  final ValueChanged<String>? bitince;
  final Widget? sonEk;

  OutlineInputBorder _kenar(Color renk, double kalinlik) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(29),
    borderSide: BorderSide(color: renk, width: kalinlik),
  );

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (etiket != null)
          Padding(
            padding: const EdgeInsets.only(left: 31, bottom: 1),
            child: ExcludeSemantics(
              child: Text(etiket!, style: Yazilar.etiket),
            ),
          ),
        Semantics(
          label: etiket,
          child: TextField(
            controller: denetleyici,
            obscureText: gizli,
            autocorrect: false,
            enableSuggestions: !gizli,
            keyboardType: klavye,
            textInputAction: eylem,
            autofillHints: otomatikDoldurma,
            inputFormatters: bicimler,
            textCapitalization: buyukHarf,
            textAlign: ortala ? TextAlign.center : TextAlign.start,
            style: Yazilar.metin,
            cursorColor: Renkler.ana,
            onChanged: degisince,
            onSubmitted: bitince,
            decoration: InputDecoration(
              hintText: ipucu,
              hintStyle: Yazilar.metin,
              errorText: hata,
              errorMaxLines: 2,
              filled: true,
              fillColor: Renkler.alan,
              suffixIcon: sonEk,
              constraints: const BoxConstraints(minHeight: 58),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 31,
                vertical: 17,
              ),
              enabledBorder: _kenar(Renkler.alanKenari, 1),
              focusedBorder: _kenar(Renkler.ana, 2),
              errorBorder: _kenar(Renkler.hata, 1),
              focusedErrorBorder: _kenar(Renkler.hata, 2),
            ),
          ),
        ),
      ],
    );
  }
}

/// Geri alınması zor işlemlerden önce sorar.
Future<bool> onayIste(
  BuildContext context, {
  required String baslik,
  required String metin,
  required String dugme,
  String vazgec = 'Vazgeç',
}) async {
  final cevap = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(baslik),
      content: Text(metin),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(vazgec),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(true),
          child: Text(dugme),
        ),
      ],
    ),
  );
  return cevap ?? false;
}

/// Yazı sorar. Vazgeçilirse veya boşsa null döner.
Future<String?> yaziIste(
  BuildContext context, {
  required String baslik,
  String baslangic = '',
  String? ipucu,
  int enCok = 40,
  String dugme = 'Kaydet',
}) async {
  final alan = TextEditingController(text: baslangic);
  final yazi = await showDialog<String>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(baslik),
      content: TextField(
        key: const Key('yaziAlani'),
        controller: alan,
        autofocus: true,
        maxLength: enCok,
        textCapitalization: TextCapitalization.sentences,
        decoration: InputDecoration(hintText: ipucu),
        onSubmitted: (y) => Navigator.of(context).pop(y),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Vazgeç'),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(alan.text),
          child: Text(dugme),
        ),
      ],
    ),
  );
  final t = yazi?.trim() ?? '';
  return t.isEmpty ? null : t;
}

/// Yuvarlak köşeli kart. [onTap] verilirse dokunulabilir.
class Kutu extends StatelessWidget {
  const Kutu({
    super.key,
    required this.child,
    this.onTap,
    this.kenar,
    this.ic = const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
  });

  final Widget child;
  final VoidCallback? onTap;
  final Color? kenar;
  final EdgeInsets ic;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Material(
      color: Renkler.kart,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: BorderSide(color: kenar ?? Renkler.kartKenari),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(padding: ic, child: child),
      ),
    ),
  );
}

/// Seçenekleri hap biçiminde gösterir.
class HapSecim<T> extends StatelessWidget {
  const HapSecim({
    super.key,
    required this.secenekler,
    required this.yazi,
    required this.secili,
    required this.secince,
  });

  final List<T> secenekler;
  final String Function(T) yazi;
  final T secili;
  final ValueChanged<T>? secince;

  @override
  Widget build(BuildContext context) => Wrap(
    alignment: WrapAlignment.center,
    spacing: 8,
    runSpacing: 4,
    children: [
      for (final s in secenekler)
        ChoiceChip(
          label: Text(yazi(s)),
          selected: s == secili,
          showCheckmark: false,
          shape: const StadiumBorder(),
          side: BorderSide(color: Renkler.alanKenari),
          backgroundColor: Renkler.alan,
          selectedColor: Renkler.ana,
          labelStyle: Yazilar.metin.copyWith(
            color: s == secili ? Renkler.anaUstu : Renkler.ana,
          ),
          onSelected: secince == null
              ? null
              : (_) {
                  Titresim.tik.cal();
                  secince!(s);
                },
        ),
    ],
  );
}

/// Kartlı sayfaların başlığı.
class SayfaBasligi extends StatelessWidget {
  const SayfaBasligi({super.key, required this.baslik, this.alt, this.sag});

  final String baslik;
  final String? alt;
  final Widget? sag;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(left: 4, bottom: 16),
    child: Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Semantics(
                header: true,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(baslik, style: Yazilar.sayfa),
                ),
              ),
              if (alt != null) Text(alt!, style: Yazilar.kartAlt),
            ],
          ),
        ),
        ?sag,
      ],
    ),
  );
}

/// Sayfadaki bir bölümün adı ve sağındaki kısa bağlantı.
class BolumBasligi extends StatelessWidget {
  const BolumBasligi(this.yazi, {super.key, this.dugme, this.onTap});

  final String yazi;
  final String? dugme;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(4, 12, 0, 8),
    child: Row(
      children: [
        Expanded(
          child: Semantics(
            header: true,
            child: Text(yazi, style: Yazilar.bolum),
          ),
        ),
        if (dugme != null)
          TextButton(
            style: TextButton.styleFrom(
              minimumSize: const Size(48, 36),
              padding: const EdgeInsets.symmetric(horizontal: 10),
            ),
            onPressed: onTap,
            child: Text(dugme!, style: Yazilar.etiket),
          ),
      ],
    ),
  );
}

/// Renkli, yuvarlak köşeli simge kutusu.
class SimgeKutusu extends StatelessWidget {
  const SimgeKutusu(this.simge, {super.key, this.tehlike = false});

  final IconData simge;
  final bool tehlike;

  @override
  Widget build(BuildContext context) => Container(
    width: 40,
    height: 40,
    decoration: BoxDecoration(
      color: tehlike ? Renkler.hataSoluk : Renkler.anaSoluk,
      borderRadius: BorderRadius.circular(13),
    ),
    child: Icon(simge, size: 22, color: tehlike ? Renkler.hata : Renkler.ana),
  );
}

/// Simge, başlık ve açıklamadan oluşan satır.
class KartSatiri extends StatelessWidget {
  const KartSatiri({
    super.key,
    required this.baslik,
    this.simge,
    this.bas,
    this.alt,
    this.sag,
    this.onTap,
    this.tehlike = false,
    this.ic = const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
  });

  final String baslik;
  final IconData? simge;

  /// [simge] yerine başka bir şey.
  final Widget? bas;
  final String? alt;

  /// Verilmezse ve satıra dokunulabiliyorsa ok gösterilir.
  final Widget? sag;
  final VoidCallback? onTap;
  final bool tehlike;
  final EdgeInsets ic;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    child: Padding(
      padding: ic,
      child: Row(
        children: [
          if (bas != null || simge != null) ...[
            bas ?? SimgeKutusu(simge!, tehlike: tehlike),
            const SizedBox(width: 14),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  baslik,
                  style: tehlike
                      ? Yazilar.kart.copyWith(color: Renkler.hata)
                      : Yazilar.kart,
                ),
                if (alt != null) Text(alt!, style: Yazilar.kartAlt),
              ],
            ),
          ),
          if (sag != null) ...[
            const SizedBox(width: 10),
            sag!,
          ] else if (onTap != null)
            Icon(Icons.chevron_right, color: Renkler.soluk),
        ],
      ),
    ),
  );
}

/// Açılıp kapatılan ayar satırı.
class AnahtarSatiri extends StatelessWidget {
  const AnahtarSatiri({
    super.key,
    required this.baslik,
    required this.acik,
    required this.degisince,
    this.simge,
    this.alt,
  });

  final String baslik;
  final String? alt;
  final IconData? simge;
  final bool acik;
  final ValueChanged<bool>? degisince;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: KartSatiri(
      baslik: baslik,
      alt: alt,
      simge: simge,
      ic: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
      onTap: degisince == null ? null : () => _degis(!acik),
      sag: Switch(value: acik, onChanged: degisince == null ? null : _degis),
    ),
  );

  void _degis(bool yeni) {
    (yeni ? Titresim.ac : Titresim.kapat).cal();
    degisince!(yeni);
  }
}

/// Satırları ince çizgilerle ayrılmış tek kart.
class KartGrubu extends StatelessWidget {
  const KartGrubu({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Kutu(
    ic: const EdgeInsets.symmetric(vertical: 4),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (i, c) in children.indexed) ...[
          if (i > 0)
            Divider(
              height: 1,
              indent: 16,
              endIndent: 16,
              color: Renkler.kartKenari,
            ),
          c,
        ],
      ],
    ),
  );
}

const _avatarRenkleri = [
  Color(0xFF0B6FB8),
  Color(0xFFB4530A),
  Color(0xFF6A4BC4),
  Color(0xFF2E7D32),
  Color(0xFFB8326F),
  Color(0xFF0B7A75),
];

/// Baş harfli yuvarlak resim. Rengi kişiye göre sabittir.
class Avatar extends StatelessWidget {
  const Avatar({super.key, required this.ad, required this.no, this.boy = 44});

  final String ad;

  /// Üye numarası.
  final int no;
  final double boy;

  static Color renk(int no) =>
      _avatarRenkleri[no.abs() % _avatarRenkleri.length];

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Container(
      width: boy,
      height: boy,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: renk(no), shape: BoxShape.circle),
      child: Text(
        basHarf(ad),
        textScaler: TextScaler.noScaling,
        style: Yazilar.kart.copyWith(color: Colors.white, fontSize: boy * 0.42),
      ),
    ),
  );
}

/// Türkçe büyük harfiyle: "ışık" → "I", "irem" → "İ".
String basHarf(String ad) {
  final h = ad.characters.firstOrNull ?? '?';
  return h == 'i' ? 'İ' : h.toUpperCase();
}
