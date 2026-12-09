# PetCare — Native iOS

Swift, SwiftUI ve SwiftData ile iPhone uygulaması. Minimum hedef iOS 17. Orman yeşili tasarım, paketlenmiş Barlow fontları ve yerel hayvan ikonları korunur.

## Kişisel kullanım — 20 Ekim 2026

PetCare artık bir işletmeye veya müşteri kaydına bağlı olmadan kullanılabilir. İlk açılışta **Evcil hayvanım için** veya **İşletmem için** seçilir. Alanlar arasında Profil/Ayarlar üzerinden geçilebilir. Bu seçim bir oturum açma veya yetkilendirme sistemi değildir; yerel çalışma alanını değiştirir.

Kişisel alanda çalışan özellikler:

- **Bugün:** kendi hayvanları, bakım planı, tamamlanan bakımlar ve azalan mama/kum ürünleri.
- **Hayvanlarım:** bağımsız hayvan ekleme ve profil düzenleme; ad, tür, cins, cinsiyet, isteğe bağlı doğum tarihi, güncel kilo ve notlar. Kilo şu aşamada profil değeridir; kilo ölçüm geçmişi değildir.
- **Bakım:** hayvana bağlı geçmiş, yapılmış bakım kaydı ve isteğe bağlı sonraki bakım tarihi. Tamamlanan bakım, aynı türdeki vadesi gelmiş hatırlatmaları kapatır; ilerideki hatırlatmalar korunur.
- **Takip:** hayvana bağlı mama/kum ürünü, marka/ad, birim, başlangıç miktarı ve alt sınır. Alım miktarı artırır; kullanım azaltır. Elde olandan fazla kullanım reddedilir. Sayım, eldeki gerçek toplam miktarı düzeltir ve önceki hareketleri saklar.
- **Profil:** görünen ad ve kullanım alanı değiştirme; cihazda veri saklama durumu.

Kişisel hayvanın bir Customer kaydı yoktur. Yeni PersonalProfile ilişkisi kullanılır. İşletme Günlük/Müşteriler alanına kişisel kayıtlar dahil edilmez; kişisel ekranlar da işletme hayvanlarını göstermez. Bu yerel ayrım, gelecekteki sunucu yetkilendirmesinin yerine geçmez.

Yeni kurulumda hayali müşteri veya hayvan üretilmez. Kullanıcı kendi hayvanıyla başlar. Önceki sürümün mevcut işletme kayıtları korunur; İşletmem için seçeneğiyle açılır. Otomatik örnek veri artık sadece ayrı UI test deposunda `--business-demo` argümanıyla hazırlanır.

## Üyelik ve giriş — kod eklendi, son doğrulama bekliyor

Kullanıcı tercihiyle Firebase seçildi ve iOS uygulaması kaydedildi. Kullanıcının sağladığı GoogleService-Info.plist yerel projeye eklendi; Firebase Auth 13.0.1 Swift Package Manager üzerinden bağlandı. E-posta ile üyelik, giriş, e-posta doğrulama, şifre sıfırlama, çıkış ve yeniden kimlik doğrulamayla hesap silme kodları eklendi. Firebase SDK oturumu yönetir; uygulama parolayı kendi dosyalarında veya UserDefaults içinde saklamaz.

Doğrulanmış hesaplar için Firebase kullanıcı kimliğine göre ayrı bir yerel SwiftData deposu ve ayar alanı hazırlanır. Üye olmadan deneme alanı ayrıdır; kayıtları bir hesaba otomatik aktarılmaz. Bu sürüm Firestore veya başka bir bulut veri deposuna hayvan/bakım kaydı göndermez. Cihazlar arası eşitleme ve işletme paylaşımı yoktur.

Firebase entegrasyonundan sonra derleme ve Simulator açılışı başarılıydı. Ancak yeni hesap akışının uçtan uca testinin tamamlandığını doğrulayan bir sonuç kaydedilmedi; bu özellikler tamamlanmış veya yayına hazır kabul edilmemelidir. Son doğrulanmış testler Firebase değişikliklerinden önceki sürüme aittir. Ayrıntılar TEST_NOTLARI.md içinde bulunur.

Apple ile giriş kullanıcı tercihidir; Apple Developer kurulumu tamamlanmadığından uygulamada sunulmaz. Kurulum ve kalan işler FIREBASE_KURULUM.md içinde açıklanır.

## İşletme alanı

Önceki Günlük, Müşteriler ve Ayarlar sekmeleri korunur:

