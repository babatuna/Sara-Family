/// Sunucunun döndürdüğü veya bağlantı sırasında oluşan, kullanıcıya
/// gösterilebilecek hata.
class ApiHatasi implements Exception {
  const ApiHatasi(this.kod, this.mesaj, [this.veri = const {}]);

  final String kod;
  final String mesaj;

  /// Devam etmek için gereken bilgiler: 'bilet' veya 'eposta'.
  final Map<String, dynamic> veri;

  @override
  String toString() => 'ApiHatasi($kod)';
}

class Kullanici {
  const Kullanici({
    required this.id,
    required this.eposta,
    this.ad,
    this.rol,
    this.aileId,
    this.resit,
    this.sure,
    this.pil,
    this.konum,
    this.konumAcik = false,
    this.konumSorunu,
    this.ikiAdim = false,
    this.google = false,
    this.sifreli = true,
  });

  factory Kullanici.json(Map<String, dynamic> j) => Kullanici(
    id: j['id'] as int,
    eposta: j['eposta'] as String,
    ad: j['ad'] as String?,
    rol: j['rol'] as String?,
    aileId: j['aile_id'] as int?,
    resit: j['resit'] as bool?,
    sure: switch (j['sure']) {
      final Map<String, dynamic> s => Sure.json(s),
      _ => null,
    },
    pil: switch (j['pil']) {
      final Map<String, dynamic> p => Pil.json(p),
      _ => null,
    },
    konum: switch (j['konum']) {
      final Map<String, dynamic> k => Konum.json(k),
      _ => null,
    },
    konumAcik: j['konum_acik'] as bool? ?? false,
    konumSorunu: j['konum_sorunu'] as String?,
    ikiAdim: j['iki_adim'] as bool? ?? false,
    google: j['google'] as bool? ?? false,
    sifreli: j['sifreli'] as bool? ?? true,
  );

  final int id;
  final String eposta;
  final String? ad;
  final String? rol;
  final int? aileId;

  /// 18 yaşını doldurmuş mu? Doğum tarihi girilmediyse ve aile listesindeki
  /// üyelerde null olur.
  final bool? resit;

  /// Aile listesindeki çocukların ekran süresi.
  final Sure? sure;

  /// Telefonun son bilinen pili.
  final Pil? pil;

  /// Son konum. Paylaşım kapalıysa veya henüz gelmediyse null.
  final Konum? konum;
  final bool konumAcik;

  /// Telefon konumu gönderemiyorsa nedeni: 'izin', 'arkaplan', 'servis' veya
  /// 'alinamadi'.
  final String? konumSorunu;

  /// Doğrulama uygulaması açık mı? Bu üçü yalnızca kişinin kendisinde dolar.
  final bool ikiAdim;
  final bool google;

  /// Google ile açılan hesabın şifresi olmayabilir.
  final bool sifreli;

  /// İsim yazılmadıysa e-postanın başı.
  String get gorunenAd => ad ?? eposta.split('@').first;

  bool get yetiskin => rol == 'yetiskin';
  bool get cocuk => rol == 'cocuk';
}

class Pil {
  const Pil({required this.yuzde, this.sarj = false, required this.zaman});

  factory Pil.json(Map<String, dynamic> j) => Pil(
    yuzde: j['yuzde'] as int,
    sarj: j['sarj'] as bool,
    zaman: DateTime.parse(j['zaman'] as String),
  );

  final int yuzde;
  final bool sarj;
  final DateTime zaman;
}

class Konum {
  const Konum({
    required this.enlem,
    required this.boylam,
    required this.dogruluk,
    required this.zaman,
    this.bolge,
  });

  factory Konum.json(Map<String, dynamic> j) => Konum(
    enlem: (j['enlem'] as num).toDouble(),
    boylam: (j['boylam'] as num).toDouble(),
    dogruluk: j['dogruluk'] as int,
    zaman: DateTime.parse(j['zaman'] as String),
    bolge: j['bolge'] as String?,
  );

  final double enlem;
  final double boylam;

  /// Metre.
  final int dogruluk;
  final DateTime zaman;

  /// İçinde bulunduğu güvenli bölgenin adı.
  final String? bolge;
}

