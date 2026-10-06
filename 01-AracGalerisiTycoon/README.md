# 🚗 Dream Car Dealership Tycoon (Araç Galerisi Tycoon)

**Hikaye:** Deden sana paslı eski garajını bıraktı. Montaj hatları kur, arabaları yıka, boya, modifiye et;
cam vitrinli lüks bir galeri aç ve şehrin en büyük araba galerisi ol!

## Nasıl açılır (en kolay)
1. `AracGalerisiTycoon.rbxl` dosyasını Roblox Studio ile aç.
2. **Play**'e bas. Harita, 6 arsa, binalar ve arayüz oyun başlarken koddan otomatik inşa edilir.

## Oynanış
- Oyuncu girince boş bir arsa otomatik onun olur ve oraya ışınlanır.
- Yeşil butonlara basarak inşa eder (kırmızı = paran yetmiyor). Her binadan sonra yeni butonlar açılır.
- **5 montaj hattı**: Klasik → Sedan → Spor → Süper → Altın Hiper araba. Arabalar bant üzerinde **Sales Bay**'e gider ve satılır.
- **Yükselticiler**: Oto Yıkama (x1.25, arabalar parlar), Boya Atölyesi (x1.5, renk değişir), Tuning (x1.75, neon alt ışık).
- **Dekorlar** pasif gelir verir: mermer zemin, cam duvarlar, neon tabela, cam çatı, dönen sergi platformu, palmiye bahçesi, VIP salon, pervanesi dönen helikopterli çatı pisti.
- Para **kasada** birikir; kasanın yanındaki yeşil pada basıp toplanır.
- **Rebirth**: her seferinde kalıcı +%50 para.
- İlerleme DataStore ile kaydedilir (otomatik kayıt + çıkışta kayıt).

## 💰 Para kazanma (yapman gerekenler)
1. Oyunu Roblox'a yayınla (File → Publish to Roblox).
2. Creator Dashboard → oyunun → **Monetization**:
   - 4 Game Pass oluştur: *2x Cash, Auto Collect, Turbo Factory, VIP Dealer*
   - 3 Developer Product oluştur: *Small Cash Bag, Cash Briefcase, Bank Vault*
3. Aldığın ID'leri `src/shared/Config.luau` içindeki `id = 0` yerlerine yaz (Studio'da `ReplicatedStorage > TycoonShared > Config`).
   ID 0 olanlar mağazada görünür ama satın alma açılmaz.
4. Kayıt için: Game Settings → Security → **Enable Studio Access to API Services** açık olsun.
5. Game Settings → Places → **Max Players = 6** (6 arsa var).

## 🌍 Otomatik çeviri
Tüm metinler İngilizce sabit cümleler; sayılar ayrı etiketlerde (cümle birleştirme yok), böylece Roblox çevirisi her cümleyi yakalar.
Creator Dashboard → Localization: **Source language = English**, **Automatic Text Capture** ve **Automatic Translation** açık; istediğin dilleri (Türkçe dahil) ekle.

## Kod yapısı (Rojo)
```
src/shared/Config.luau     -- fiyatlar, gelirler, game pass/ürün ID'leri, ipuçları
src/shared/Format.luau     -- $1.5K gibi sayı formatı
src/server/Main.server.luau-- ekonomi, butonlar, üretim bandı, rebirth, kayıt, satın alımlar
src/server/World.luau      -- ışıklandırma, harita, 6 arsa
src/server/Blueprints.luau -- tüm binalar ve araba modelleri
src/server/Data.luau       -- DataStore
src/client/UI.client.luau  -- HUD, mağaza, rebirth, bildirimler
```
Kodu değiştirirsen: `rojo build -o AracGalerisiTycoon.rbxl` ya da `rojo serve` + Studio Rojo eklentisi.
