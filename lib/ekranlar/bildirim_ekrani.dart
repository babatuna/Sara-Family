import 'package:material_ui/material_ui.dart';

import '../api.dart';
import '../bilesenler.dart';
import '../koruma.dart';
import '../tema.dart';

/// Son yedi günün aile bildirimleri.
class BildirimEkrani extends StatefulWidget {
  const BildirimEkrani({super.key, required this.api});

  final Api api;

  @override
  State<BildirimEkrani> createState() => _BildirimEkraniState();
}

class _BildirimEkraniState extends State<BildirimEkrani> {
  List<Bildirim>? _liste;
  String? _hata;

  static const _simgeler = {
    'imdat': Icons.sos,
    'bolge': Icons.place,
    'pil': Icons.battery_alert,
    'istek': Icons.more_time,
    'yanit': Icons.more_time,
    'gorev': Icons.task_alt,
    'koruma': Icons.shield_outlined,
    'aile': Icons.people,
  };

  @override
  void initState() {
    super.initState();
    _oku();
  }

  Future<void> _oku() async {
    try {
      final l = await widget.api.bildirimler();
      if (mounted) {
        setState(() {
          _liste = l;
          _hata = null;
        });
      }
    } on ApiHatasi catch (h) {
      if (mounted) setState(() => _hata = h.mesaj);
    }
  }

  @override
  Widget build(BuildContext context) => SaraSayfasi(
    geri: true,
    yenile: _oku,
    children: [
      const SayfaBasligi(baslik: 'bildirimler.', alt: 'Son yedi gün'),
      if (_hata != null)
        Text(_hata!, textAlign: TextAlign.center, style: Yazilar.kartMetin)
      else if (_liste == null)
        const Center(child: CircularProgressIndicator())
      else if (_liste!.isEmpty)
        const Kutu(
          ic: EdgeInsets.zero,
          child: KartSatiri(
            simge: Icons.notifications_none,
            baslik: 'Henüz bildirim yok.',
          ),
        )
      else
        KartGrubu(
          children: [
            for (final b in _liste!)
              KartSatiri(
                simge: _simgeler[b.tur] ?? Icons.notifications_none,
                tehlike: b.tur == 'imdat',
                baslik: b.metin,
                alt: '${b.baslik} · ${onceYazi(b.zaman)}',
              ),
          ],
        ),
    ],
  );
}