class Bolge {
  const Bolge({
    required this.id,
    required this.ad,
    required this.enlem,
    required this.boylam,
    required this.yaricap,
  });

  factory Bolge.json(Map<String, dynamic> j) => Bolge(
    id: j['id'] as int,
    ad: j['ad'] as String,
    enlem: (j['enlem'] as num).toDouble(),
    boylam: (j['boylam'] as num).toDouble(),
    yaricap: j['yaricap'] as int,
  );

  final int id;
  final String ad;
  final double enlem;
  final double boylam;

  /// Metre.
  final int yaricap;
}

/// Bir çocuğun günlük ekran süresi.
class Sure {
  const Sure({
    this.gunlukDakika,
    this.ekDakika = 0,
    this.bugunDakika = 0,
    this.koruma = false,
    this.sonBildirim,
    this.uygulamalar,
  });

  factory Sure.json(Map<String, dynamic> j) => Sure(
    gunlukDakika: j['gunluk_dakika'] as int?,
    ekDakika: j['ek_dakika'] as int? ?? 0,
    bugunDakika: j['bugun_dakika'] as int,
    koruma: j['koruma'] as bool,
    sonBildirim: switch (j['son_bildirim']) {
      final String s => DateTime.parse(s),
      _ => null,
    },
    uygulamalar: switch (j['uygulamalar']) {
      final List<dynamic> l => [
        for (final u in l) UygulamaSuresi.json(u as Map<String, dynamic>),
      ],
      _ => null,
    },
  );

  /// null ise sınır yoktur.
  final int? gunlukDakika;

  /// Yalnızca bugün için kazanılan ek süre.
  final int ekDakika;

  /// Ek süreyle birlikte bugünkü sınır.
  int? get bugunSinir => switch (gunlukDakika) {
    null => null,
    final g => g + ekDakika,
  };
  final int bugunDakika;

  /// Çocuğun telefonunda gereken izinlerin hepsi açık mı?
  final bool koruma;

  /// Çocuğun telefonundan gelen son haber.
  final DateTime? sonBildirim;

  /// Bugün kullanılan uygulamalar, çoktan aza. Henüz bildirilmediyse null.
  final List<UygulamaSuresi>? uygulamalar;
}

class UygulamaSuresi {
  const UygulamaSuresi({
    required this.paket,
    required this.ad,
    required this.dakika,
  });

  factory UygulamaSuresi.json(Map<String, dynamic> j) => UygulamaSuresi(
    paket: j['paket'] as String,
    ad: j['ad'] as String,
    dakika: j['dakika'] as int,
  );

  final String paket;
  final String ad;
  final int dakika;
}

class Aile {
  const Aile({
    required this.ad,
    required this.uyeler,
    this.bolgeler = const [],
    this.yenilenmeSaati = 0,
  });

  factory Aile.json(Map<String, dynamic> j) => Aile(
    ad: j['ad'] as String,
    uyeler: [
      for (final u in j['uyeler'] as List)
        Kullanici.json(u as Map<String, dynamic>),
    ],
    bolgeler: [
      for (final b in j['bolgeler'] as List? ?? const [])
        Bolge.json(b as Map<String, dynamic>),
    ],
    yenilenmeSaati: j['yenilenme_saati'] as int? ?? 0,
  );

  final String ad;
  final List<Kullanici> uyeler;

  /// Güvenli bölgeler.
  final List<Bolge> bolgeler;

  /// Günlük sürelerin ve görevlerin yenilendiği saat (0-23).
  final int yenilenmeSaati;

  Kullanici? uye(int? id) => uyeler.where((u) => u.id == id).firstOrNull;
}

/// Her gün yinelenen aile görevi ve bugünkü durumu.
class Gorev {
  const Gorev({
    required this.id,
    required this.baslik,
    this.atananId,
    this.odulDakika = 0,
    this.yapanId,
    this.durum,
  });

  factory Gorev.json(Map<String, dynamic> j) => Gorev(
    id: j['id'] as int,
    baslik: j['baslik'] as String,
    atananId: j['atanan_id'] as int?,
    odulDakika: j['odul_dakika'] as int,
    yapanId: j['yapan_id'] as int?,
    durum: j['durum'] as String?,
  );

