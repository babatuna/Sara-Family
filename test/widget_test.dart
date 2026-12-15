import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:sara_family/api.dart';
import 'package:sara_family/bilesenler.dart';
import 'package:sara_family/ekranlar/acilis_ekrani.dart';
import 'package:sara_family/ekranlar/aile_kodu_ekrani.dart';
import 'package:sara_family/ekranlar/yasal_ekrani.dart';
import 'package:sara_family/connect.dart';
import 'package:sara_family/ekranlar/ana_kabuk.dart';
import 'package:sara_family/ekranlar/ayarlar_sayfasi.dart';
import 'package:sara_family/harita.dart';
import 'package:sara_family/koruma.dart';
import 'package:sara_family/main.dart';
import 'package:sara_family/tema.dart';
import 'package:sara_family/tercihler.dart';

class SahteApi implements Api {
  SahteApi({this.sakli, this.kayitli = true, this.girisHatasi});

  Kullanici? sakli;

  /// Giriş yapanın yaş durumu.
  bool? resit = true;
  List<Kullanici> uyeler = [];
  ApiHatasi? aileHatasi;
  final bool kayitli;
  final ApiHatasi? girisHatasi;
  final cagrilar = <String>[];

  @override
  Future<Kullanici?> oturum() async => sakli;

  @override
  Future<Kullanici> giris(String eposta, String sifre) async {
    cagrilar.add('giris');
    if (girisHatasi != null) throw girisHatasi!;
    if (!kayitli) throw const ApiHatasi('sifre_yanlis', 'Yanlış.');
    return Kullanici(id: 1, resit: resit, eposta: eposta);
  }

  @override
  Future<void> kayitKodu(String eposta, String sifre) async =>
      cagrilar.add('kod $eposta');

  @override
  Future<Kullanici> kayit(
    String eposta,
    String sifre,
    String kosullar,
    String kod,
  ) async {
    cagrilar.add('kayit $kosullar $kod');
    if (kod != '123456') throw const ApiHatasi('kod_gecersiz', 'Kod yanlış.');
    return Kullanici(id: 1, resit: true, eposta: eposta);
  }

  @override
  Future<Kullanici> girisKod(String bilet, String kod) async {
    cagrilar.add('girisKod $bilet $kod');
    if (kod == '000000') throw const ApiHatasi('kod_gecersiz', 'Kod yanlış.');
    return const Kullanici(id: 1, resit: true, eposta: 'ben@example.com');
  }

  @override
  Future<String> googleBasla(String sinav) async {
    cagrilar.add('googleBasla $sinav');
    return 'https://accounts.google.com/x';
  }

  /// Sırayla fırlatılacak hatalar.
  List<ApiHatasi> googleHatalari = [];

  @override
  Future<Kullanici> googleBitir(
    String kod,
    String dogrulayici, {
    String? kosullar,
    String? sifre,
  }) async {
    cagrilar.add('googleBitir $kod $dogrulayici $kosullar $sifre');
    if (googleHatalari.isNotEmpty) throw googleHatalari.removeAt(0);
    return const Kullanici(id: 1, resit: true, eposta: 'ben@example.com');
  }

  @override
  Future<({String gizli, String adres})> ikiAdimKur(String sifre) async {
    if (sifre != 'deneme-1234') {
      throw const ApiHatasi('sifre_yanlis', 'Şifre yanlış.');
    }
    return (gizli: 'ABCDEFGH2345', adres: 'otpauth://totp/x');
  }

  @override
  Future<List<String>> ikiAdimAc(String kod) async {
    cagrilar.add('ikiAdimAc $kod');
    return ['AAAAA-22222', 'BBBBB-33333'];
  }

  @override
  Future<void> ikiAdimKapat(String kod) async =>
      cagrilar.add('ikiAdimKapat $kod');

  List<Oturum> acikOturumlar = [
    Oturum(id: 7, cihaz: 'Samsung A54', zaman: DateTime.now(), bu: true),
    Oturum(id: 8, cihaz: 'Xiaomi 13', zaman: DateTime.now()),
  ];

  @override
  Future<List<Oturum>> oturumlar() async => acikOturumlar;

  @override
  Future<List<Oturum>> oturumKapat([int? id]) async {
    cagrilar.add('oturumKapat $id');
    return acikOturumlar = [acikOturumlar.first];
  }

  @override
  Future<void> sifreUnuttum(String eposta) async =>
      cagrilar.add('unuttum $eposta');

  @override
  Future<Kullanici> sifreYenile(String eposta, String kod, String sifre) async {
    cagrilar.add('yenile $eposta $kod $sifre');
    if (kod != '123456') throw const ApiHatasi('kod_gecersiz', 'Kod yanlış.');
    return Kullanici(id: 1, resit: true, eposta: eposta);
  }

  @override
  Future<void> cikis() async => cagrilar.add('cikis');

  @override
  Future<void> hesapSil(String sifre) async {
    if (sifre != 'deneme-1234') {
      throw const ApiHatasi('sifre_yanlis', 'Şifre yanlış.');
    }
    cagrilar.add('sil');
  }

  @override
  Future<Kullanici> yasKaydet(DateTime dogum) async {
    cagrilar.add('yas ${dogum.toIso8601String().substring(0, 10)}');
    resit = dogum.year < 2005;
    return sakli = Kullanici(id: 1, resit: resit, eposta: 'ben@example.com');
  }

  @override
  Future<Kullanici> ailedenAyril() async {
    cagrilar.add('ayril');
    return sakli = Kullanici(id: 1, resit: true, eposta: 'ben@example.com');
  }

  @override
  Future<Aile> uyeCikar(int uyeId) async {
    cagrilar.add('cikar $uyeId');
    uyeler = [
      for (final u in uyeler)
        if (u.id != uyeId) u,
    ];
    return aile();
  }

  @override
  Future<Aile> sureAyarla(int uyeId, int? dakika) async {
    cagrilar.add('sure $uyeId $dakika');
    uyeler = [
      for (final u in uyeler)
        u.id == uyeId
            ? Kullanici(
                id: u.id,
                eposta: u.eposta,
                rol: u.rol,
                aileId: 1,
                sure: Sure(gunlukDakika: dakika, bugunDakika: 45),
              )
            : u,
    ];
    return aile();
  }

  void _aileye(String rol) {
    sakli = Kullanici(
      id: 1,
      resit: true,
      eposta: 'ben@example.com',
      rol: rol,
      aileId: 1,
    );
    uyeler = [...uyeler, sakli!];
  }

  @override
  Future<void> aileOlustur() async {
    cagrilar.add('aile');
    _aileye('yetiskin');
  }

