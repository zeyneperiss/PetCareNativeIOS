# PetCare — Doğrulama Notları

## 9 Aralık 2026 — GitHub için durum kaydı

- Kaynakta Firebase Auth 13.0.1, istemci yapılandırması ve hesap akışları bulunmaktadır. Aşağıdaki 20 Ekim kişisel kullanım sonuçları Firebase kodu eklenmeden önceki sürüme aittir; güncel hesap akışının geçtiği anlamına gelmez.
- Firebase entegrasyonundan sonra 20 Ekim'de derleme ve Simulator açılışı başarılıydı. Hesap UI testinin son sonucu doğrulanamadı. Yeni başarı sayısı veya yayına hazır beyanı yoktur.
- Güncel kaynakta 14 unit test ve 4 UI testi bulunur. Bunların tamamının güncel revizyonda geçtiği doğrulanmadı.
- GitHub hazırlığında uygulama kodu değiştirilmedi; testler yeniden çalıştırılmadı. Kurulum belgeleri ve Git dışında tutulacak dosya kuralları güncellendi.
- Normal kişisel/işletme UI testleri Debug modunda hesap ekranını atlayıp ayrı test deposunu kullanır. Xcode Test Navigator üzerinden AccountUITests hariç tutularak bu testler bağımsız çalıştırılabilir.
- AccountUITests, gerçek Firebase iOS SDK'sının `127.0.0.1:9099` adresindeki Auth emülatörüne bağlandığı tek bir uçtan uca test içerir. Kayıt, doğrulama, iki hesapta veri ayrımı, yeniden açılış, şifre sıfırlama ve hesap silmeyi kontrol etmek üzere yazılmıştır; geçtiği henüz doğrulanmadı.
- Bu entegrasyon testi öncesinde proje kökünde `firebase emulators:start --only auth --project demo-petcare --config DevTools/Firebase/firebase.json` çalıştırılmalıdır. Firebase CLI yalnızca bu geliştirme testi için gerekir. Test, test alan adları ve yerel doğrulama bağlantıları kullanır.
- Yerel Firebase yapılandırması Git'e dahil edilmez. Yeni bir kopyada derleme öncesinde FIREBASE_KURULUM.md adımları tamamlanmalıdır.

Aşağıdaki bölümler tarihsel kayıttır; o günün sürümünü anlatır.

## 20 Ekim 2026 — Bağımsız kişisel kullanım

- iPhone 16 / iOS 18.3.1: 11 unit + 3 UI, toplam 14 test geçti; 0 başarısız. Sonuç: `test_sim_2026-10-20T16-47-58-474Z_pid5410_78e0ce80.xcresult`.
- iPhone SE (3. nesil) / iOS 18.3.1: kişisel kullanımın uçtan uca UI testi ayrıca geçti. Sonuç: `test_sim_2026-10-20T16-50-47-637Z_pid5410_bcc46de7.xcresult`.
- İşletme akışları: müşteri → hayvan → bakım → yeniden açılışta kalıcılık ve müşteri düzenlemesini iptal etme tekrar doğrulandı.
- Kişisel akış: boş kurulumda alan seçimi → müşteri/işletme oluşturmadan hayvan ekleme → bakım → mama ürünü → kullanım → kalan miktar → yeniden açılış → boş işletme alanı oluşturma → kişisel kayıtlara geri dönme doğrulandı.
- Alan ayrımı, başka kişisel sahibin kayıtlarının dışarıda kalması, hayvan profili taslağı, geçersiz kilo, müşteri hayvanını kişisel alana sahiplenmenin reddi, alım/kullanım/sayım, negatif veya stok üstü kullanımın reddi, vadesi gelen bakım hatırlatmalarının kapanması unit testlerle doğrulandı.
- Ekran görüntüsü yardımcısı ardışık aynı çizilmiş kareyi bekleyecek şekilde düzeltildi; geçişin ortasındaki bir kare teslim edilmez. Sonrasında kişisel UI testi iPhone 16’da tekrar geçti: `test_sim_2026-10-20T16-56-09-281Z_pid5410_917f2063.xcresult`.
- İlk testte alan seçme sayfasının modal geçişi sırasında otomatik tıklama sorun çıkardı. Seçim tam ekran sunuma taşındı; test gerçek tıklanabilirliği bekliyor. Sonraki tam test ve küçük ekran testi geçti.
- Kullanım seçimi, kişisel Günlük, Hayvanlarım ve mama geçmişi gerçek uygulama görüntüleri incelendi. SE'de en büyük erişilebilirlik yazısıyla kişisel Günlük ekranının üstü de görüntülendi; marka satırı dikey yerleşiyor ve metinler kaydırılabilir içerikte sarılıyor.
- Normal uygulama deposu sıfırlanmadı. Önceki işletme deposuyla yeni şema açıldı ve kullanım seçimi ekranı gösterildi. Bu gözlem tüm eski veri çeşitleri için kapsamlı bir şema geçiş testi değildir.
- Yeni kurulumda işletme örnek verisi otomatik oluşturulmaz. UI testleri ayrı dosya ve UserDefaults alanını sıfırlar; normal kayıtları etkilemez. Görsellerdeki Pera ve ürünler test kayıtlarıdır.
- Firebase kullanıcı tercihiyle seçildi. Kullanıcı Google oturumunu açtı; PetCare projesi ve iOS uygulaması kaydedildi. Konsolda Email/Password ve Apple sağlayıcıları Enabled olarak doğrulandı. Yapılandırma dosyası otomatik indirmeyle alınamadığından uygulama bağlantısı tamamlanmadı. Gerçek üyelik, Apple ile giriş, e-posta doğrulama/şifre sıfırlama, hesap silme, sunucu yetkilendirmesi ve bulut eşitlemesi bu revizyonda çalıştırılmadı veya doğrulanmadı; uygulama hâlâ yerel veri kullanır.