  final int id;
  final String baslik;

  /// null ise görevi herkes yapabilir.
  final int? atananId;

  /// Onaylanınca çocuğa verilen ek süre.
  final int odulDakika;
  final int? yapanId;
  final String? durum;

  bool get onayBekliyor => durum == 'bekliyor';
  bool get tamam => durum == 'tamam';
}

/// Çocuğun ek süre isteği.
class Istek {
  const Istek({
    required this.id,
    required this.uyeId,
    required this.dakika,
    this.sebep,
    required this.durum,
  });

  factory Istek.json(Map<String, dynamic> j) => Istek(
    id: j['id'] as int,
    uyeId: j['uye_id'] as int,
    dakika: j['dakika'] as int,
    sebep: j['sebep'] as String?,
    durum: j['durum'] as String,
  );

  final int id;
  final int uyeId;
  final int dakika;
  final String? sebep;
  final String durum;

  bool get bekliyor => durum == 'bekliyor';
}

/// Bugünün görevleri ve ek süre istekleri (yeniden eskiye).
class Gunluk {
  const Gunluk({this.gorevler = const [], this.istekler = const []});

  factory Gunluk.json(Map<String, dynamic> j) => Gunluk(
    gorevler: [
      for (final g in j['gorevler'] as List)
        Gorev.json(g as Map<String, dynamic>),
    ],
    istekler: [
      for (final i in j['istekler'] as List)
        Istek.json(i as Map<String, dynamic>),
    ],
  );

  final List<Gorev> gorevler;
  final List<Istek> istekler;
}

class Bildirim {
  const Bildirim({
    required this.tur,
    required this.baslik,
    required this.metin,
    required this.zaman,
  });

  factory Bildirim.json(Map<String, dynamic> j) => Bildirim(
    tur: j['tur'] as String,
    baslik: j['baslik'] as String,
    metin: j['metin'] as String,
    zaman: DateTime.parse(j['zaman'] as String),
  );

  final String tur;
  final String baslik;
  final String metin;
  final DateTime zaman;
}

/// Aileye katılmak için tek kullanımlık kod.
class Davet {
  const Davet({required this.kod, required this.rol, required this.son});

  factory Davet.json(Map<String, dynamic> j) => Davet(
    kod: j['kod'] as String,
    rol: j['rol'] as String,
    son: DateTime.parse(j['son_gecerlilik'] as String),
  );

  final String kod;
  final String rol;
  final DateTime son;

  bool get yetiskin => rol == 'yetiskin';

  /// Kolay okunsun diye ortadan bölünmüş hali: ABCD-EFGH.
  String get gorunenKod {
    final orta = kod.length ~/ 2;
    return '${kod.substring(0, orta)}-${kod.substring(orta)}';
  }
}

/// Hesabın açık olduğu bir telefon.
class Oturum {
  const Oturum({
    required this.id,
    this.cihaz,
    required this.zaman,
    this.bu = false,
  });

  factory Oturum.json(Map<String, dynamic> j) => Oturum(
    id: j['id'] as int,
    cihaz: j['cihaz'] as String?,
    zaman: DateTime.parse(j['zaman'] as String),
    bu: j['bu'] as bool,
  );

  final int id;
  final String? cihaz;

  /// Son kullanılma.
  final DateTime zaman;

  /// Bu telefon mu?
  final bool bu;
}

/// Oturum anahtarının cihazda saklandığı yer.
abstract interface class AnahtarDeposu {
  Future<String?> oku();
  Future<void> yaz(String? anahtar);
}

/// Uygulamanın kullandığı sunucu işlemleri.
abstract interface class Api {
  /// Saklı oturum geçerliyse kullanıcıyı, oturum yoksa null döndürür.
  Future<Kullanici?> oturum();
  Future<Kullanici> giris(String eposta, String sifre);

  /// Doğrulama uygulaması açık hesapta girişin ikinci adımı. [bilet],
  /// 'iki_adim' hatasıyla gelir.
  Future<Kullanici> girisKod(String bilet, String kod);

  /// Yeni hesap için e-postaya altı haneli kod gönderir.
  Future<void> kayitKodu(String eposta, String sifre);

