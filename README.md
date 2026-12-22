<p align="center"><img src="docs/icon.png" width="128" alt="AmongUs WASD ikonu"></p>

<h1 align="center">AmongUs WASD</h1>

<p align="center"><strong>Touchpad'i bırak. WASD ile yürü.</strong></p>

<p align="center">
  <a href="https://www.swift.org"><img alt="Swift 5" src="https://img.shields.io/badge/SWIFT_5-F05138?style=for-the-badge&logo=swift&logoColor=white"></a>
  <a href="https://developer.apple.com/xcode/swiftui/"><img alt="SwiftUI" src="https://img.shields.io/badge/SWIFTUI-0D96F6?style=for-the-badge&logo=swift&logoColor=white"></a>
  <a href="https://developer.apple.com/documentation/appkit"><img alt="AppKit" src="https://img.shields.io/badge/APPKIT-1F1F1F?style=for-the-badge&logo=apple&logoColor=white"></a>
  <a href="https://developer.apple.com/documentation/coregraphics"><img alt="Core Graphics" src="https://img.shields.io/badge/CORE_GRAPHICS-555555?style=for-the-badge&logo=apple&logoColor=white"></a>
  <a href="https://www.apple.com/macos/"><img alt="macOS 13+" src="https://img.shields.io/badge/MACOS_13+-000000?style=for-the-badge&logo=macos&logoColor=white"></a>
  <a href="https://support.apple.com/116943"><img alt="Apple Silicon" src="https://img.shields.io/badge/APPLE_SILICON-A2AAAD?style=for-the-badge&logo=apple&logoColor=black"></a>
  <a href="LICENSE"><img alt="MIT Lisansı" src="https://img.shields.io/badge/LISANS_MIT-3DA639?style=for-the-badge&logo=opensourceinitiative&logoColor=white"></a>
  <a href="../../releases/latest"><img alt="İndir" src="https://img.shields.io/github/v/release/caglarsapmaz/amongus-wasd?style=for-the-badge&label=%C4%B0ND%C4%B0R&color=C51111&logo=github"></a>
</p>

<p align="center"><a href="#türkçe">🇹🇷 Türkçe</a> · <a href="#english">🇬🇧 English</a></p>

Apple Silicon Mac'lerde App Store'daki Among Us aslında iPad sürümüdür ve dokunmatik ekran bekler:
karakteri touchpad'de sürükleyerek yönetirsin. **AmongUs WASD** arka planda çalışır ve klavye tuşlarını
oyunun beklediği dokunuşlara çevirir. WASD ile yürür, E, R, Q, F, V ve M ile oyundaki butonlara basarsın.
Ücretsiz, reklamsız ve açık kaynaklıdır.

<img width="1200" alt="AmongUs WASD ekran görüntüsü" src="docs/ekran-goruntusu.png" />

<details>
<summary><b>Uygulama içi rehber</b></summary>
<br>
<img width="1200" alt="AmongUs WASD kullanım rehberi" src="docs/rehber.png" />
</details>

## Türkçe

### Özellikler

- **WASD ve ok tuşlarıyla yürüme**, çapraz yönler dahil
- **Her eyleme bir tuş:** E / Boşluk Kullan, R Rapor, Q Öldür, F Sabotaj, V Vent, M Harita
- **Oyunun iki kontrol modu da destekleniyor:** Touch ve Joystick
- **Kalibrasyon:** bir buton senin ekranında başka yerdeyse *Ayarla*'ya bas, oyunda o butona bir kez tıkla
- **Tab** programı duraklatır, sohbete rahatça yazarsın
- Yalnızca Among Us öndeyken çalışır. ⌘+Tab ve diğer kısayollar her zamanki gibi çalışır.
- Pencereyi kapatsan da menü çubuğunda çalışmaya devam eder
- **Canlı tuşlar:** bir tuşa bastığında penceredeki tuş kapağı mavi yanıp aşağı iner, satırı aydınlanır. Pencere öndeyken tuşlara basarak deneyebilirsin.
- **Uygulama içi rehber:** ilk açılışta ya da sağ üstteki **Nasıl kullanılır?** düğmesine basınca 6 adımda nasıl kullanılacağını anlatır
- **7 dil:** Türkçe, English, Español, Português, Deutsch, Français, Русский

### Gereksinimler

- Apple Silicon (M1 ve sonrası) bir Mac, macOS 13 ya da üstü
- Mac App Store'dan kurulmuş Among Us (iPad sürümü)

### Kurulum

