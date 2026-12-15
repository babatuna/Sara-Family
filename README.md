# Sara Family

Sara Security'nin aile uygulaması Sara Family'nin **arayüz sürümü**. Flutter ile yazıldı.

Bu depo uygulamanın görünen yüzünü içerir: giriş ve kayıt ekranları, aile sayfası,
görevler, harita görünümü, ayarlar, temalar ve efektler.

## Veri

Bu vitrin sürümü **hiçbir veri toplamaz, saklamaz ve aktarmaz**. Sunucuya bağlanmaz,
internet izni yoktur, reklam veya analiz aracı içermez. Yalnızca tema gibi görünüm
tercihleri telefonun içinde kalır.

## Bu sürümde olmayanlar

Bu açık sürüm **hiçbir sunucuya bağlanmaz**. Giriş, kayıt ve aile işlemleri
"Bu açık sürüm sunucuya bağlanmaz" uyarısıyla durur. Şunların ekranları olsa da çalışan kısımları bu depoda yer almaz:

- Sunucu (API ve veritabanı)
- Ekran süresi sınırı, uygulama süreleri ve silme koruması
- Arka planda konum paylaşımı ve güvenli bölgeler
- Sara Connect (Bluetooth ile telefon ekleme ve dosya gönderme)
- Google ile giriş

Uygulamanın tamamı için: https://sarasecurity.com.tr

## Çalıştırma

    flutter pub get
    flutter test
    flutter run

## Lisans

Tüm hakları saklıdır. Kod yalnızca incelemek için açıktır, ayrıntı için `LICENSE`.