  /// [kosullar], kabul edilen Kullanım Koşulları'nın sürümüdür.
  Future<Kullanici> kayit(
    String eposta,
    String sifre,
    String kosullar,
    String kod,
  );

  /// Tarayıcıda açılacak Google giriş adresini verir.
  Future<String> googleBasla(String sinav);

  /// Yeni hesapta [kosullar], şifreli hesabı bağlarken [sifre] gerekir.
  Future<Kullanici> googleBitir(
    String kod,
    String dogrulayici, {
    String? kosullar,
    String? sifre,
  });

  /// Doğrulama uygulamasına eklenecek anahtar ve adres.
  Future<({String gizli, String adres})> ikiAdimKur(String sifre);

  /// Uygulamadaki ilk kodla açar, kurtarma kodlarını döndürür.
  Future<List<String>> ikiAdimAc(String kod);
  Future<void> ikiAdimKapat(String kod);
  Future<List<Oturum>> oturumlar();

  /// [id] verilmezse bu telefon dışındaki bütün oturumları kapatır.
  Future<List<Oturum>> oturumKapat([int? id]);

  /// Hesap varsa e-postasına şifre yenileme kodu gönderir.
  Future<void> sifreUnuttum(String eposta);

  /// Kodla yeni şifreyi kaydeder ve oturum açar.
  Future<Kullanici> sifreYenile(String eposta, String kod, String sifre);
  Future<void> cikis();
  Future<void> hesapSil(String sifre);
  Future<void> aileOlustur();
  Future<void> aileyeKatil(String kod);
  Future<Aile> aile();

  /// [rol] 'cocuk' veya 'yetiskin' olur.
  Future<Davet> davetOlustur(String rol);

  /// Doğum tarihini kaydeder. Yalnızca bir kez yapılabilir.
  Future<Kullanici> yasKaydet(DateTime dogum);

  /// Yetişkini aileden çıkarır. Çocuklar kendileri ayrılamaz.
  Future<Kullanici> ailedenAyril();
  Future<Aile> uyeCikar(int uyeId);

  /// [dakika] null ise sınır kalkar.
  Future<Aile> sureAyarla(int uyeId, int? dakika);

  /// Kendi ismini, [uyeId] verilirse bir çocuğunkini yazar.
  Future<void> adYaz(String ad, {int? uyeId});
  Future<Aile> saatYaz(int saat);
  Future<Aile> aileAdiYaz(String ad);

  /// Açarken [riza], onaylanan konum rızası metninin sürümüdür. [uyeId] ile
  /// yetişkin, çocuğun paylaşımını yalnızca kapatabilir.
  Future<Aile> konumPaylas(bool acik, {String? riza, int? uyeId});
  Future<Aile> bolgeEkle(String ad, double enlem, double boylam, int yaricap);
  Future<Aile> bolgeSil(int id);
  Future<Gunluk> gunluk();
  Future<Gunluk> gorevEkle(String baslik, {int? atananId, int odulDakika = 0});
  Future<Gunluk> gorevSil(int id);
  Future<Gunluk> gorevYap(int id, bool yapildi);
  Future<Gunluk> gorevOnayla(int id, bool onay);
  Future<Gunluk> sureIste(int dakika, String sebep);

  /// [dakika] 0 ise istek reddedilir.
  Future<Gunluk> sureYanitla(int id, int dakika);
  Future<Aile> sureEkle(int uyeId, int dakika);

  /// Ailedeki herkese yardım çağrısı gönderir.
  Future<void> imdat();
  Future<List<Bildirim>> bildirimler();
}

/// Açık sürüm: hiçbir sunucuya bağlanmaz. Kayıtlı oturum yoktur, diğer
/// her işlem açıklayıcı bir hatayla biter.
class CevrimdisiApi implements Api {
  const CevrimdisiApi();

  static const hata = ApiHatasi(
    'acik_surum',
    'Bu açık sürüm sunucuya bağlanmaz. Uygulamanın tamamı için Sara Security ile iletişime geç.',
  );

  @override
  Future<Kullanici?> oturum() async => null;

  @override
  dynamic noSuchMethod(Invocation invocation) => Future<Never>.error(hata);
}