1. [Releases](../../releases/latest) sayfasından `AmongUs-WASD.zip` dosyasını indir, aç ve
   **AmongUs WASD.app**'i Uygulamalar klasörüne sürükle.
2. Uygulama Apple tarafından noter onaylı olmadığı için ilk açılışta macOS "geliştirici doğrulanamadı"
   diyebilir. Uygulamayı bir kez açmayı dene, sonra *Sistem Ayarları → Gizlilik ve Güvenlik → **Yine de Aç***.
   macOS 13 ve 14'te uygulamaya sağ tıklayıp **Aç** demek de yeter.
3. Pencerede **İzin ver**'e bas ve *Gizlilik ve Güvenlik → Erişilebilirlik* listesinde **AmongUs WASD**'yi aç.
   macOS, bir uygulamanın tuşları okuyup tıklama gönderebilmesi için bu izni ister.
4. Oyunda *Ayarlar → General → Controls* bölümünde hangi mod seçiliyse (Touch ya da Joystick)
   AmongUs WASD penceresinde de **aynısını** seç.

**Güncellerken:** uygulamadan çık, yeni sürümü eskisinin yerine koy. Tuşlar çalışmazsa Erişilebilirlik listesinde
AmongUs WASD'yi **−** ile silip yeniden ekle; imza her sürümde değiştiği için macOS eski izni saymaz.

### Tuşlar

| Tuş | Eylem |
| --- | --- |
| W A S D / ok tuşları | Yürü |
| E / Boşluk | Kullan |
| R | Rapor |
| Q | Öldür |
| F | Sabotaj |
| V | Vent |
| M | Harita |
| Tab | AmongUs WASD'yi aç / kapat |

### Teknoloji yığını

| Parça | Seçim |
| --- | --- |
| Dil | Swift 5 (tek `swiftc` çağrısı, Xcode projesi yok) |
| Arayüz | SwiftUI, bir `NSHostingView` içinde AppKit penceresi ve menü çubuğu öğesi |
| Klavye | `CGEventTap` ile oturum düzeyinde tuş yakalama |
| Dokunuş | `CGEvent` ile üretilen sentetik fare olayları |
| Pencere takibi | `CGWindowListCopyWindowInfo` |
| Diller | `Strings.swift` içinde elle yazılmış hafif bir i18n tablosu |
| İkon | `make_icon.swift` ile kodla çizilir |

Harici bağımlılık yok. Yalnızca macOS'un kendi framework'leri kullanılır.

### Nasıl çalışır

1. Bir `CGEventTap` klavyeyi dinler. Among Us öndeyse eşlenen tuşlar oyuna gitmeden yakalanır.
   Diğer tüm tuşlar olduğu gibi geçer.
2. Program oyun penceresinin yerini ve boyutunu `CGWindowListCopyWindowInfo` ile bulur, böylece
   pencere modunda da tam ekranda da çalışır.
3. **Touch modunda** "parmak", ekranın ortasından yürüme yönüne doğru kısa bir mesafede basılı tutulur.
   **Joystick modunda** ekrandaki joystick'e basılır ve yürüme yönüne doğru sürüklenir.
4. E, R, Q, F, V ve M, oyundaki ilgili butonun konumuna tek bir tıklama gönderir. Konumlar pencere
   boyutuna oranla saklanır, bu yüzden pencereyi büyütüp küçültmek kalibrasyonu bozmaz.

Program oyunun dosyalarını ya da belleğini değiştirmez ve internete bağlanmaz. *Otomatik* mod yalnızca
oyunun kontrol ayarını okumaya çalışır. macOS buna izin vermezse modu elle seçmen gerekir.

### Kaynaktan derleme

Xcode ya da Command Line Tools gerekir (`xcode-select --install`).

```bash
git clone https://github.com/caglarsapmaz/amongus-wasd.git
cd amongus-wasd
./build.sh
open "build/AmongUs WASD.app"
```

`build.sh` uygulamayı `swiftc` ile derler, ikonu çizer, ad-hoc imzalar ve paylaşmak için
`build/AmongUs-WASD.zip` dosyasını hazırlar.

Her yeni derlemede imza değiştiği için macOS Erişilebilirlik iznini yeniden ister. Eski kaydı silmek için:

```bash
tccutil reset Accessibility io.github.caglarsapmaz.amongus-wasd
```