Ekranlar: proje klasörünün yanındaki `PetCare_Kisisel_Kullanim_Ekranlar/`. Fiziksel cihaz, iOS 17 runtime, tam VoiceOver taraması ve tüm yeni ekranların koyu/büyük yazı kombinasyonları bu revizyonda doğrulanmadı.

## 20 Ekim 2026 — Orman yeşili ve Barlow

- Günlük ve Müşteriler ekranları, onaylanan Figma ekran görüntüleri ve ayrıntılı tasarım bağlamı ile karşılaştırılarak uygulandı.
- iPhone 16 / iOS 18.3.1: derleme ve açılış başarılı; 6 unit + 2 UI testi, toplam 8 test geçti. Test sonucu: `test_sim_2026-10-20T15-06-02-919Z_pid5410_396ccad1.xcresult`.
- En büyük yazı boyutundaki marka satırı düzeltildikten sonra iPhone SE / iOS 18.3.1 üzerinde iki UI testi tekrar çalıştırıldı: 2 geçti, 0 başarısız. Test sonucu: `test_sim_2026-10-20T15-10-37-396Z_pid5410_90a6a62a.xcresult`.
- Müşteri → hayvan → bakım ekleme ve yeniden açılışta kalıcılık; müşteri düzenlemesini iptal etme doğrulandı.
- iPhone 16'da Günlük ve Müşteriler ekranlarının gerçek uygulama görüntüleri kontrol edildi.
- iPhone SE'de Günlük ekranı normal yazı boyutunda, en büyük erişilebilirlik boyutunda ve koyu görünümde kontrol edildi. Büyük yazıda üst marka satırının taşması dekoratif hayvan ikonları gizlenerek giderildi; metinler küçültülmedi.
- Figma'nın özgün ikonlarından 15 yerel SVG varlığı kullanılır. SVG kök ölçüleri değiştirilmedi; Barlow dosyaları Info.plist üzerinden paketlenip kaydedildi. Uygulama içinde geçici Figma kaynak URL'si kullanılmaz.
- Modeller, veri kayıt işlemleri ve test kaynakları önceki sürümle aynıdır. Normal kullanıcı deposu sıfırlanmadı. Görsel örneklerde ayrı UI test deposu kullanıldı; teslimde iPhone 16 uygulaması normal deposuyla yeniden açıldı.
- Simülatördeki geçici koyu görünüm ayarı önceki açık görünüme geri alındı. Sistem yazı boyutu değiştirilmedi; büyük yazı kontrolü yalnızca uygulamanın test başlatma argümanıyla yapıldı.

Güncel ekran görüntüleri proje klasörünün yanındaki `PetCare_Orman_Yesili_Ekranlar/` klasöründedir. Gerçek iPhone, iOS 17 runtime, tam VoiceOver taraması ve bütün form/ayar ekranlarının tüm erişilebilirlik ve koyu görünüm kombinasyonları bu revizyonda doğrulanmadı.

## 14 Ekim 2026 — İlk prototip

14 Ekim 2026. Bu belge ilk çalışan örneğin kontrollerini kaydeder; tam MVP veya App Store hazırlığı beyanı değildir.

## Ortam