  @override
  Future<Aile> aile() async {
    if (aileHatasi != null) throw aileHatasi!;
    return Aile(ad: 'Ailem', uyeler: uyeler, bolgeler: bolgeler);
  }

  List<Bolge> bolgeler = [];
  List<Gorev> gorevler = [];
  List<Istek> istekler = [];

  Gunluk get _gun => Gunluk(gorevler: gorevler, istekler: istekler);

  @override
  Future<void> adYaz(String ad, {int? uyeId}) async =>
      cagrilar.add('ad $ad $uyeId');

  @override
  Future<Aile> aileAdiYaz(String ad) async {
    cagrilar.add('aileAdi $ad');
    return Aile(ad: ad, uyeler: uyeler);
  }

  @override
  Future<Aile> saatYaz(int saat) async {
    cagrilar.add('saat $saat');
    return Aile(ad: 'Ailem', uyeler: uyeler, yenilenmeSaati: saat);
  }

  @override
  Future<Aile> konumPaylas(bool acik, {String? riza, int? uyeId}) async {
    cagrilar.add('konum $acik $riza $uyeId');
    return aile();
  }

  @override
  Future<Aile> bolgeEkle(
    String ad,
    double enlem,
    double boylam,
    int yaricap,
  ) async {
    cagrilar.add(
      'bolge $ad ${enlem.toStringAsFixed(3)} ${boylam.toStringAsFixed(3)} '
      '$yaricap',
    );
    bolgeler = [
      Bolge(id: 1, ad: ad, enlem: enlem, boylam: boylam, yaricap: yaricap),
    ];
    return aile();
  }

  @override
  Future<Aile> bolgeSil(int id) async {
    cagrilar.add('bolgeSil $id');
    bolgeler = [];
    return aile();
  }

  @override
  Future<Gunluk> gunluk() async => _gun;

  @override
  Future<Gunluk> gorevEkle(
    String baslik, {
    int? atananId,
    int odulDakika = 0,
  }) async {
    cagrilar.add('gorev $baslik $atananId $odulDakika');
    gorevler = [
      ...gorevler,
      Gorev(id: 1, baslik: baslik, atananId: atananId, odulDakika: odulDakika),
    ];
    return _gun;
  }

  @override
  Future<Gunluk> gorevSil(int id) async {
    cagrilar.add('gorevSil $id');
    gorevler = [];
    return _gun;
  }

  @override
  Future<Gunluk> gorevYap(int id, bool yapildi) async {
    cagrilar.add('yap $id $yapildi');
    return _gun;
  }

  @override
  Future<Gunluk> gorevOnayla(int id, bool onay) async {
    cagrilar.add('onayla $id $onay');
    gorevler = [];
    return _gun;
  }

  @override
  Future<Gunluk> sureIste(int dakika, String sebep) async {
    cagrilar.add('iste $dakika $sebep');
    istekler = [
      Istek(id: 1, uyeId: 2, dakika: dakika, sebep: sebep, durum: 'bekliyor'),
    ];
    return _gun;
  }

  @override
  Future<Gunluk> sureYanitla(int id, int dakika) async {
    cagrilar.add('yanitla $id $dakika');
    istekler = [];
    return _gun;
  }

  @override
  Future<Aile> sureEkle(int uyeId, int dakika) async {
    cagrilar.add('sureEkle $uyeId $dakika');
    return aile();
  }

  @override
  Future<void> imdat() async => cagrilar.add('imdat');

  @override
  Future<List<Bildirim>> bildirimler() async => [
    Bildirim(
      tur: 'bolge',
      baslik: 'Güvenli bölge',
      metin: 'Efe "Ev" bölgesine girdi.',
      zaman: DateTime.now().subtract(const Duration(minutes: 5)),
    ),
  ];

  @override
  Future<Davet> davetOlustur(String rol) async {
    cagrilar.add('davet $rol');
    return Davet(kod: 'ABCDEFGH', rol: rol, son: DateTime(2026, 12, 14, 9, 5));
  }

  @override
  Future<void> aileyeKatil(String kod) async {
    cagrilar.add('katil $kod');
    if (kod != 'ABC123') throw const ApiHatasi('kod_gecersiz', 'Kod yanlış.');
    _aileye('cocuk');
  }
}

Future<void> girisiAc(WidgetTester tester, [Api? api]) async {
  await tester.pumpWidget(SaraFamilyUygulamasi(api: api ?? SahteApi()));
  expect(find.text('sara'), findsOneWidget);
  await tester.pump(AcilisEkrani.sure);
  await tester.pumpAndSettle();
}

Future<void> dokun(WidgetTester tester, String yazi) async {
  await tester.ensureVisible(find.text(yazi));
  await tester.tap(find.text(yazi));
  await tester.pumpAndSettle();
}

Future<void> girisYap(WidgetTester tester, [Api? api]) async {
  await girisiAc(tester, api);
  await tester.enterText(find.byKey(const Key('eposta')), 'deneme@example.com');
  await tester.enterText(find.byKey(const Key('sifre')), 'deneme-1234');
  await dokun(tester, 'Devam Et');
}

const anne = Kullanici(
  id: 1,
  eposta: 'anne@example.com',
  rol: 'yetiskin',
  aileId: 1,
  resit: true,
);

