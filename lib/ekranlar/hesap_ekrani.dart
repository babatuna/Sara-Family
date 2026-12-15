import 'package:material_ui/material_ui.dart';

import '../api.dart';
import '../bilesenler.dart';
import '../koruma.dart';
import '../tema.dart';
import 'gecis.dart';
import 'giris_ekrani.dart';
import 'yasal_ekrani.dart';

/// Hesap sayfasını açan küçük düğme.
class HesapDugmesi extends StatelessWidget {
  const HesapDugmesi({super.key, required this.api, required this.ben});

  final Api api;

  /// Henüz yüklenmediyse null.
  final Kullanici? ben;

  @override
  Widget build(BuildContext context) => YaziDugme(
    yazi: 'Hesap ve gizlilik',
    onPressed: () => Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => HesapEkrani(api: api, ben: ben),
      ),
    ),
  );
}

/// Yasal metinler, aileden ayrılma, çıkış ve hesap silme.
class HesapEkrani extends StatefulWidget {
  const HesapEkrani({super.key, required this.api, required this.ben});

  final Api api;
  final Kullanici? ben;

  @override
  State<HesapEkrani> createState() => _HesapEkraniState();
}

class _HesapEkraniState extends State<HesapEkrani> {
  bool _bekliyor = false;

  void _giriseDon() => ekranaGec(context, GirisEkrani(api: widget.api));

  Future<void> _ayril() async {
    final onay = await onayIste(
      context,
      baslik: 'Aileden ayrılınsın mı?',
      metin:
          'Ailenin bilgilerini artık göremezsin. Ailedeki son yetişkin sensen '
          'aile dağılır ve çocukların süre sınırları kalkar.',
      dugme: 'Ayrıl',
    );
    if (!onay || !mounted) return;
    setState(() => _bekliyor = true);
    try {
      final ben = await widget.api.ailedenAyril();
      if (mounted) ekranaGec(context, siradakiEkran(widget.api, ben));
    } on ApiHatasi catch (h) {
      if (!mounted) return;
      setState(() => _bekliyor = false);
      bilgiGoster(context, h.mesaj);
    }
  }

  Future<void> _cikis() async {
    setState(() => _bekliyor = true);
    try {
      await widget.api.cikis();
      await Koruma.durdur();
      if (mounted) _giriseDon();
    } on ApiHatasi catch (h) {
      if (!mounted) return;
      setState(() => _bekliyor = false);
      bilgiGoster(context, h.mesaj);
    }
  }

  Future<void> _sil() async {
    final silindi = await showDialog<bool>(
      context: context,
      builder: (_) => _SilPenceresi(api: widget.api),
    );
    if ((silindi ?? false) && mounted) {
      await Koruma.durdur();
      if (!mounted) return;
      bilgiGoster(context, 'Hesabın silindi.');
      _giriseDon();
    }
  }

  @override
  Widget build(BuildContext context) {
    final cocuk = widget.ben?.cocuk ?? false;
    return SaraSayfasi(
      geri: true,
      children: [
        SayfaBasligi(baslik: 'hesap.', alt: widget.ben?.eposta),
        const BolumBasligi('Gizlilik ve koşullar'),
        KartGrubu(
          children: [
            for (final m in YasalMetin.values)
              KartSatiri(
                simge: m == YasalMetin.kosullar
                    ? Icons.description_outlined
                    : Icons.privacy_tip_outlined,
                baslik: m.baslik,
                onTap: () => m.ac(context),
              ),
            KartSatiri(
              simge: Icons.code,
              baslik: 'Açık Kaynak Lisansları',
              onTap: () => showLicensePage(
                context: context,
                applicationName: 'Sara Family',
              ),
            ),
          ],
        ),
        const BolumBasligi('Oturum'),
        if (cocuk)
          const Kutu(
            ic: EdgeInsets.zero,
            child: KartSatiri(
              simge: Icons.lock_outline,
              baslik: 'Yetişkin onayı gerekir',
              alt:
                  'Çıkış yapmak, aileden ayrılmak veya hesabını silmek için '
                  'ailendeki bir yetişkin önce seni aileden çıkarmalı.',
            ),
          )
        else
          KartGrubu(
            children: [
              KartSatiri(
                simge: Icons.logout,
                baslik: 'Çıkış Yap',
                onTap: _bekliyor ? null : _cikis,
              ),
              if (widget.ben?.yetiskin ?? false)
                KartSatiri(
                  simge: Icons.group_remove_outlined,
                  baslik: 'Aileden ayrıl',
                  onTap: _bekliyor ? null : _ayril,
                ),
              KartSatiri(
                simge: Icons.delete_forever_outlined,
                baslik: 'Hesabımı sil',
                tehlike: true,
                onTap: _bekliyor ? null : _sil,
              ),
            ],
          ),
      ],
    );
  }
}

class _SilPenceresi extends StatefulWidget {
  const _SilPenceresi({required this.api});

  final Api api;

  @override
  State<_SilPenceresi> createState() => _SilPenceresiState();
}

class _SilPenceresiState extends State<_SilPenceresi> {
  final _sifre = TextEditingController();
  String? _hata;
  bool _bekliyor = false;

  @override
  void dispose() {
    _sifre.dispose();
    super.dispose();
  }

  Future<void> _sil() async {
    if (_sifre.text.isEmpty) {
      setState(() => _hata = 'Şifreni gir.');
      return;
    }
    setState(() {
      _hata = null;
      _bekliyor = true;
    });
    try {
      await widget.api.hesapSil(_sifre.text);
      if (mounted) Navigator.of(context).pop(true);
    } on ApiHatasi catch (h) {
      if (!mounted) return;
      setState(() {
        _hata = h.mesaj;
        _bekliyor = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      scrollable: true,
      title: const Text('Hesabın silinsin mi?'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            'Hesabın ve sana ait kayıtlar kalıcı olarak silinir, geri '
            'alınamaz. Ailendeki tek yetişkin sensen aile grubu da silinir.',
          ),
          const SizedBox(height: 16),
          SifreAlani(
            key: const Key('silSifre'),
            denetleyici: _sifre,
            etiket: 'Şifre',
            hata: _hata,
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: _bekliyor ? null : () => Navigator.of(context).pop(),
          child: const Text('Vazgeç'),
        ),
        TextButton(
          style: TextButton.styleFrom(foregroundColor: Renkler.hata),
          onPressed: _bekliyor ? null : _sil,
          child: const Text('Kalıcı Olarak Sil'),
        ),
      ],
    );
  }
}
