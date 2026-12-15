import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../api.dart';
import '../tema.dart';
import 'gecis.dart';
import 'giris_ekrani.dart';

/// Logo ve "sara" yazısı. Saklı oturumu denetler: oturum yoksa girişe,
/// varsa kaldığı yere geçer.
class AcilisEkrani extends StatefulWidget {
  const AcilisEkrani({super.key, required this.api});

  final Api api;

  static const sure = Duration(milliseconds: 1500);

  @override
  State<AcilisEkrani> createState() => _AcilisEkraniState();
}

class _AcilisEkraniState extends State<AcilisEkrani> {
  @override
  void initState() {
    super.initState();
    _basla();
  }

  Future<void> _basla() async {
    final (hedef, _) = await (
      _hedef(),
      Future<void>.delayed(AcilisEkrani.sure),
    ).wait;
    if (!mounted) return;
    await Navigator.of(context)
        .pushReplacement(MaterialPageRoute<void>(builder: (_) => hedef));
  }

  Future<Widget> _hedef() async {
    try {
      return siradakiEkran(widget.api, await widget.api.oturum());
    } on Exception {
      // Oturum denetlenemedi (ör. internet yok); anahtar silinmez.
      return GirisEkrani(api: widget.api);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: cubukStili,
      child: Scaffold(
        body: Stack(
          fit: StackFit.expand,
          children: [
            const Center(
              child: Image(
                image: AssetImage('varliklar/sara-logo.png'),
                width: 164,
                semanticLabel: 'Sara logosu',
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 32 + MediaQuery.paddingOf(context).bottom,
              child: Text(
                'sara',
                textAlign: TextAlign.center,
                style: Yazilar.marka,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
