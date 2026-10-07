# 🌻 Bloom Valley (Çiçek Vadisi)

**Hikâye:** Çiçek Vadisi bir zamanlar dünyanın en güzel bahçesiydi, ama uzun bir kış bütün çiçekleri dondurdu. Şimdi bahar geri geldi.
Sihirli tohumlar ek, nadir meyveler yetiştir, hava mutasyonlarını yakala ve vadiyi yeniden canlandır.

Tür: Roblox'ta şu an en popüler türlerden biri olan bahçe yetiştirme (Grow a Garden tarzı).

## Nasıl açılır
1. `CicekVadisi.rbxl` dosyasını Studio'da aç.
2. **Game Settings → Security → "Allow Loading Third Party Assets"** ayarını AÇ. Bu ayar olmadan kütüphane modelleri yüklenemez ve oyun yedek modellerle açılır.
3. **Oyna**'ya bas.

## 📚 Kütüphane (Creator Store) kullanımı
Oyun her açılışta Creator Store'da kendisi arama yapıyor:
- **Modeller:** Her bitki (havuç, çilek, mısır, elma ağacı, kaktüs, ejder meyvesi…), köy binaları (pazar tezgâhı, tohum dükkânı, evcil hayvan dükkânı, yel değirmeni, çeşme, sokak lambası), bahçe kulübeleri ve haritadaki ağaçlar `InsertService:GetFreeModelsAsync` ile aranır, `AssetService:LoadAssetAsync` ile yüklenir.
- **Güvenlik:** Yüklenen modellerin içindeki scriptler hem Roblox tarafından hem de oyunun kodu tarafından silinir.
- **Boyut:** Modeller otomatik olarak doğru boyuta getirilir.
- **Müzik:** `AssetService:SearchAudioAsync` ile "relaxing farm", "peaceful garden" gibi aramalarla bulunur ve sırayla çalar. Çalınamayan parça atlanır.
- **Yedek:** Bir model bulunamaz ya da yüklenemezse koddan yapılmış yedek model kullanılır; oyun her durumda çalışır.
- **Arama kelimeleri:** `src/shared/Config.luau` dosyasındaki `search` alanlarından değiştirilebilir.

## Oynanış
| Sistem | Ne yapar |
|---|---|
| 🌱 Ekme | Alttaki tohum çubuğundan tohum seçilir, bahçedeki boş tarha tıklanır. |
| ⏳ Büyüme | Bitkiler sen oyunda değilken de büyür (12 saate kadar). Her tarhın üstünde kalan süre yazar. |
| 🧺 Hasat | Olgunlaşan bitki parlar ve üstünde "Hazır!" yazar; tıklayınca hasat edilir. Çalılar ve ağaçlar tekrar tekrar meyve verir. |
| 💰 Pazar | Köydeki Pazar'da çantadaki her şey satılır. |
| 🛒 Tohum dükkânı | Ekranın sağında, 12 tohum (Sıradan → Mitik). Stok her 5 dakikada bir herkes için yenilenir; nadir tohumlar az çıkar. |
| 🌦️ Hava olayları | Yağmur, fırtına (yıldırım bitkilere düşer), kar, yıldız yağmuru, gökkuşağı. Gökyüzü, ışık ve parçacıklar değişir. |
| ✨ Mutasyonlar | Islak x2, Donmuş x4, Altın x5, Yıldızlı x8, Elektrikli x10, Gökkuşağı x25. Mutasyonlu bitkiler o renkte parlar. |
| 🐾 Evcil hayvanlar | 3 yumurta, 11 hayvan. Her biri büyüme hızı, satış fiyatı ya da şans bonusu verir ve oyuncuyu takip eder. |
| 🏡 Bahçe | 12 tarha kadar açılır, sırt çantası büyütülür. |
| 📜 Görevler ve ok | 10 adımlık eğitim, ardından sonsuz görevler. Ok dünyadaki hedefi gösterir; tohum dükkânı ve Bahçe menüsü gibi arayüz hedefleri parlayarak işaretlenir. |
| 🎬 Giriş | İlk girişte hikâye sinematiği oynar; bu sırada arayüz gizlenir. |
| 🔊 Ses | Efektler, kütüphaneden müzik ve sağ üstte ses açma/kapama düğmesi. |
| 🎁 Günlük ödül | 7 günlük seri; her gün altın ve tohum. |

## 💰 Para kazanma
`src/shared/Config.luau` dosyasındaki `id = 0` yerlerine kendi ID'lerini yaz.
- **Game Pass:** 2x Altın, Her Yerden Sat, Süper Gübre, Şanslı Bahçıvan, Dev Çanta, +2 Hayvan Yuvası
- **Ürün:** Anında Stok Yenile, Gökkuşağı Çağır (tüm sunucu için), Her Şeyi Büyüt, Altın Kesesi

## 🌍 Çeviri
- **Türkçe:** 406 cümlelik Türkçe tablo `src/loc/Turkish.csv` dosyasında hazır.
- **Diğer diller:** Roblox'un otomatik çevirisi.
- **Studio'da Türkçe test:** Test → Player Emulator → Locale = tr-tr.

## Ayarlar
- Enable Studio Access to API Services (kayıt için)
- Allow Loading Third Party Assets (kütüphane için)
- Max Players = 6