- Xcode 26.3, Apple Swift derleyicisi 6.2.4.
- Minimum uygulama hedefi iOS 17.
- Gerçekte çalıştırılan Simulator işletim sistemi iOS 18.3.1.
- iPhone 16 ve iPhone SE (3. nesil).
- Build iOS Apps / XcodeBuildMCP ile derleme, kurulum, başlatma, test ve ekran görüntüsü.
- Yeni Xcode veya Simulator runtime indirilmedi.
- Yerel ve kurgusal veri; dış servis bağlantısı yok.

## Geçen otomatik testler

iPhone 16’da 6 unit test + 2 UI testi, toplam 8 test geçti:

1. Boş müşteri adı ve geçersiz telefon reddediliyor; isteğe bağlı telefon ve biçimlendirilmiş telefon kabul ediliyor.
2. Düzenleme taslağı kaydetmeden mevcut müşteri kaydını değiştirmiyor.
3. Müşteri arşivlenince hayvan ve bakım geçmişi korunuyor; aktif günlük sayımlarından çıkarılıyor. Yeniden aktifleştirme kayıtları görünür yapıyor.
4. Günlük bakım hesabı gün başlangıcını dahil, sonraki gün başlangıcını hariç tutuyor. Hatırlatmalar yapılmış bakım olarak sayılmıyor.
5. Bakımdan önceki sonraki-bakım tarihi reddediliyor ve hatalı işlem bakım kaydı oluşturmuyor.
6. Örnek kayıt hazırlığı ikinci çalıştırmada kayıtları çoğaltmıyor.
7. Ekrandan müşteri → hayvan → bakım ekleniyor; uygulama kapatılıp yeniden açılınca hem müşteri hem bakım bulunuyor.
8. Müşteri düzenleme ekranındaki değişiklik İptal ile kapatılınca eski ad korunuyor.

Yedinci test iPhone SE’de ayrıca tekrar çalıştırıldı ve geçti. Böylece aynı ekleme, klavye, kaydetme ve yeniden açılış akışı küçük ekranda da doğrulandı.

Unit testler bellek deposu kullanır. UI testleri ayrı bir test dosyası kullanır; normal uygulama deposunu temizlemez.

## Görsel kontrol

- Günlük ekran iPhone 16’da ve iPhone SE’de gerçek uygulamadan görüntülendi.
- Küçük ekranda başlıklar kelime olarak sarılıyor; yatay taşma görülmedi. İçerik dikey kaydırılır.
- iPhone SE’de en büyük erişilebilirlik yazı boyutuyla Günlük ekranın üst bölümü görüntülendi. Başlığı daraltan dekoratif ikon bu boyutlarda kaldırıldı; yazı boyutu zorla küçültülmedi.
- Son görsel düzeltmeden sonra güncel proje yeniden derlendi ve Simulator’da açıldı.

Ekran görüntüleri proje klasörünün yanında PetCare_Gunluk.jpg, PetCare_iPhoneSE.jpg ve PetCare_BuyukYazi.jpg adlarıyla teslim edildi.

## Henüz doğrulanmayanlar

- Gerçek iPhone’da çalıştırma ve signing.
- iOS 17 runtime üzerinde çalıştırma.
- VoiceOver ile bütün ekranların uçtan uca kullanımı.
- Koyu görünümün bütün ekranları.
- En büyük yazı boyutunda bütün formlar ve klavye akışları; büyük yazı kontrolü şu anda Günlük ekranının görsel kontrolüyle sınırlıdır.
- Çok uzun notlar, kapsamlı yinelenen kayıt davranışları ve depolama arızaları.
- Yedekleme, geri yükleme, bulut, çoklu cihaz ve işletme yetkilendirmesi; bu özellikler henüz geliştirilmedi.

## Geliştirme sırasında giderilen sorunlar

- İlk derlemedeki hata durum değişkeni ile yakalanan hata arasındaki isim çakışması düzeltildi.
- Belgeler klasöründeki derleme çıktısına eklenen Finder bilgisi Simulator imzalamasını engelledi. Yalnızca üretilen derleme çıktısı geçici klasöre taşındı ve ilgili metadata kaldırıldı. Kullanıcının diğer dosyaları veya genel önbellekleri temizlenmedi.
- Test deposu işlem tamamlanana kadar tutulacak şekilde test hazırlığı düzeltildi.
- Paylaşılan Xcode şeması proje paketine yerleştirildi; hem unit hem UI testleri bu şemada bulunuyor.

Son test çalıştırmalarında başarısız test kalmadı. Ürün eksikleri README.md içinde ayrıca listelenmiştir.