**Yeni dil eklemek:** tüm metinler [`Strings.swift`](Strings.swift) içinde. `Lang` enum'una bir
durum ekle, `nativeName` ver ve tablodaki her satıra o dilin karşılığını yaz. Eksik çeviriler
İngilizceye düşer.

### Proje yapısı

```
amongus-wasd/
├── main.swift              # Model, tuş yakalama motoru, SwiftUI arayüzü, AppDelegate
├── Strings.swift           # 7 dilin çeviri tablosu
├── make_icon.swift         # Uygulama ikonunu çizer
├── build.sh                # Derler, paketler, zip hazırlar
├── Kurulum - Install.txt   # Zip'in içindeki kurulum notu (TR + EN)
└── docs/                   # README görselleri
```

---

## English

**Play the iPad version of Among Us on your Mac with the keyboard.** On Apple Silicon Macs the App Store
version of Among Us is the iPad app, and you steer by dragging on the touchpad. AmongUs WASD runs in the
background and turns your keys into the touches the game expects. It is free, ad-free and open source.

<img width="1200" alt="AmongUs WASD screenshot" src="docs/screenshot.png" />

### Features

- **WASD and arrow keys** to walk, diagonals included
- **One key per action:** E / Space Use, R Report, Q Kill, F Sabotage, V Vent, M Map
- **Both of the game's control modes:** Touch and Joystick
- **Calibration:** if a button sits somewhere else on your screen, click *Set*, then click that button in the game once
- **Tab** pauses the app so you can type in chat
- Works only while Among Us is in front. ⌘+Tab and every other shortcut work as usual.
- **Live keys:** the keycap in the window lights up and presses down while you hold a key. With the window in front you can try your keys right there.
- **Built-in guide:** opens on first launch or from the **How to use** button and explains setup in 6 steps
- **7 languages:** English, Türkçe, Español, Português, Deutsch, Français, Русский

### Requirements

- An Apple Silicon Mac (M1 or newer) with macOS 13 or later
- Among Us from the Mac App Store (the iPad version)

### Install

1. Download `AmongUs-WASD.zip` from [Releases](../../releases/latest), unzip it and drag
   **AmongUs WASD.app** into Applications.
2. The app is not notarized, so macOS may say the developer cannot be verified.
   Try to open it once, then use *System Settings → Privacy & Security → **Open Anyway***.
   On macOS 13 and 14 you can also right-click the app and choose **Open**.
3. Click **Grant** in the window and switch **AmongUs WASD** on under *Privacy & Security → Accessibility*.
4. In Among Us open *Settings → General → Controls* and choose **the same mode** (Touch or Joystick)
   in the AmongUs WASD window.

**Updating:** quit the app and replace the old version. If the keys do not work, remove AmongUs WASD from the
Accessibility list with **−** and add it again; the signature changes with every version, so macOS ignores the old grant.

### Keys

| Key | Action |
| --- | --- |
| W A S D / arrows | Walk |
| E / Space | Use |
| R | Report |
| Q | Kill |
| F | Sabotage |
| V | Vent |
| M | Map |
| Tab | Turn AmongUs WASD on / off |

### How it works

A `CGEventTap` catches the mapped keys while Among Us is frontmost and turns them into synthetic mouse
events. Every other key passes through. Touch mode holds a "finger" a short distance from the screen
center in the walking direction, and Joystick mode presses the on-screen joystick and drags it. The app
never changes the game's files or memory and makes no network connections.

### Build from source

```bash
git clone https://github.com/caglarsapmaz/amongus-wasd.git
cd amongus-wasd
./build.sh
open "build/AmongUs WASD.app"
```

To add a language, add a case to `Lang` in [`Strings.swift`](Strings.swift) and a line for it in each
entry. Missing entries fall back to English.

---

## Yasal uyarı / Disclaimer

Among Us, Innersloth LLC'nin ticari markasıdır. Bu proje resmî değildir ve Innersloth ile bir bağlantısı
yoktur, Innersloth tarafından desteklenmez. Program yalnızca klavye ve fare girdisi gönderir; touchpad'le
yapabileceğinden fazlasını yapmaz. Diğer oyunculara ve oyunun kurallarına saygı göster.

Among Us is a trademark of Innersloth LLC. This is an unofficial fan project and is not affiliated with,
endorsed by or sponsored by Innersloth.

## Lisans

[MIT](LICENSE) © 2026 Çağlar Sapmaz

<p align="center"><sub><b>Çağlar Sapmaz</b> tarafından geliştirildi · <a href="https://github.com/caglarsapmaz">github.com/caglarsapmaz</a></sub></p>
