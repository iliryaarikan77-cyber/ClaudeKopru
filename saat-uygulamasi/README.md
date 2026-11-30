# Claude Saat: Huawei Watch GT 6 için Claude

Saatten klavyeyle yazıp Claude'dan cevap almak. iPhone, arka planda köprü görevi görüyor.

```
[Saat: klavye + sohbet]  --Bluetooth / Wear Engine-->  [iPhone: Claude Köprüsü]  --internet-->  [Claude API]
```

## Yol haritası

| Aşama | Ne | Durum |
|---|---|---|
| 0 | Huawei Developer hesabı + kimlik doğrulama + **Wear Engine hizmet başvurusu** (onay birkaç gün sürebilir, hemen başla) | Sende |
| 1 | Saat arayüzü: sohbet ekranı + Türkçe klavye (simülatörde çalışır) | ✅ Bu klasör |
| 2 | Saat tarafında gerçek köprü: `common/bridge.js` dosyasını Wear Engine P2pClient ile değiştirmek | Sırada |
| 3 | iPhone "Claude Köprüsü" uygulaması: Swift + Wear Engine iOS SDK + Claude API. Hızlı Aktar'daki gibi GitHub Actions ile derlenip Sideloadly ile yüklenecek | Sırada |
| 4 | Saate yükleme: AppGallery Connect **Open Testing** ile sadece kendi hesabına yayınlamak | En riskli adım |

## Aşama 1'i çalıştırmak (Legion'da)

1. **DevEco Studio**'yu kur (developer.huawei.com, Windows sürümü).
2. **Create Project → [Lite] Empty Ability** seç (Lite Wearable).
3. Proje içinde `entry/src/main/js/default/` klasörünü aç:
   - `pages/index/` içindeki 3 dosyayı (`index.hml`, `index.css`, `index.js`) bu klasördekilerle **değiştir**.
   - `common/` klasörü yoksa oluştur ve `bridge.js` dosyasını içine koy.
4. Sağdaki **Previewer**'ı (önizleme) aç ya da **Lite Wearable Simulator**'ı çalıştır.
5. Test et: **Yaz** → harflere dokun → **Gönder**. 1 saniye sonra sahte cevap gelmeli.

### Bir şey bozuksa
- Klavye tuşları tepki vermiyorsa: `onclick="press($item)"` söz dizimi bu SDK sürümünde farklı olabilir. Hata mesajını bana gönder.
- Türkçe karakterler (ı, ş, ğ) kare kutu olarak görünüyorsa: saatin fontu desteklemiyor demektir. Bunu gerçek saatte de kontrol edeceğiz.
- Önizlemenin ekran görüntüsünü at, düzeni birlikte ayarlarız.

## Bilinen riskler
- **Saate yükleme:** Huawei'nin normal test yöntemi Huawei telefon + DevEco Assistant istiyor. iPhone'a bağlı saat için tek yol AppGallery Open Testing.
- **iPhone arka planı:** iOS'ta saat, telefondaki uygulamayı kendisi açamıyor. Köprü uygulamasının arka planda açık kalması gerekecek (Aşama 3'te çözeceğiz).
- **Klavye:** Saatin kendi klavyesini uygulama içinde çağırmak güvenilir olmadığı için kendi klavyemizi yaptık.