void main() {
  // Koruma servisi olmayan bir telefon gibi davranır.
  setUp(() {
    final mesajci =
        TestWidgetsFlutterBinding.ensureInitialized().defaultBinaryMessenger;
    for (final kanal in const [
      'sara/koruma',
      'sara/connect',
      'sara/tercihler',
      'sara/guvenlik',
      'sara/titresim',
    ]) {
      mesajci.setMockMethodCallHandler(MethodChannel(kanal), (_) async => null);
    }
  });

  testWidgets('Hatalı bilgiyle giriş ekranında kalır', (tester) async {
    await girisiAc(tester);
    await tester.enterText(find.byKey(const Key('eposta')), 'deneme');
    await tester.enterText(find.byKey(const Key('sifre')), '123');
    await dokun(tester, 'Devam Et');

    expect(find.text('Geçerli bir e-posta adresi gir.'), findsOneWidget);
    expect(find.text('Şifre en az 8 karakter olmalı.'), findsOneWidget);
    expect(find.text('aile oluştur.'), findsNothing);
  });

  group('Google ile giriş', () {
    const kanal = MethodChannel('sara/guvenlik');
    Map<String, String>? sonuc;
    late List<String> istenen;

    setUp(() {
      sonuc = null;
      istenen = [];
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(kanal, (c) async {
            istenen.add('${c.method} ${c.arguments}');
            switch (c.method) {
              case 'googleHazirla':
                return 'sinav';
              case 'ac':
                return true;
              case 'googleSonuc':
                return sonuc;
              case 'googleTemizle':
                sonuc = null;
            }
            return null;
          });
    });

    Future<void> don(WidgetTester tester) async {
      sonuc = {'kod': 'kod1', 'dogrulayici': 'gizli1'};
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
    }

    testWidgets('yeni hesap koşullar kabul edilince açılır', (tester) async {
      final api = SahteApi()
        ..googleHatalari = [
          const ApiHatasi('hesap_yok', '', {'eposta': 'g@example.com'}),
        ];
      await girisiAc(tester, api);
      await dokun(tester, 'Google ile devam et');
      expect(istenen, contains('ac https://accounts.google.com/x'));
      expect(api.cagrilar, ['googleBasla sinav']);
      await don(tester);
      expect(find.textContaining('g@example.com'), findsOneWidget);
      await tester.tap(find.byType(Checkbox));
      await tester.pump();
      await dokun(tester, 'Hesap Aç');
      expect(api.cagrilar.last, 'googleBitir kod1 gizli1 6 null');
      expect(find.text('aile oluştur.'), findsOneWidget);
      expect(istenen.last, 'googleTemizle null');
    });

    testWidgets('şifreli hesap ancak şifreyle bağlanır', (tester) async {
      final api = SahteApi()
        ..googleHatalari = [
          const ApiHatasi('google_bagla', 'Bağla.'),
          const ApiHatasi('sifre_yanlis', 'Şifre yanlış.'),
        ];
      await girisiAc(tester, api);
      await don(tester);
      await tester.enterText(find.byKey(const Key('baglaSifre')), 'x');
      await dokun(tester, 'Bağla');
      expect(find.text('Şifre yanlış.'), findsOneWidget);
      await tester.enterText(find.byKey(const Key('baglaSifre')), 'dogru');
      await dokun(tester, 'Bağla');
      expect(api.cagrilar.last, 'googleBitir kod1 gizli1 null dogru');
      expect(find.text('aile oluştur.'), findsOneWidget);
    });
  });

  testWidgets('Doğrulama uygulaması açıksa girişte kod sorulur', (
    tester,
  ) async {
    final api = SahteApi(
      girisHatasi: const ApiHatasi('iki_adim', 'Kod.', {'bilet': 'b1'}),
    );
    await girisYap(tester, api);
    await tester.enterText(find.byKey(const Key('kod')), '000000');
    await tester.pumpAndSettle();
    expect(find.text('Kod yanlış.'), findsOneWidget);
    await dokun(tester, 'Uygulamama ulaşamıyorum');
    await tester.enterText(find.byKey(const Key('kod')), 'AAAAA-22222');
    await dokun(tester, 'Onayla');
    expect(api.cagrilar.last, 'girisKod b1 AAAAA-22222');
    expect(find.text('aile oluştur.'), findsOneWidget);
  });

  testWidgets('Güvenlik: doğrulama uygulaması açılır, oturum kapatılır', (
    tester,
  ) async {
    final api = SahteApi(sakli: anne)..uyeler = [anne];
    await girisiAc(tester, api);
    await dokun(tester, 'Ayarlar');
    await dokun(tester, 'Giriş güvenliği');
    expect(find.text('Samsung A54'), findsOneWidget);
    await dokun(tester, 'Kapat');
    await tester.tap(find.widgetWithText(TextButton, 'Kapat').last);
    await tester.pumpAndSettle();
    expect(api.cagrilar, ['oturumKapat 8']);
    expect(find.text('Xiaomi 13'), findsNothing);

    await dokun(tester, 'Doğrulama uygulaması');
    await tester.enterText(
      find.byKey(const Key('ikiAdimSifre')),
      'deneme-1234',
    );
    await dokun(tester, 'Başla');
    expect(find.text('ABCD EFGH 2345'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('ikiAdimKod')), '123456');
    await dokun(tester, 'Aç');
    expect(api.cagrilar.last, 'ikiAdimAc 123456');
    expect(find.text('BBBBB-33333'), findsOneWidget);
    await dokun(tester, 'Sakladım, bitir');
    expect(find.text('güvenlik.'), findsOneWidget);
  });

  testWidgets('Konum kontrolü eksikleri gösterir ve düzelttirir', (
    tester,
  ) async {
    const kanal = MethodChannel('sara/koruma');
    final istenen = <String>[];
    var tamam = false;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(kanal, (
      c,
    ) async {
      if (c.method == 'konumDene') return {'dogruluk': 12, 'yas': 0};
      if (c.method != 'durum') {
        istenen.add('${c.method} ${c.arguments}');
        return null;
      }
      return {
        'kullanilan': 0,
        'konum': tamam ? 'hep' : 'acikken',
        'konumServisi': tamam,
        'konumKesin': true,
        'markaAyari': true,
        'pil': tamam,
      };
    });
    final ben = Kullanici(
      id: 1,
      eposta: 'anne@example.com',
      rol: 'yetiskin',
      aileId: 1,
      resit: true,
      konumAcik: true,
      konumSorunu: 'servis',
    );
    await girisiAc(tester, SahteApi(sakli: ben)..uyeler = [ben]);
    await dokun(tester, 'Harita');
    expect(find.text('Telefonunun konumu kapalı'), findsOneWidget);
    await dokun(tester, 'Kontrol Et ve Düzelt');
    expect(find.text('Düzelt'), findsNWidgets(3));
    await dokun(tester, 'Telefonun konumu');
    expect(istenen.last, 'iste konumServisi');
    await dokun(tester, 'Otomatik başlatma');
    expect(istenen.last, 'markaAyari null');
    tamam = true;
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(find.text('Düzelt'), findsNothing);
    await dokun(tester, 'Konumumu Şimdi Dene');
    expect(find.textContaining('12 metre'), findsOneWidget);
  });

  testWidgets('Aile oluşturup ana ekrana ulaşır', (tester) async {
    await girisYap(tester);
    expect(find.text('aile oluştur.'), findsOneWidget);
    await dokun(tester, 'Devam Et');
    expect(find.text('merhaba, ben.'), findsOneWidget);
  });

  testWidgets('Katıl düğmesi kod girilince açılır', (tester) async {
    await girisYap(tester);
    HapDugme katil() => tester.widget(find.widgetWithText(HapDugme, 'Katıl'));
    expect(katil().onPressed, isNull);

    await tester.enterText(find.byKey(const Key('davetKodu')), 'ABC123');
    await tester.pump();
    expect(katil().onPressed, isNotNull);
    await dokun(tester, 'Katıl');
    await dokun(tester, 'Atla');
    await dokun(tester, 'Aile');
    expect(find.text('Çocuk (sen)'), findsOneWidget);
    expect(find.text('Aile Kodu Oluştur'), findsNothing);
  });

  testWidgets('Yanlış davet kodunda hata gösterir', (tester) async {
    await girisYap(tester);
    await tester.enterText(find.byKey(const Key('davetKodu')), 'YANLIS');
    await tester.pump();
    await dokun(tester, 'Katıl');
    expect(find.text('Kod yanlış.'), findsOneWidget);
  });

  testWidgets('Hesap yoksa sorar, onaylanınca kaydeder', (tester) async {
    final api = SahteApi(kayitli: false);
    await girisYap(tester, api);
    expect(find.text('Giriş yapılamadı'), findsOneWidget);
    await dokun(tester, 'Yeniden Dene');
    expect(api.cagrilar, ['giris']);
    expect(find.text('Yanlış.'), findsOneWidget);

    await dokun(tester, 'Devam Et');
    await dokun(tester, 'Yeni Hesap Aç');
    await dokun(tester, 'Hesap Aç');
    expect(api.cagrilar, ['giris', 'giris'], reason: 'onaysız kayıt olmaz');
    await tester.tap(find.byType(Checkbox));
    await tester.pump();
    await dokun(tester, 'Hesap Aç');
    expect(api.cagrilar.last, 'kod deneme@example.com');
    await tester.enterText(find.byKey(const Key('kod')), '654321');
    await tester.pumpAndSettle();
    expect(find.text('Kod yanlış.'), findsOneWidget);
    await dokun(tester, 'Kodu yeniden gönder');
    expect(api.cagrilar.last, 'kod deneme@example.com');
    await tester.enterText(find.byKey(const Key('kod')), '123456');
    await tester.pumpAndSettle();
    expect(api.cagrilar.last, 'kayit 6 123456');
    expect(find.text('aile oluştur.'), findsOneWidget);
  });

  testWidgets('Yanlış şifrede ve bağlantı yokken hata gösterir', (
    tester,
  ) async {
    for (final kod in ['sifre_yanlis', 'baglanti']) {
      await tester.pumpWidget(const SizedBox());
      await girisYap(
        tester,
        SahteApi(girisHatasi: ApiHatasi(kod, 'Hata $kod')),
      );
      if (kod == 'sifre_yanlis') await dokun(tester, 'Yeniden Dene');
      expect(find.text('Hata $kod'), findsOneWidget);
      expect(find.text('aile oluştur.'), findsNothing);
    }
  });

  testWidgets('Saklı oturum varsa doğrudan ana ekran açılır', (tester) async {
    await girisiAc(
      tester,
      SahteApi(
        sakli: const Kullanici(
          id: 1,
          resit: true,
          eposta: 'a@example.com',
          aileId: 1,
        ),
      ),
    );
    expect(find.text('merhaba, a.'), findsOneWidget);
  });

  testWidgets('Yasal metinler giriş ekranından açılır', (tester) async {
    await girisiAc(tester);
    await dokun(tester, 'KVKK Aydınlatma Metni');
    expect(find.text('1. Veri sorumlusu'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await dokun(tester, 'Kullanım Koşulları');
    expect(find.text('3. Yaş ve veli izni'), findsOneWidget);
  });

  test('Koşulların sürümü metindeki tarihle aynıdır', () {
    final metin = File(YasalMetin.kosullar.yol).readAsStringSync();
    expect(metin, startsWith('Sürüm: ${YasalMetin.kosullarSurumu} ('));
  });

  testWidgets('Şifremi unuttum kodla yeni şifre koydurur', (tester) async {
    final api = SahteApi();
    await girisiAc(tester, api);
    await tester.enterText(find.byKey(const Key('eposta')), 'a@example.com');
    await dokun(tester, 'Şifremi unuttum');
    await dokun(tester, 'Kod Gönder');
    expect(api.cagrilar, ['unuttum a@example.com']);

    await dokun(tester, 'Şifreyi Yenile');
    expect(find.text('6 haneli kodu gir.'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('sifirlaKod')), '654321');
    await tester.enterText(find.byKey(const Key('yeniSifre')), 'yeni-1234');
    await dokun(tester, 'Şifreyi Yenile');
    expect(find.text('Kod yanlış.'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('sifirlaKod')), '123456');
    await dokun(tester, 'Şifreyi Yenile');
    expect(api.cagrilar.last, 'yenile a@example.com 123456 yeni-1234');
    expect(find.text('aile oluştur.'), findsOneWidget);
  });

  testWidgets('Çıkış ve hesap silme girişe döndürür', (tester) async {
    const k = Kullanici(id: 1, resit: true, eposta: 'a@example.com', aileId: 1);
    final api = SahteApi(sakli: k);
    await girisiAc(tester, api);
    await dokun(tester, 'Ayarlar');
    await dokun(tester, 'Hesap ve gizlilik');
    await dokun(tester, 'Çıkış Yap');
    expect(api.cagrilar, ['cikis']);
    expect(find.text('merhaba,'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await girisiAc(tester, api);
    await dokun(tester, 'Ayarlar');
    await dokun(tester, 'Hesap ve gizlilik');
    await dokun(tester, 'Hesabımı sil');
    await tester.enterText(find.byKey(const Key('silSifre')), 'yanlis-123');
    await dokun(tester, 'Kalıcı Olarak Sil');
    expect(find.text('Şifre yanlış.'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('silSifre')), 'deneme-1234');
    await dokun(tester, 'Kalıcı Olarak Sil');
    expect(api.cagrilar, ['cikis', 'sil']);
    expect(find.text('merhaba,'), findsOneWidget);
  });

  testWidgets('Yetişkin kod oluşturur, kopyalar ve katılanı görür', (
    tester,
  ) async {
    final pano = <String>[];
    final paylasilan = <String>[];
    final mesajci = tester.binding.defaultBinaryMessenger;
    mesajci.setMockMethodCallHandler(SystemChannels.platform, (c) async {
      if (c.method == 'Clipboard.setData') {
        pano.add((c.arguments as Map)['text'] as String);
      }
      return null;
    });
    mesajci.setMockMethodCallHandler(const MethodChannel('sara/paylas'), (
      c,
    ) async {
      paylasilan.add(c.arguments as String);
      return null;
    });
    addTearDown(
      () => mesajci.setMockMethodCallHandler(SystemChannels.platform, null),
    );

    const ben = Kullanici(
      id: 1,
      resit: true,
      eposta: 'ben@example.com',
      rol: 'yetiskin',
      aileId: 1,
    );
    final api = SahteApi(sakli: ben)..uyeler = [ben];
    await girisiAc(tester, api);
    await dokun(tester, 'Aile');
    expect(find.text('Yetişkin (sen)'), findsOneWidget);
    await dokun(tester, 'Aile Kodu Oluştur');
    await dokun(tester, 'Çocuk');
    expect(api.cagrilar, ['davet cocuk']);
    expect(find.text('ABCD-EFGH'), findsOneWidget);
    expect(find.textContaining('14.12 saat 09.05'), findsOneWidget);
    await dokun(tester, 'Kodu kopyala');
    expect(pano, ['ABCD-EFGH']);
    await dokun(tester, 'Paylaş');
    expect(paylasilan.single, contains('ABCD-EFGH'));

    await tester.pump(AileKoduEkrani.denetimAraligi);
    expect(find.text('ABCD-EFGH'), findsOneWidget);
    api.uyeler = [
      ben,
      const Kullanici(
        id: 2,
        eposta: 'cocuk@example.com',
        rol: 'cocuk',
        aileId: 1,
      ),
    ];
    await tester.pump(AileKoduEkrani.denetimAraligi);
    await tester.pumpAndSettle();
    expect(find.text('cocuk ailene katıldı.'), findsOneWidget);
    expect(find.text('ailem.'), findsOneWidget);
    expect(find.text('cocuk'), findsOneWidget);
  });

  testWidgets('Aile yüklenemezse yeniden denenir', (tester) async {
    const ben = Kullanici(
      id: 1,
      resit: true,
      eposta: 'a@example.com',
      rol: 'cocuk',
      aileId: 1,
    );
    final api = SahteApi(sakli: ben)
      ..uyeler = [ben]
      ..aileHatasi = const ApiHatasi('baglanti', 'İnternet yok.');
    await girisiAc(tester, api);
    expect(find.text('İnternet yok.'), findsOneWidget);
    api.aileHatasi = null;
    await dokun(tester, 'Yeniden Dene');
    await dokun(tester, 'Aile');
    expect(find.text('Çocuk (sen)'), findsOneWidget);
  });

  testWidgets('Yaş sorulur, küçük yaştaki aile kuramaz', (tester) async {
    final api = SahteApi()..resit = null;
    await girisYap(tester, api);
    expect(find.text('ne zaman\ndoğdun?'), findsOneWidget);
    final alan = find.byKey(const Key('dogum'));
    for (final bozuk in ['31022010', '01012999', '0505']) {
      await tester.enterText(alan, bozuk);
      await dokun(tester, 'Devam Et');
      expect(find.text('Geçerli bir doğum tarihi gir.'), findsOneWidget);
    }
    await tester.enterText(alan, '07032015');
    expect(find.text('07.03.2015'), findsOneWidget);
    await dokun(tester, 'Devam Et');
    await dokun(tester, 'Düzelt');
    expect(api.cagrilar, ['giris']);
    await dokun(tester, 'Devam Et');
    await dokun(tester, 'Doğru');
    expect(api.cagrilar.last, 'yas 2015-03-07');
    expect(find.text('ailene katıl.'), findsOneWidget);
    expect(find.text('Devam Et'), findsNothing);
  });

  const cocuk = Kullanici(
    id: 2,
    eposta: 'cocuk@example.com',
    rol: 'cocuk',
    aileId: 1,
    resit: false,
    sure: Sure(gunlukDakika: 60, bugunDakika: 45),
  );

  testWidgets('Yetişkin süreyi ayarlar ve çocuğu çıkarır', (tester) async {
    final api = SahteApi(sakli: anne)..uyeler = [anne, cocuk];
    await girisiAc(tester, api);
    await dokun(tester, 'Aile');
    expect(find.text('Çocuk · bugün 45 dk / 1 sa'), findsOneWidget);
    await dokun(tester, 'cocuk');
    await dokun(tester, '1 sa 30 dk');
    expect(api.cagrilar, ['sure 2 90']);
    expect(find.text('Bugün: 45 dk / 1 sa 30 dk'), findsOneWidget);
    await dokun(tester, 'Özel…');
    await tester.enterText(find.byKey(const Key('Saat')), '1');
    await tester.enterText(find.byKey(const Key('Dakika')), '75');
    await dokun(tester, 'Kaydet');
    expect(find.text('1 dakika ile 24 saat arasında yaz.'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('Dakika')), '20');
    await dokun(tester, 'Kaydet');
    expect(api.cagrilar.last, 'sure 2 80');
    expect(find.text('Özel: 1 sa 20 dk'), findsOneWidget);
    await dokun(tester, '+10 dk');
    expect(api.cagrilar.last, 'sureEkle 2 10');
    await dokun(tester, 'Adını değiştir');
    await tester.enterText(find.byKey(const Key('yaziAlani')), 'Efe');
    await dokun(tester, 'Kaydet');
    expect(api.cagrilar.last, 'ad Efe 2');
    expect(find.text('Efe.'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    await dokun(tester, 'Aileden çıkar');
    await dokun(tester, 'Vazgeç');
    expect(api.cagrilar.length, 4);
    await dokun(tester, 'Aileden çıkar');
    await dokun(tester, 'Çıkar');
    expect(api.cagrilar.last, 'cikar 2');
    expect(find.text('ailem.'), findsOneWidget);
    expect(find.text('cocuk'), findsNothing);
  });

  testWidgets('Yetişkin aileden ayrılır', (tester) async {
    final api = SahteApi(sakli: anne)..uyeler = [anne];
    await girisiAc(tester, api);
    await dokun(tester, 'Ayarlar');
    await dokun(tester, 'Hesap ve gizlilik');
    await dokun(tester, 'Aileden ayrıl');
    await dokun(tester, 'Ayrıl');
    expect(api.cagrilar, ['ayril']);
    expect(find.text('aile oluştur.'), findsOneWidget);
  });

  testWidgets('Çocuk telefonunda izinler, kalan süre ve hesap', (tester) async {
    final izin = <String, Object>{
      'kullanilan': 45,
      for (final i in KorumaIzni.values) i.name: false,
    };
    final istenen = <String>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('sara/koruma'),
      (c) async {
        if (c.method == 'durum') return izin;
        istenen.add('${c.method} ${c.arguments}');
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        const MethodChannel('sara/koruma'),
        null,
      ),
    );
    final api = SahteApi(sakli: cocuk)..uyeler = [anne, cocuk];
    await girisiAc(tester, api);
    expect(find.text('Bugün 15 dk süren kaldı.'), findsOneWidget);
    expect(istenen, ['baslat {id: 2, cocuk: true}']);
    await dokun(tester, 'İzinleri Tamamla');
    await dokun(tester, KorumaIzni.silme.ad);
    expect(istenen.last, 'iste silme');
    for (final i in KorumaIzni.values) {
      izin[i.name] = i.gerekli;
    }
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    await dokun(tester, 'Devam Et');
    expect(find.text('İzinleri Tamamla'), findsNothing);

    await dokun(tester, 'Ek Süre İste');
    await dokun(tester, '30 dk');
    await tester.enterText(find.byKey(const Key('sebep')), 'Ödev');
    await dokun(tester, 'İste');
    expect(api.cagrilar, ['iste 30 Ödev']);
    expect(find.text('30 dakikalık isteğin yanıt bekliyor.'), findsOneWidget);
    expect(find.text('Ek Süre İste'), findsNothing);

    await dokun(tester, 'Ayarlar');
    await dokun(tester, 'Hesap ve gizlilik');
    expect(find.text('Çıkış Yap'), findsNothing);
    expect(find.text('Hesabımı sil'), findsNothing);

    // Yetişkin çıkarınca koruma bırakılır.
    api.sakli = const Kullanici(id: 2, eposta: 'c@example.com', resit: false);
    await tester.pageBack();
    await tester.pumpAndSettle();
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(istenen.last, 'birak 2');
    expect(find.text('ailene katıl.'), findsOneWidget);
  });

  testWidgets('Görev eklenir, yapılır ve yenilenme saati değişir', (
    tester,
  ) async {
    final api = SahteApi(sakli: anne)..uyeler = [anne, cocuk];
    await girisiAc(tester, api);
    await dokun(tester, 'Görevler');
    await dokun(tester, 'Görev Ekle');
    await dokun(tester, 'Ekle');
    expect(find.text('Görevi yaz.'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('gorev')), 'Odanı topla');
    await dokun(tester, 'cocuk');
    await dokun(tester, '15 dk');
    await dokun(tester, 'Ekle');
    expect(api.cagrilar, ['gorev Odanı topla 2 15']);
    expect(find.text('cocuk · ödül 15 dk'), findsOneWidget);
    // Başkasına atanan görevi yetişkin işaretleyemez.
    expect(tester.widget<Checkbox>(find.byType(Checkbox)).onChanged, isNull);
    api.gorevler = const [Gorev(id: 1, baslik: 'Çöpü at')];
    await dokun(tester, 'Ayarlar');
    expect(find.text('00.00'), findsOneWidget);
    await dokun(tester, 'Yenilenme saati');
    await dokun(tester, '06.00');
    expect(api.cagrilar.last, 'saat 6');
    expect(find.text('06.00'), findsOneWidget);
    await tester.pump(AnaKabuk.yenilemeAraligi);
    await tester.pumpAndSettle();
    await dokun(tester, 'Görevler');
    await tester.tap(find.byType(Checkbox));
    await tester.pumpAndSettle();
    expect(api.cagrilar.last, 'yap 1 true');
  });

  testWidgets('Yetişkin ana menüde istek ve görev yanıtlar, yardım çağırır', (
    tester,
  ) async {
    final api = SahteApi(sakli: anne)
      ..uyeler = [anne, cocuk]
      ..istekler = const [
        Istek(id: 4, uyeId: 2, dakika: 30, sebep: 'Ödev', durum: 'bekliyor'),
      ]
      ..gorevler = const [
        Gorev(
          id: 7,
          baslik: 'Odanı topla',
          odulDakika: 15,
          yapanId: 2,
          durum: 'bekliyor',
        ),
      ];
    await girisiAc(tester, api);
    await dokun(tester, 'Aile');
    expect(find.text('2'), findsOneWidget, reason: 'menüde bekleyen sayısı');
    await dokun(tester, 'Ana Menü');
    await dokun(tester, '30 dk Ver');
    await dokun(tester, 'Onayla');
    expect(api.cagrilar, ['yanitla 4 30', 'onayla 7 true']);
    await dokun(tester, 'Yardım çağır');
    await dokun(tester, 'Vazgeç');
    expect(api.cagrilar.length, 2);
    await dokun(tester, 'Yardım çağır');
    await dokun(tester, 'Gönder');
    expect(api.cagrilar.last, 'imdat');
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byTooltip('Bildirimler'));
    await tester.tap(find.byTooltip('Bildirimler'));
    await tester.pumpAndSettle();
    expect(find.text('Efe "Ev" bölgesine girdi.'), findsOneWidget);
    expect(find.text('Güvenli bölge · 5 dk önce'), findsOneWidget);
  });

  testWidgets('Konum ancak açık rızayla paylaşılır, bölge eklenir', (
    tester,
  ) async {
    final simdi = DateTime.now();
    final api = SahteApi(sakli: anne)
      ..uyeler = [
        anne,
        Kullanici(
          id: 2,
          eposta: 'cocuk@example.com',
          ad: 'Efe',
          rol: 'cocuk',
          aileId: 1,
          konumAcik: true,
          pil: Pil(yuzde: 12, zaman: simdi),
          konum: Konum(
            enlem: 39.925,
            boylam: 32.837,
            dogruluk: 10,
            bolge: 'Okul',
            zaman: simdi.subtract(const Duration(minutes: 8)),
          ),
        ),
      ];
    await girisiAc(tester, api);
    await dokun(tester, 'Harita');
    expect(find.text('Okul · son güncelleme 8 dk önce'), findsOneWidget);
    expect(find.text('%12'), findsOneWidget);

    await dokun(tester, 'Konumunu ailenle paylaş');
    final paylas = find.widgetWithText(FilledButton, 'Konumumu Paylaş');
    expect(tester.widget<FilledButton>(paylas).onPressed, isNull);
    await tester.ensureVisible(find.byType(Checkbox));
    await tester.tap(find.byType(Checkbox));
    await tester.pump();
    await dokun(tester, 'Konumumu Paylaş');
    expect(api.cagrilar, ['konum true 1 null']);

    await tester.drag(find.byType(ListView), const Offset(0, -600));
    await tester.pumpAndSettle();
    await dokun(tester, 'Güvenli Bölge Ekle');
    await dokun(tester, 'Ekle');
    expect(find.text('Bölgeye bir ad ver.'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('bolgeAdi')), 'Ev');
    await dokun(tester, 'Ekle');
    expect(api.cagrilar.last, 'bolge Ev 39.925 32.837 150');
    expect(find.text('Ev · 150 m'), findsOneWidget);
  });

  group('Ayarlar', () {
    const kanal = MethodChannel('sara/tercihler');
    late Map<String, String> sakli;

    setUp(() {
      sakli = {};
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(kanal, (c) async {
            if (c.method == 'oku') return sakli;
            final m = c.arguments as Map;
            sakli[m['ad'] as String] = m['deger'] as String;
            return null;
          });
    });
    tearDown(() async {
      sakli = {};
      await Tercihler.tek.oku();
      Renkler.temaSec(RenkSecimi.mavi, koyu: false);
    });

    testWidgets('tema ve renk hemen uygulanır, saklanır', (tester) async {
      await girisiAc(tester, SahteApi(sakli: anne)..uyeler = [anne]);
      await dokun(tester, 'Ayarlar');
      Color zemin() => tester
          .widgetList<Scaffold>(find.byType(Scaffold))
          .last
          .backgroundColor!;
      final acik = zemin();
      await dokun(tester, 'Koyu');
      expect(sakli['tema'], 'koyu');
      expect(Renkler.koyu, isTrue);
      expect(zemin(), isNot(acik));
      await tester.tap(find.bySemanticsLabel('Yeşil').first);
      await tester.pumpAndSettle();
      expect(sakli['renk'], 'yesil');
      expect(
        tester.widget<Text>(find.text('ayarlar.')).style!.color,
        RenkSecimi.yesil.koyu,
      );
      await dokun(tester, 'Telefon gibi');
      tester.platformDispatcher.platformBrightnessTestValue = Brightness.light;
      addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
      await tester.pumpAndSettle();
      expect(zemin(), acik);
      await dokun(tester, 'Büyük yazı');
      expect(sakli['buyuk_yazi'], '1');
    });

    testWidgets('bildirim ve ana ekran seçimleri', (tester) async {
      final api = SahteApi(sakli: anne)..uyeler = [anne, cocuk];
      await girisiAc(tester, api);
      expect(find.text('Çocukların ekran süresi'), findsOneWidget);
      await dokun(tester, 'Ayarlar');
      await dokun(tester, 'Ek süre');
      expect(sakli['kapali_bildirimler'], 'istek,yanit');
      await dokun(tester, 'Pil uyarıları');
      await dokun(tester, 'Ek süre');
      expect(sakli['kapali_bildirimler'], 'pil');
      await dokun(tester, 'Uygulama süreleri');
      await dokun(tester, 'Ailenin adı');
      await tester.enterText(find.byKey(const Key('yaziAlani')), 'Uçarlar');
      await dokun(tester, 'Kaydet');
      expect(api.cagrilar, ['aileAdi Uçarlar']);
      expect(find.text('Uçarlar'), findsOneWidget);
      await dokun(tester, 'Ana Menü');
      expect(find.text('Çocukların ekran süresi'), findsNothing);
    });

    test('sürüm pubspec ile aynıdır', () {
      expect(
        File('pubspec.yaml').readAsStringSync(),
        contains('version: ${AyarlarSayfasi.surum}+'),
      );
    });
  });

  testWidgets('Ana ekranda çocuğun uygulama süreleri görünür', (tester) async {
    // Taşma varsa test kalır.
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 1.5;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    Kullanici cocuklu(List<UygulamaSuresi>? l) => Kullanici(
      id: 2,
      eposta: 'cocuk@example.com',
      ad: 'Efe',
      rol: 'cocuk',
      aileId: 1,
      resit: false,
      sure: Sure(
        gunlukDakika: 120,
        bugunDakika: 75,
        koruma: true,
        sonBildirim: DateTime.now(),
        uygulamalar: l,
      ),
    );
    final api = SahteApi(sakli: anne)
      ..uyeler = [
        anne,
        cocuklu([
          for (var i = 6; i > 0; i--)
            UygulamaSuresi(paket: 'a.p$i', ad: 'Uygulama $i', dakika: i * 5),
        ]),
      ];
    await girisiAc(tester, api);
    expect(find.text('1 sa 15 dk'), findsOneWidget);
    expect(find.text('Uygulama 6'), findsOneWidget);
    expect(find.text('30 dk'), findsOneWidget);
    expect(find.text('Uygulama 2'), findsNothing);
    await dokun(tester, '2 uygulama daha');
    expect(find.text('Uygulama 1'), findsOneWidget);
    await tester.pageBack();
    api.uyeler = [anne, cocuklu(null)];
    await tester.pumpAndSettle();
    await tester.pump(AnaKabuk.yenilemeAraligi);
    await tester.pumpAndSettle();
    expect(find.textContaining('henüz gelmedi'), findsOneWidget);
  });

  testWidgets('Çocuğa uygulama sürelerinin görüleceği önce bildirilir', (
    tester,
  ) async {
    var bilindi = false;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('sara/koruma'),
      (c) async {
        if (c.method == 'uygulamaBildir') bilindi = true;
        return c.method == 'durum'
            ? {
                'kullanilan': 45,
                'uygulamaBilindi': bilindi,
                for (final i in KorumaIzni.values) i.name: true,
              }
            : null;
      },
    );
    await girisiAc(tester, SahteApi(sakli: cocuk)..uyeler = [anne, cocuk]);
    await dokun(tester, 'Anladım');
    expect(bilindi, isTrue);
    expect(find.text('Anladım'), findsNothing);
  });

  test('Harita noktası dünya koordinatına gidip geri döner', () {
    const n = Nokta(41.0082, 28.9784);
    final g = Nokta.dunyadan(n.dunya);
    expect(g.enlem, closeTo(n.enlem, 1e-9));
    expect(g.boylam, closeTo(n.boylam, 1e-9));
    // İstanbul, 10. kademede bilinen döşeme.
    expect((n.dunya.dx * 1024).floor(), 594);
    expect((n.dunya.dy * 1024).floor(), 383);
  });

  group('Sara Connect', () {
    const kanal = MethodChannel('sara/connect');
    late List<String> istenen;

    Map<String, Object?> durum({
      List<Map<String, Object?>> yakin = const [],
      List<String> yeniler = const [],
      Map<String, Object?>? oturum,
      bool izin = true,
    }) => {
      'destek': true,
      'izin': izin,
      'bluetooth': true,
      'acik': true,
      'yakin': yakin,
      'yeniler': yeniler,
      'oturum': oturum,
    };

    Future<void> gelsin(WidgetTester tester, Map<String, Object?> d) async {
      await tester.binding.defaultBinaryMessenger.handlePlatformMessage(
        kanal.name,
        kanal.codec.encodeMethodCall(MethodCall('durum', d)),
        (_) {},
      );
      // Belirsiz ilerleme çubuğu hiç durmadığı için pumpAndSettle kullanılmaz.
      for (var i = 0; i < 5; i++) {
        await tester.pump(const Duration(milliseconds: 200));
      }
    }

    Future<void> bas(WidgetTester tester, String yazi) async {
      await tester.ensureVisible(find.text(yazi));
      await tester.tap(find.text(yazi));
      for (var i = 0; i < 5; i++) {
        await tester.pump(const Duration(milliseconds: 200));
      }
    }

    setUp(() {
      istenen = [];
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(kanal, (c) async {
            if (c.method == 'durum') return durum();
            istenen.add('${c.method} ${c.arguments}');
            return null;
          });
      addTearDown(() {
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(kanal, null);
        Connect.tek.value = null;
      });
    });

    testWidgets('yakındaki yeni telefon sorulur ve kodla eklenir', (
      tester,
    ) async {
      final api = SahteApi(sakli: anne)..uyeler = [anne, cocuk];
      await girisiAc(tester, api);
      expect(
        istenen,
        contains('uyeler {uyeler: {1: anne, 2: cocuk}, yetiskin: true}'),
      );
      await gelsin(tester, durum(yeniler: ['ab12']));
      expect(find.text('Bunu siz mi kurmaya çalışıyorsunuz?'), findsOneWidget);
      await bas(tester, 'Hayır');
      await gelsin(tester, durum(yeniler: ['ab12']));
      expect(find.text('Bunu siz mi kurmaya çalışıyorsunuz?'), findsNothing);

      await gelsin(tester, durum(yeniler: ['cd34']));
      await bas(tester, 'Evet, Aileme Ekle');
      expect(istenen, contains('ekle cd34'));
      await gelsin(
        tester,
        durum(oturum: {'tur': 'ekle', 'asama': 'kod', 'kod': '0482'}),
      );
      expect(find.text('0482'), findsOneWidget);
      expect(api.cagrilar, isEmpty, reason: 'onaysız davet oluşturulmaz');
      await bas(tester, 'Çocuk');
      expect(api.cagrilar, ['davet cocuk']);
      expect(istenen.last, 'yanit ABCDEFGH');
    });

    testWidgets('yan yana olunca haber verir, dosya gönderir ve alır', (
      tester,
    ) async {
      final api = SahteApi(sakli: anne)..uyeler = [anne, cocuk];
      await girisiAc(tester, api);
      await gelsin(
        tester,
        durum(
          yakin: [
            {'id': 2, 'yanYana': false},
          ],
        ),
      );
      expect(find.textContaining('yan yanasınız!'), findsNothing);
      final yanYana = durum(
        yakin: [
          {'id': 2, 'yanYana': true},
        ],
      );
      await gelsin(tester, yanYana);
      await bas(tester, 'cocuk ile yan yanasınız!');
      await gelsin(tester, yanYana);
      await bas(tester, 'Dosya gönder');
      expect(istenen.last, 'dosyaSec 2');
      await gelsin(
        tester,
        durum(
          oturum: {
            'tur': 'gonder',
            'asama': 'aktariliyor',
            'uye': 2,
            'dosya': 'resim.jpg',
            'boyut': 2097152,
            'gecen': 1048576,
          },
        ),
      );
      expect(find.text('1,0 MB / 2,0 MB'), findsOneWidget);
      await tester.pageBack();
      for (var i = 0; i < 5; i++) {
        await tester.pump(const Duration(milliseconds: 200));
      }

      // Gelen dosya hangi sayfada olursa olsun sorulur.
      final gelen = durum(
        oturum: {
          'tur': 'al',
          'asama': 'soru',
          'uye': 2,
          'dosya': 'ödev.pdf',
          'boyut': 2048,
        },
      );
      await gelsin(tester, gelen);
      expect(find.text('sara connect.'), findsOneWidget);
      // Açılan sayfa durumu yeniden okur; telefondaki gerçek durum yine budur.
      await gelsin(tester, gelen);
      expect(
        find.text('cocuk sana dosya gönderiyor: ödev.pdf (2 KB)'),
        findsOneWidget,
      );
      await bas(tester, 'Kabul Et');
      expect(istenen.last, 'yanit kabul');
    });

    testWidgets('yeni telefon gelen davetle aileye katılır', (tester) async {
      final api = SahteApi();
      await girisYap(tester, api);
      await bas(tester, 'Yakındaki Telefonla Katıl');
      expect(istenen, contains('yeni true'));
      await gelsin(
        tester,
        durum(oturum: {'tur': 'katil', 'asama': 'kod', 'kod': '7310'}),
      );
      expect(find.text('Aileye Katıl'), findsNothing);
      await gelsin(
        tester,
        durum(
          oturum: {
            'tur': 'katil',
            'asama': 'bitti',
            'kod': '7310',
            'davet': 'ABCDEFGH',
            'kimden': 'Anne',
          },
        ),
      );
      expect(find.textContaining('Anne seni ailesine ekliyor'), findsOneWidget);
      await bas(tester, 'Aileye Katıl');
      expect(api.cagrilar.last, 'katil ABCDEFGH');
      expect(istenen, contains('yeni false'));
    });
  });

  testWidgets('Sayfa ekranı kaplar, yazılar çubukların altında kalmaz', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    tester.view.padding = const FakeViewPadding(top: 40, bottom: 48);
    addTearDown(tester.view.reset);
    await girisiAc(tester);
    expect(tester.getSize(find.byType(Scaffold)), const Size(360, 640));
    final kaydir = find.byType(SingleChildScrollView);
    expect(tester.getTopLeft(kaydir).dy, 40);
    expect(tester.getBottomLeft(kaydir).dy, 640);
    await tester.drag(kaydir, const Offset(0, -2000));
    await tester.pumpAndSettle();
    final son = find.text('Kullanım Koşulları');
    expect(tester.getBottomLeft(son).dy, lessThanOrEqualTo(592));
  });

  testWidgets('Küçük ekranda ve büyük yazıda taşma olmaz', (tester) async {
    tester.view.physicalSize = const Size(320, 480);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 1.5;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    await girisYap(tester);
    await dokun(tester, 'Devam Et');
    for (final m in ['Görevler', 'Harita', 'Aile']) {
      await dokun(tester, m);
    }
    await dokun(tester, 'Aile Kodu Oluştur');
    await dokun(tester, 'Yetişkin');
    expect(find.text('ABCD-EFGH'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await dokun(tester, 'Ayarlar');
    await dokun(tester, 'Giriş güvenliği');
    await dokun(tester, 'Doğrulama uygulaması');
    await tester.enterText(
      find.byKey(const Key('ikiAdimSifre')),
      'deneme-1234',
    );
    await dokun(tester, 'Başla');
    await tester.enterText(find.byKey(const Key('ikiAdimKod')), '123456');
    await dokun(tester, 'Aç');
    await dokun(tester, 'Sakladım, bitir');
    await tester.pageBack();
    await tester.pumpAndSettle();
    await dokun(tester, 'Hesap ve gizlilik');
    await dokun(tester, 'Hesabımı sil');
    await dokun(tester, 'Vazgeç');
    await dokun(tester, 'Çıkış Yap');
    await dokun(tester, 'Şifremi unuttum');
    await tester.enterText(
      find.byKey(const Key('sifirlaEposta')),
      'a@example.com',
    );
    await dokun(tester, 'Kod Gönder');
    expect(tester.takeException(), isNull);
  });
}
