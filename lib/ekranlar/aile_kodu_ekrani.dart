import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../api.dart';
import '../bilesenler.dart';
import '../efekt.dart';
import '../paylas.dart';
import '../tema.dart';

/// Yetişkin, katılacak kişinin rolünü seçip tek kullanımlık kod oluşturur.
/// Kod ekrandayken biri katılırsa sayfa kendiliğinden kapanır.
class AileKoduEkrani extends StatefulWidget {
  const AileKoduEkrani({super.key, required this.api, required this.aile});

  final Api api;
  final Aile aile;

  static const denetimAraligi = Duration(seconds: 5);

  @override
  State<AileKoduEkrani> createState() => _AileKoduEkraniState();
}

class _AileKoduEkraniState extends State<AileKoduEkrani> {
  late final Set<String> _eskiler = {
    for (final u in widget.aile.uyeler) u.eposta,
  };
  Davet? _davet;
  Timer? _zamanlayici;
  bool _bekliyor = false;
  bool _denetleniyor = false;

  @override
  void dispose() {
    _zamanlayici?.cancel();
    super.dispose();
  }

  Future<void> _olustur(String rol) async {
    if (_bekliyor) return;
    setState(() => _bekliyor = true);
    try {
      final davet = await widget.api.davetOlustur(rol);
      if (!mounted) return;
      setState(() => _davet = davet);
      _zamanlayici = Timer.periodic(
        AileKoduEkrani.denetimAraligi,
        (_) => _katilanVarMi(),
      );
    } on ApiHatasi catch (h) {
      if (mounted) bilgiGoster(context, h.mesaj);
    } finally {
      if (mounted) setState(() => _bekliyor = false);
    }
  }

  Future<void> _katilanVarMi() async {
    // Uygulama arkadayken veya üstte başka sayfa varken sorulmaz.
    final durum = WidgetsBinding.instance.lifecycleState;
    if (_denetleniyor ||
        (durum != null && durum != AppLifecycleState.resumed)) {
      return;
    }
    _denetleniyor = true;
    try {
      final aile = await widget.api.aile();
      if (!mounted) return;
      final yeni = aile.uyeler.where((u) => !_eskiler.contains(u.eposta));
      if (yeni.isEmpty) return;
      _zamanlayici?.cancel();
      kutla(context);
      bilgiGoster(context, '${yeni.first.gorunenAd} ailene katıldı.');
      Navigator.of(context).pop();
    } on ApiHatasi {
      // Sonraki denetimde yeniden sorulur.
    } finally {
      _denetleniyor = false;
    }
  }

  Future<void> _kopyala() async {
    await Clipboard.setData(ClipboardData(text: _davet!.gorunenKod));
    if (mounted) bilgiGoster(context, 'Kod kopyalandı.');
  }

  Future<void> _paylas() async {
    try {
      await metinPaylas(
        'Sara Family\'de aileme katıl. Uygulamada hesap açtıktan sonra '
        'davet kodu alanına şunu yaz: ${_davet!.gorunenKod}',
      );
    } on Exception {
      // Paylaşma penceresi açılamazsa kod kopyalanır.
      await _kopyala();
    }
  }

  static String _iki(int n) => '$n'.padLeft(2, '0');

  @override
  Widget build(BuildContext context) {
    final davet = _davet;
    if (davet == null) {
      return SaraSayfasi(
        ust: 230 / 844,
        geri: true,
        children: [
          Text(
            'kimi\nekliyorsun?',
            textAlign: TextAlign.center,
            style: Yazilar.baslik,
          ),
          const SizedBox(height: 18),
          HapDugme(
            yazi: 'Çocuk',
            onPressed: _bekliyor ? null : () => _olustur('cocuk'),
          ),
          const SizedBox(height: 12),
          HapDugme(
            yazi: 'Yetişkin',
            onPressed: _bekliyor ? null : () => _olustur('yetiskin'),
          ),
          const SizedBox(height: 14),
          Text(
            'Yetişkinler de aile kodu oluşturabilir. Çocuk eklemek için onun '
            'velisi olmalı veya velisinden izin almalısın.',
            textAlign: TextAlign.center,
            style: Yazilar.metin,
          ),
        ],
      );
    }
    final son = davet.son.toLocal();
    return SaraSayfasi(
      ust: 230 / 844,
      geri: true,
      children: [
        Text('aile kodu.', style: Yazilar.baslik),
        const SizedBox(height: 14),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
          decoration: BoxDecoration(
            color: Renkler.alan,
            borderRadius: BorderRadius.circular(29),
            border: Border.all(color: Renkler.alanKenari),
          ),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              davet.gorunenKod,
              key: const Key('aileKodu'),
              semanticsLabel: davet.kod.split('').join(' '),
              style: Yazilar.baslik.copyWith(letterSpacing: 2),
            ),
          ),
        ),
        const SizedBox(height: 12),
        Text(
          'Bu kod ${davet.yetiskin ? 'bir yetişkin' : 'bir çocuk'} için, bir '
          'kez kullanılabilir. ${_iki(son.day)}.${_iki(son.month)} saat '
          '${_iki(son.hour)}.${_iki(son.minute)} olana kadar geçerli.',
          textAlign: TextAlign.center,
          style: Yazilar.metin,
        ),
        const SizedBox(height: 16),
        HapDugme(yazi: 'Paylaş', onPressed: _paylas),
        const SizedBox(height: 6),
        YaziDugme(yazi: 'Kodu kopyala', onPressed: _kopyala),
        const SizedBox(height: 10),
        Text(
          'Katılmasını bekliyoruz…',
          textAlign: TextAlign.center,
          style: Yazilar.metin,
        ),
      ],
    );
  }
}
