# PetCare Firebase kurulumu — güncelleme: 9 Aralık 2026

Firebase kullanıcı tercihiyle seçildi; kullanıcı kendi Google hesabıyla konsola giriş yaptı ve yeni proje oluşturulmasını istedi.

## Tamamlanan konsol işlemleri

- Proje: **PetCare**, kimlik: `petcare-d2971`.
- Proje numarası: `898197406106`.
- [Proje konsolu](https://console.firebase.google.com/project/petcare-d2971/overview).
- Plan: Spark. Ücretli plana geçilmedi.
- Apple uygulaması: **PetCare Native iOS**.
- Bundle ID: `com.petcare.nativeexample` (mevcut Xcode prototipiyle aynı).
- Firebase uygulama kimliği: `1:898197406106:ios:fe72fb33b542a247af3a23`.
- Authentication başlatıldı. **Email/Password** ve **Apple** sağlayıcıları konsolda Enabled olarak doğrulandı.
- E-posta bağlantısıyla şifresiz giriş, telefon ve anonim giriş açılmadı.
- Google Analytics, Google Developer Program ve Gemini seçenekleri proje kurulumunda kapatıldı.
- Firestore/Storage veritabanı, herkese açık veri kuralı veya sunucu veri aktarımı oluşturulmadı. Kullanıcı/hayvan kayıtları yüklenmedi; deneme hesabı açılmadı.

## Yerel yapılandırma dosyası

[Proje ayarları / PetCare iOS](https://console.firebase.google.com/project/petcare-d2971/settings/general/ios:com.petcare.nativeexample) içindeki **Download GoogleService-Info.plist** düğmesiyle uygulamanın yapılandırma dosyası indirilebilir.

İlk otomatik indirme tamamlanamadı; daha sonra kullanıcı GoogleService-Info.plist dosyasını sağladı. Dosya yerel projede `PetCare/GoogleService-Info.plist` konumuna eklendi ve proje/bundle kimliği eşleşmesi kontrol edildi. Dosya bilgisayarda korunur, Git'e dahil edilmez.

Depoyu yeni bir bilgisayara indiren geliştirici, yetkili olduğu Firebase projesine bundle ID `com.petcare.nativeexample` ile bir iOS uygulaması kaydetmeli; konsoldan indirdiği yapılandırmayı `PetCare/GoogleService-Info.plist` konumuna koymalıdır. Mevcut PetCare projesinde çalışılıyorsa proje sahibinin sağladığı dosya kullanılır. Email/Password sağlayıcısı o projede etkin olmalıdır. Xcode bu dosyayı uygulama kaynağı olarak beklediğinden derlemeden önce dosya gereklidir.

Parola, servis hesabı özel anahtarı veya yönetici erişim anahtarı gerekmez. Bu dosya istemci yapılandırmasıdır; erişim yetkilendirmesinin yerine geçmez. Yerel proje yapılandırmasını ayrı tutmak için Git dışında bırakılır. İstemci yapılandırması hakkında [Firebase'in resmi açıklaması](https://firebase.google.com/docs/ios/setup#add-config-file).

## Uygulamanın mevcut durumu

Firebase Auth 13.0.1 Swift Package Manager üzerinden eklendi. E-posta ile kayıt/giriş, doğrulama, şifre sıfırlama, çıkış ve yeniden kimlik doğrulamayla hesap silme kodları bulunur. Doğrulanan hesaba ayrı yerel SwiftData deposu açılır; önizleme deposu otomatik taşınmaz. Hesap silme akışı, sunucudaki hesap silindikten sonra o hesaba ait yerel kayıtları temizlemek üzere yazılmıştır.

Entegrasyondan sonra derleme ve Simulator açılışı başarılıydı; yeni hesap akışının uçtan uca test sonucunun doğrulanması bekliyor. Yerel Auth emülatörünün yapılandırması `DevTools/Firebase/firebase.json`, test kodu `PetCareUITests/AccountUITests.swift` içindedir. Emülatör yalnızca Debug test argümanlarıyla kullanılır; normal uygulama Firebase projesine bağlanır.

Firestore, buluta hayvan/bakım verisi gönderme, yedekleme, çoklu cihaz eşitleme ve işletme paylaşımı eklenmedi. Bunların veri modeli ve sunucu erişim kuralları ayrıca hazırlanmalıdır. Hesap açılması cihazdaki kayıtları otomatik buluta taşımaz.

Kullanıcı Apple Developer üyeliğinin olmadığını bildirdi. Apple ile giriş uygulamada sunulmaz; konsoldaki sağlayıcının açılmış olması native akışın tamamlandığı anlamına gelmez. Üyelik, uygulama kaydı ve Sign in with Apple yeteneği tamamlanmalıdır; son kontrolde Team ID boştu. Özel anahtarlar depoya veya sohbete konmamalıdır.

Resmi rehberler: [Firebase Apple girişi](https://firebase.google.com/docs/auth/ios/apple), [Firebase e-posta/şifre](https://firebase.google.com/docs/auth/ios/password-auth), [Apple platformu SDK kurulumu](https://firebase.google.com/docs/ios/setup).
