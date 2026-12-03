# Endcore RP

Qbox tabanlı, Türkçe bir GTA V roleplay sunucusunun kendi yazdığımız scriptleri ve yaptığımız değişiklikler.
Hazır Qbox scriptlerinin tamamı burada değil; onlar kendi GitHub depolarında duruyor (aşağıda listesi var).

## Klasörler

| Klasör | İçerik |
|---|---|
| `qbox/huso/polisyardim` | Polis noktalarına yer işaretleri + `/npckoy <tür>` ile yerleştirilen NPC'ler |
| `qbox/huso/kisayollar` | Admin kısayolları: F6 admin görevi (`/optin`), F10 admin menüsü (`/admin`) |
| `qbox/huso/endnpc` | NPC yönetim paneli (Endcore mavi paleti) (`/npcpanel`, F7): NPC'ler, gruplar, grup ilişkileri, otomatik NPC savaşı, hazır ekip şablonları, devriye rotası, araçlı NPC'ler ve korunan bölgeler. Ayrıntı: klasördeki README |
| `qbox/huso/polistablet` | Polis tableti (Endcore mavi paleti) (envanterde `polis_tablet` eşyası, MRPD cephaneliğinde): ihbarlar (üstlen / kapat / GPS), görevdeki ekip, önemli konumlar |
| `qbox/huso/aracetkilesim` | Araç etkileşim paneli: araç dışında Sol Alt → "Araç etkileşimi" (kapılar, kaput, bagaj, bagaj deposu; kilitliyse açılmaz), araç içinde O (camlar, kapılar, torpido). Sağ tık basılıyken kamera döner, araç dışında yürünebilir |
| `qbox/huso/endmarket` | Market ve tekel: kasada [E], kategoriler, arama, sepet, nakit / banka kartı (POS'ta şifre) ödeme, fiş. Fiyat, mesafe, ağırlık ve para kontrolü sunucuda (`config.lua`) |
| `qbox/huso/endsigara` | Sigara paketi (20'lik) ve sigara: çakmakla yakma, elde tutma; E nefes çek, G ağza al / ele al, X at. Nefes başına stres düşer |
| `qbox/huso/endkart` | Fiziksel banka kartı: bankadaki memurdan çıkarılır, 4 haneli şifre (veritabanında özet), 3 yanlışta bloke. Para kart sahibinin hesabından çekilir. Cüzdanın içindeki kartlar da kullanılır |
| `qbox/degisiklikler` | Hazır Qbox scriptlerinde değiştirdiğimiz dosyalar (açıklamalar aşağıda) |
| `qbox/cfg` | `ox.cfg`, `permissions.cfg` ve lisans anahtarı silinmiş `server.cfg.ornek` |
| `qbox/sql/mrpd_kapilar.sql` | MRPD'nin 31 kapı kilidi (ox_doorlock tablosuna) |
| `ilk-sunucu` | Framework'süz ilk sunucuda Lua öğrenirken yazdığımız scriptler |
| `SunucuyuBaslat.bat` | Önce veritabanını yedekler, sonra sunucuyu kendi penceresinde başlatır |
| `VeritabaniYedekle.bat` | MariaDB yedeği: `yedekler/veritabani/Qbox_0969A6_TARİH.sql`, 14 günden eskileri siler. Elle de çalıştırılabilir |

## NPC türleri (`/npckoy <tür>`, admin)

| Tür | Kim görür | Ne açar |
|---|---|---|
| `mesai` | Polis | Göreve başla / bitir |
| `cephanelik` | Polis | Polis cephaneliği |
| `dolap` | Polis | Kişisel dolap |
| `giyim` | Polis | Kıyafet menüsü |
| `sef` | Polis rütbe 4 | Departman yönetimi (qbx_management) |
| `sus` | — | Sadece görüntü |
| `kiyafet`, `berber`, `dovme`, `estetik` | Herkes | illenium-appearance mağazaları |
| `doktor` | Herkes | Hastane check-in (en yakın hastane) |
| `eczane` | Herkes | Eczane dükkanı (bandaj, ağrı kesici, ilk yardım) |
| `ems_mesai`, `ems_depo`, `ems_dolap` | Ambulans | EMS mesai, malzeme deposu, kişisel dolap |
| `mekanik_mesai`, `mekanik_depo` | Mekanik | Mekanik mesai ve deposu |

NPC'ler `npcler.json` dosyasında saklanır; `/npcsil` en yakın NPC'yi siler.

## Qbox'ta yaptığımız değişiklikler

| Dosya | Değişiklik | Neden |
|---|---|---|
| `qbx_ambulancejob/server/main.lua` | Eczane/dolap kaydı 30 sn'ye kadar tekrar deneniyor | Açılışta `No such export RegisterShop in resource ox_inventory` hatası |
| `qbx_vehiclekeys/client/main.lua` | Motor tuşu varsayılanı `J` | `config.keySearchBind` tanımlı değildi |
| `qbx_vehiclekeys/server/keys.lua`, `client/functions.lua`, `client/main.lua` + `ox_inventory/data/items.lua` | Fiziksel araç anahtarı: `arac_anahtari` eşyası (metadata.plate). GiveKeys envantere anahtar da verir (zaten varsa vermez); HasKeys envanterde o plakanın anahtarı varsa erişim verir; anahtar elden çıkınca (yere, başkasına, depoya) erişim gider; anahtarı kullanmak yakındaki aracın kilidini açar / kapatır. Araç sahibi kendi aracını yine her zaman kullanır | Her araca ait, verilip alınabilen anahtar |
| `qbx_mechanicjob/client/damage-effects.lua`, `server/main.lua` | Plakası henüz atanmamış araçta `setupVehicleStatus` gönderilmiyor; sunucu plakasız gelen isteği yok sayıyor | Sunucuda `main.lua:96: table index is nil` hatası |
| `qbx_hud/client/main.lua`, `html/app.js`, `html/ehud.css` | Akışkan hız göstergesi: araçtayken ayrı döngü hız / devir / vitesi saniyede 20 kez `endHiz` mesajıyla gönderir; ekrandaki hız her karede gerçek hıza yumuşakça yaklaşır; devir yayı geçişi .08 sn | Ana HUD döngüsü 500 ms'de bir çalıştığı için hız 3-5 atlıyordu |
| `scully_emotemenu/client/eui.lua` (yeni), `html/eui.html`, `eui.css`, `eui.js` (yeni), `fxmanifest.lua` | Yeni emote arayüzü (F5 / `/em`): soldaki panelde kategoriler, arama, favoriler (yıldız), fareyle üzerine gelince scully'nin kendi önizleme pedi, tıklayınca oynatma; emote / yürüyüş / ifade sıfırlama düğmeleri. `ToggleMenu` / `CloseMenu` yeniden tanımlandı, oynatma scully'nin kendi fonksiyonlarıyla | Eski ox_lib listesi kullanışsızdı |
| `qbx_adminmenu/client/aaa_arayuz.lua` (yeni), `html/index.html`, `admin.css`, `admin.js` (yeni), `fxmanifest.lua` | Yeni admin arayüzü (F10 / `/admin`): bu resource içinde `lib.registerMenu / showMenu / hideMenu / getOpenMenu / setMenuOptions` NUI paneline yönlendirilir. Ana menü büyük bloklar, alt menüler ikonlu kartlar, değerler ◀ ▶, 9+ seçenekte arama, ESC kapat / Backspace geri, ↑ ↓ ◀ ▶ gezme, Enter seçme; sadece seçili kart vurgulanır. Menü içerikleri ve işlevleri değişmedi | Modern görünüm |
| `qbx_adminmenu/server/main.lua`, `client/vehicle.lua` | Admin menüsünden çıkan araca sürme izni verilir ama envantere `arac_anahtari` düşmez ve "anahtar alındı" bildirimi çıkmaz (`GiveKeys(src, veh, true, true)`); istemcideki `qb-vehiclekeys:client:AddKeys` çağrıları kaldırıldı. Fiziksel anahtar galeriden, `/car`, `/addkeys`, `/givekeys` ile gelir | Admin araçları için anahtar birikmesin |
| `ox_inventory/web/build/assets/endcore.css` (yeni), `web/build/index.html` | Envanter görünümü: koyu cam bloklar, yuvarlak kutular, mavi ağırlık ve slot numaraları, düğmeler, bilgi kutusu, sağ tık menüsü, hotbar, bildirimler | Tüm menüler aynı tasarımda |
| `ox_lib/web/build/assets/endcore.css` (yeni), `web/build/index.html` | Bildirimler, [E] yazıları, liste menüleri (garaj, galeri ...), yazı/onay pencereleri, ilerleme çubuğu, radyal menü yeni görünümde. `mantine-<hash>` sınıflarına bağlı (ox_lib güncellenirse bakılmalı) | Sunucudaki menülerin çoğu ox_lib |
| `ox_target/web/endcore.css` (yeni), `web/index.html` | Sol Alt menüsü: mavi parlayan göz, ikon kutulu kartlar | Aynı tasarım |
| `Renewed-Banking/web/public/endcore.css` (yeni), `index.html`, `locales/tr.json` | Banka / ATM yeni görünüm; "Depozito / Geri çekilmek" yerine "Para yatır / Para çek", "Onayla" | Görünüm ve bozuk Türkçe |
| `qbx_scoreboard/html/style.css`, `ui.html`, `app.js` | Skor tablosu koyu panel, "Endcore RP · Sunucu", "Oyuncular" | Aynı tasarım, Türkçe |
| `qbx_hud/html/ehud.css` | Sağ üst para göstergesi: NAKİT / BANKA kutuları, +/- değişim yeşil / kırmızı | Eski GTA (Pricedown) yazısı |
| `qbx_idcard/web/index.html`, `web/css/endcore.css` (yeni), `web/js/endcore-kart.js` (yeni), `web/js/config.js`, `web/js/main.js`, `lang/global.js`, `config/shared.lua`, `main/server.lua`, `main/client.lua`, `fxmanifest.lua` | Kimlik kartı "Los Santos City Government" tasarımı (540x340, kimlik kartı oranı), sürücü belgesi ayrı "Driver's License" düzeni (kategori tablosu, LS Driving Permit). Meslek ve Türkçe cinsiyet sunucudan gelir; foto yoksa / eskiyse (`fotoHd2`) yeniden çekilip kart hemen açılır; ESC ile kapanır | Kullanıcının verdiği kart tasarımları |
| `MugShotBase64/client.lua`, `html/js/script.js` | Yeni export `GetMugShotHD`: kamera yarım saniye yüze döner, screencapture ile oyun görüntüsünden 336x426 JPEG yüz fotoğrafı (olmazsa eski 64x64 headshot) | Kimlik fotoğrafı bulanıktı |
| `scully_emotemenu/client/eui.lua`, `qbx_adminmenu/client/aaa_arayuz.lua`, `qbx_idcard/main/client.lua` + `aracetkilesim` | Menü ESC ile kapanınca 0,6 sn ESC / harita tuşu engellenir | Aynı ESC basışı haritayı açıyordu |
| `ox_inventory/data/shops.lua` | General (market) ve Liquor (tekel) yorum satırına alındı | `endmarket` scriptine taşındı |
| `ox_inventory/data/items.lua` | `sigara_paketi`, `sigara`, `banka_karti`, `cuzdan` eşyaları; kimlik / ehliyet / ruhsat / avukat kartı adları Türkçe | Yeni scriptler |
| `ox_inventory/modules/items/containers.lua`, `web/images/cuzdan.png` (yeni) | Cüzdan kabı: 6 slot, sadece kimlik, ehliyet, ruhsat, avukat kartı ve banka kartı girer | Kimlik ve kartlar için cüzdan |
| `ox_lib/.../textui.lua` | `[E]` yazıları büyütüldü | Varsayılan yazı çok küçüktü |
| `ox_doorlock/config.lua` | `DrawTextUI = true` | Kapıda "[E] Kilidi aç" yazısı çıksın |
| `ox_inventory/data/shops.lua` | `Eczane` dükkanı eklendi; polis cephaneliğine `polis_tablet` | `eczane` NPC'si için, konumsuz; polis tableti |
| `ox_inventory/data/items.lua` | `polis_tablet` eşyası (kullanınca `polistablet` açılır) | Polis tableti |
| `qbx_police/config/shared.lua` | MRPD mesai noktası kapatıldı | Yerine mesai NPC'si |
| `qbx_hud/html/ehud.js`, `ehud.css` (yeni), `index.html`, `app.js` | Oyuncu göstergeleri yeniden tasarlandı: ince yuvarlak neon halkalar, aynı stilde SVG ikonlar, değere göre renk geçişi, kritikte yanıp sönme; I menüsünde konum / ölçek / yüzde / parlama ayarı | Modern HUD. Gösterge mantığı (hudTick, dinamik gösterme ayarları) aynen duruyor |
| `qbx_hud/client/main.lua` | `hudtick` mesajına `inWater`; `car` mesajına `kmh`, `rpm`, `gear`, `engineOn`, `lights`, `engineHealth`, `vehClass` eklendi (`endAracVerisi`) | Karada Dayanıklılık, suda Oksijen; yeni araç HUD'u gerçek verilerle çalışsın. `useMPH` ve stres hız eşikleri değişmedi |
| `qbx_hud/client/ehud_harita.lua` (yeni), `fxmanifest.lua`, `main.lua` (LoadMap'te tek satır) | Kare harita qbx_hud orijinal yerinde (varsayılan 10 px sola); konum / boyut ve çerçeve ince ayarı I menüsünden (KVP `endHarita`, script başlarken de uygulanır). Harita kutusu hesaplanıp sayfaya gönderiliyor, ince yuvarlak çerçeve çiziliyor (büyük harita / gizli harita / duraklatmada gizli). Harita görünürken karakter göstergeleri haritanın sağında dikey. Eski gri `.square` çerçeve kapalı. Çerçeve ince ayarı varsayılanı 1920x1200 ekranda oyunda ölçüldü (33 / 14 px) | Modern minimap. GTA minimap'i, GPS ve ikonlar aynen çalışır |
| `qbx_hud/html` (araç HUD'u) | Eski hız / yakıt / irtifa / kemer göstergeleri yerine: büyük dijital KM/H, devir yayı (kırmızı bölge), vites (P/R/N/D+vites), yakıt ve motor sağlığı halkaları, motor / far / kemer ışıkları; helikopter-uçakta irtifa. I menüsünde konum ve ölçek | Karakter HUD'uyla aynı tasarım |
| `qbx_management`, `qbx_cityhall`, `qbx_ambulancejob`, `qbx_mechanicjob` `config/client.lua` | `useTarget = true` | E yazıları yerine Sol Alt, NPC'lerle çakışmasın |
| `qbx_core/config/shared.lua` | `serverName = 'Endcore RP'` | Sunucu adı |
| `illenium-appearance/shared/config.lua` | `UseTarget = false` ve tüm mağazalarda `usePoly = true`, `EnablePedsForShops = false` | Kıyafetçi / berber / dövme / estetikte mağazanın içinde her yerde [E]; satıcı NPC'sinde (`/npckoy`) Sol Alt da çalışır |
| `illenium-appearance/shared/theme.lua`, `web/dist/endcore.css` (yeni), `web/dist/index.html`, `fxmanifest.lua` | "endcore" teması + derlenmiş arayüzün üstüne stil: koyu cam panel, kart kart parçalar, mavi sayaçlar ve düğmeler. CSS derlemenin `sc-...` sınıflarına bağlı | Kıyafet menüsü diğer panellerle aynı görünsün |
| `illenium-appearance/locales/tr.lua` + `fxmanifest.lua` | Türkçe çeviri | Kıyafet editörü Türkçe |
| `scully_emotemenu/locales/tr.json`, `scully_emotemenu.cfg` | Türkçe çeviri, `pointKey ""` | Emote menüsü Türkçe; B tuşu emniyet kemerine kaldı |
| `mm_radio/locales/tr.json`, `npwd_qbx_garages/locales/tr.json`, `npwd_qbx_mail/locales/tr.json` | Türkçe çeviri | Telsiz, telefon garajı ve mail Türkçe |
| `loadscreen/html/assets/logo.png` | Endcore RP logosu | Yükleme ekranı |
| `cfg/ox.cfg`, `server.cfg` | `tr` dil ayarları, Endcore yükleme ekranı teması; `ox_target:defaults 0` (ox_target'ın hazır araç kapı / kaput / bagaj seçenekleri kapalı) | Türkçe ve tema; araç etrafında sadece `aracetkilesim` paneli kalsın |

Bu dosyaları kurmak için Qbox'taki aynı yoldaki dosyanın yerine kopyala. Qbox güncellenirse değişiklikleri yeniden uygulamak gerekir.

## Tuşlar

| Tuş | İş |
|---|---|
| Sol Alt | Etkileşim (NPC, kapı değil, araç etkileşimi) |
| E | Kapı kilidi, garaj noktaları |
| TAB / F1 | Envanter / hızlı slotlar |
| Z | Radyal menü |
| M | Telefon |
| F5 | Emote menüsü |
| B | Emniyet kemeri |
| J | Motor |
| L | Araç kilidi |
| F6 / F10 | Admin görevi / admin menüsü |
| O | Araç içi menü (cam, kapı, torpido) |
| U | Yere yığılma (emote menüsü, aç / kapa) |
| Sağ tık (basılı) | Emote / admin / araç menüsü açıkken kamera |
| E / G / X (sigara elindeyken) | Nefes çek / ağza al - ele al / at |

## İlk sunucu scriptleri (öğrenme)

| Script | Komutlar |
|---|---|
| `araba` | `/araba <model>`, `/garaj` (F5 menü), `/sil`; yeni araç çıkınca eskisi silinir |
| `komutlar` | `/tp`, `/can`, `/tamir` |
| `hizgostergesi` | Araçta km/s, vites, devir |
| `konumkaydet` | Çıktığın yerden devam |
| `dunya` | `/hava`, `/saat`, `/gece`, `/gunduz`, `/saatdondur` (admin) |
| `emote` | `/e <kod>`, F3 menü, X iptal |

## Kurulum notları

- `server.cfg.ornek` → `server.cfg` olarak kopyala, `LISANS_ANAHTARINI_BURAYA_YAZ` ve `FIVEM_ID` yerlerini doldur.
- Veritabanı: MariaDB, `root@localhost`, veritabanı adı `Qbox_0969A6`. MRPD kapıları için `qbox/sql/mrpd_kapilar.sql` çalıştır.
- `[huso]` klasörünü `resources` içine koy; `server.cfg`'de `ensure [huso]` var.

## Kullanılan hazır kaynaklar

Qbox txAdmin recipe: https://github.com/Qbox-project/txAdminRecipe (qbx_*, ox_lib, ox_inventory, ox_target, ox_doorlock, illenium-appearance, Renewed-Banking, scully_emotemenu, pma-voice, mm_radio, npwd ve diğerleri). Pillbox iç mekanı: Lorenc95 (NFRL lisansı).