- Aktif müşteri/hayvan sayıları, günün bakımları, yaklaşan ve gecikmiş hatırlatmalar.
- Ad, telefon veya hayvan adıyla müşteri arama; aktif/arşiv filtresi.
- Müşteri ekleme/düzenleme, arşivleme/yeniden etkinleştirme.
- Müşteriye hayvan ekleme; hayvan profili, bakım geçmişi ve bakım kaydetme.
- İşletme adını düzenleme.

İlk işletme alanı oluşturulurken işletme adı istenir. Bu, uzaktaki bir işletmeye üyelik veya işletme doğrulaması değildir. İşletmenin müşteriye davet göndermesi, müşteriyle kayıt paylaşması ve bir hesabın işletmeye bağlanması sonraki kapsamdır; bu sürüm veri paylaşmaz.

## Çalıştırma

1. PetCare.xcodeproj dosyasını Xcode’da açın. Projenin minimum hedefi iOS 17'dir; kurulu uygun bir iPhone Simulator seçin.
2. FIREBASE_KURULUM.md adımlarına göre kendi Firebase iOS yapılandırmanızı `PetCare/GoogleService-Info.plist` konumuna koyun. Bu dosya Git dışında tutulur; yerel mevcut dosya korunur. Xcode kaynak listesinde dosya bulunduğundan ilk derlemeden önce bu adım gereklidir.
3. Xcode'un Swift Package Manager bağımlılıklarını çözmesini bekleyin. Firebase sürümü Package.resolved ile sabitlenmiştir; indirme için internet gerekir.
4. PetCare şemasında Run kullanın. Normal çalıştırma için yerel sunucu veya Firebase CLI gerekmez. Auth emülatörü yalnızca hesap entegrasyon testi içindir.

Simulator için ücretli Apple Developer üyeliği gerekmez. Uygulamanın App Store/TestFlight sürümü oluşturulmadı.

Tasarım referansı: [onaylanan Figma ekranları](https://www.figma.com/design/clinQoRQEaArWc0g9mscR8?node-id=9-362). Yeni kişisel ekranlar aynı renk/yazı/ikon sistemini kullanır. Bu revizyon yeni kişisel ekranları Figma dosyasına aktarmadı.

## Sınırlar

- Hayvan, bakım ve ürün verileri yalnızca bu cihazdaki SwiftData deposunda tutulur. Firebase hesap kodu eklenmiştir; yedekleme, geri yükleme ve çoklu cihaz eşitleme yoktur. Uygulamayı silmek kayıtları kaybettirebilir.
- Bakım planı ve azalan ürün uyarıları uygulama içindedir; telefon bildirimi gönderilmez.
- Mama/kum miktarı otomatik ölçülmez; kullanıcının alım, kullanım ve sayım kayıtlarıyla hesaplanır. Bir ürünün birimi sabittir; kg/g/L dönüşümü yapılmaz. Ayrı ürünler farklı birimlerle tutulabilir.
- İşletme/müşteri arasında randevu, mesajlaşma, davet veya veri paylaşımı yoktur.
- Bakım kaydı düzenleme/silme ve kişisel hayvan arşivleme bu sürümde yoktur.
- Erişim filtreleri cihaz içi alan ayrımıdır; sunucu güvenliği veya çok kullanıcılı yetkilendirme değildir.

## Kod ve doğrulama

- Models.swift / DataStore.swift: ortak modeller, işletme kayıtları, veri deposu.
- PersonalStore.swift: kişisel taslak/doğrulama, miktarlar, alan filtreleri ve kayıt işlemleri.
- WorkspaceView.swift: ilk kullanım seçimi, işletme oluşturma ve alan değiştirme.
- PersonalViews.swift / PersonalPetView.swift / SuppliesView.swift: kişisel ekranlar.
- PetCareApp.swift: alan seçimine göre uygulama kökü.
- AccountSession.swift / AccountViews.swift / AccountStore.swift: Firebase Auth, hesap ekranları ve hesaba göre yerel depolar.
- Design.swift: ortak renk, Barlow yazı stili ve bileşenler.
- PetCareTests / PetCareUITests: alan ayrımı, doğrulama, miktarlar ve yeniden açılışta kalıcılık.

Kişisel/işletme UI testleri ayrı dosya ve UserDefaults alanı kullanır; normal kayıtları temizlemez. Çoğu unit test bellek deposunda çalışır; hesap izolasyonu testi geçici klasörde ayrı disk depoları kullanır. Hesap UI testi yerel Auth emülatörünü ve `demo-petcare` test projesini gerektirir. Doğrulama sonuçları ve test ayrımı TEST_NOTLARI.md dosyasındadır.
