# 🌋 Volcano Mine Tycoon (Volkan Madeni Tycoon)

**Hikaye:** Kor Dağı yüzyıllardır uyuyordu. Bugün uyandı ve lavı paha biçilmez mücevherler döküyor.
Volkanın çevresine maden kur, patlamalardan sağ çık, ateş hayvanları çıkar ve volkanın kalbine inerek **Volkan Kralı** ol!

## Nasıl açılır
`VolkanMadeniTycoon.rbxl` dosyasını Roblox Studio ile aç ve **Oyna**'ya bas. Harita, volkan ve arayüz oyun başlarken otomatik kurulur.

## Oynanış
| Sistem | Ne yapar |
|---|---|
| 🗺️ Harita | Terrain ile yapılmış ada: gerçek volkan konisi ve parlayan krater, okyanus ve plajlar, tepeler, 3 lav nehri ve lav gölü (fışkıran gayzerlerle), meşaleli yollar, yanık ağaçlar, palmiyeler, kristal kümeleri ve antik harabeler. |
| 🎬 Giriş sinematiği | İlk girişte kamera volkanı gezer ve hikâyeyi anlatır (atlanabilir). Bu sırada bütün arayüz gizlenir. |
| 🏗️ İnşa menüsü | Sağ tarafta. O an alınabilen binalar kartlar halinde listelenir; görevdeki bina parlar ve bir el işareti onu gösterir. |
| 🔊 Ses | Tıklama, satın alma, görev, hata, patlama ve kazı sesleri var. Sağ üstteki düğmeyle tüm sesler kapatılabilir. |
| ➡️ Yön oku | Parlayan bir iz, hedefin üstünde zıplayan bir ok, metre cinsinden mesafe ve ekran kenarında bir yön oku. Oyuncuya her an nereye gideceğini gösterir. |
| 📜 Görevler | 10 adımlık eğitim görevi, ardından sonsuz tekrarlanan ve zorlaşan görevler. Hepsi para veya mücevher ödüllü. |
| 🏗️ 20 bina | 2 konveyör, 8 matkap, 4 geliştirici (Kırıcı, Eritici, Kristalleştirici, Ejderha Dökümhanesi), 6 dekor. Her kartta ne işe yaradığı yazıyor. |
| ⛏️ Kazı | Arsadaki lav kayalarına tıklanır; para ve mücevher düşer. Merkezdeki Demirci'den 6 seviye kazma alınır. |
| 🌋 Patlama | 5 dakikada bir volkan patlar: üretim iki katına çıkar, lav bombaları düşer, magma çekirdekleri toplanır. Ekranda geri sayım görünür. |
| 🐾 Evcil hayvanlar | 3 yumurta ve 12 hayvan (Sıradan'dan Mitik'e). Yumurta açılma animasyonu var, hayvanlar oyuncuyu takip eder ve para bonusu verir. |
| 🌀 İniş (Rebirth) | Kor Parçaları, kalıcı para bonusu ve yeni bir derinlik verir (Lav Mağaraları → Donmuş Derinlikler → Kristal Uçurum → Ejderhanın Kalbi). Arsanın renkleri değişir. |
| 🔮 Kalıcı geliştirmeler | Kor Parçalarıyla alınan 6 geliştirme; iniş yapınca sıfırlanmaz. |
| 🎁 Günlük ödül | 7 günlük seri. Ayrıca oyuncu yokken madeni %25 hızla para kazanmaya devam eder. |

İlk inişe yaklaşık 30–40 dakikada ulaşılıyor. Sonraki inişler pet ve bonuslarla hızlanıyor.

## 💰 Para kazanma
Creator Dashboard → oyunun → Monetization bölümünden ürünleri oluştur. Sonra ID'leri `src/shared/Config.luau` dosyasındaki `id = 0` yerlerine yaz (Studio'da: `ReplicatedStorage > VolcanoShared > Config`).
- **Game Pass:** 2x Cash, Auto Collect, Lava Shield, Lucky Hatch, +2 Pet Slots, VIP Miner
- **Developer Product:** 3 mücevher paketi, Cash Crate, **Summon Eruption** (tüm sunucuda patlama başlatır)

## 🎵 Müzik
Müzik için Roblox'un ücretsiz lisanslı parçaları kullanılabilir:
1. Studio'da Araç Kutusu → Creator Store → **Audio** sekmesini aç ve örneğin "epic adventure", "volcano" gibi kelimelerle ara.
2. Beğendiğin parçaya sağ tıkla → **Copy Asset ID**.
3. ID'yi `Config.Music` listesine (normal müzik) ya da `Config.EruptionMusic`'e (patlama müziği) yaz.

## 🧱 Kütüphane (Creator Store) modelleri
1. Studio → **Game Settings → Security → Allow Loading Third Party Assets**'i aç.
2. Araç Kutusu'nda beğendiğin ücretsiz modele sağ tıkla → **Copy Asset ID**.
3. ID'yi `Config.LibraryModels` listesine yaz. Model, volkanın çevresinde belirttiğin açıya ve uzaklığa yerleşir.

Bu modellerin içindeki scriptler Roblox tarafından otomatik kapatılır, yani güvenlidir.

## 🌍 Çeviri
- **Türkçe:** `src/loc/Turkish.csv` dosyasında hazır. Oyuncunun dili Türkçe ise oyun direkt Türkçe görünür.
- **Diğer diller:** Creator Dashboard → Localization: Source language = English, Automatic Translation açık.
- **Studio'da Türkçe test:** Test sekmesi → Player Emulator → Locale = tr-tr.

## Ayarlar
- Game Settings → Security → **Enable Studio Access to API Services** (kayıt sistemi için).
- **Max Players = 6** (6 arsa var).

## Kod yapısı
```
src/shared/Config.luau      denge, içerik, görevler, hayvanlar, ürün ID'leri
src/shared/PetModels.luau   hayvan modelleri
src/server/Main.server.luau ekonomi, kazı, patlama, hayvanlar, görevler, kayıt, satın alımlar
src/server/World.luau       ışık, volkan, merkez binalar, arsalar
src/server/Blueprints.luau  tüm bina, cevher ve kaya modelleri
src/client/Kit.luau         arayüz tasarım sistemi
src/client/HUD.client.luau  para çubuğu, görev kartı, menü, paneller
src/client/Pets.client.luau envanter, yumurta animasyonu, takip eden hayvanlar
src/client/Guide.client.luau yön oku ve giriş sinematiği
src/loc/Turkish.csv         Türkçe çeviri tablosu
```
