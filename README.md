# Çengel – Nostaljik Türkçe Çengel Bulmaca (iOS)

Eski gazete ve bulmaca dergilerindeki **çengel bulmacayı** iPhone'a taşıyan, tamamen
**çevrimdışı**, **reklamsız** ve **ücretsiz** bir SwiftUI oyunu.

- Sorular ızgaranın içindeki gri hücrelerde, yön okları (→ ↓ ↳ ↴) ile; bir hücrede iki soru olabilir
- Üstte büyük soru paneli (yön, harf sayısı, ilerleme, ipucu), altta oyun içi Türkçe klavye
- Doğru cevap yeşil; **tek harf yanlışsa yalnızca o harf** işaretlenir, daha fazlasında “Yanlış cevap!”
- Her bölümde **3 ipucu + 3 harf açma** hakkı (mağaza yok, satın alma yok)
- 1000 bölüm (6 zorluk kademesi), 366 günlük bulmaca, %10 civarı resimli soru (emoji görseller, çevrimdışı)
- Otomatik kayıt, kaldığın yerden devam, istatistikler, çözülen bulmacalar arşivi, ses/titreşim/yazı boyutu ayarları, “Nasıl Oynanır?” rehberi

## Klasör yapısı

```
ios/                      Xcode projesi (Cengel.xcodeproj) ve SwiftUI kaynakları
  Cengel/Model            Veri modelleri, bölüm ve ilerleme depoları
  Cengel/Game             Oyun ekranı, ızgara, soru paneli, klavye, oyun mantığı
  Cengel/Screens          Ana menü, bölüm seçimi, istatistik, ayarlar, arşiv, rehber
  Cengel/Resources        levels.json (üretilmiş bölümler)
tools/
  data/*.txt              Soru bankası (elle yazılmış sorular ve cevaplar)
  generate_levels.py      Izgara üreticisi → ios/Cengel/Resources/levels.json
```

## Çalıştırma

`ios/Cengel.xcodeproj` dosyasını Xcode 16 veya üstüyle açıp **Cengel** şemasını çalıştırın (iOS 17+).
Gerçek cihazda imzalama için *Signing & Capabilities* bölümünden kendi takımınızı seçin.

## Soru bankası ve bölüm üretimi

Bölümler soru bankasından çevrimdışı olarak bir kez üretilir ve uygulamaya gömülür:

```sh
python3 tools/generate_levels.py            # 1000 bölüm + 366 günlük bulmaca
```

Veri biçimi (`tools/data/*.txt`):

```
@kategori Türkiye Coğrafyası
@zorluk 1                         # 1 kolay, 2 orta, 3 zor
CEVAP | Soru | Ek ipucu (isteğe bağlı) | Emoji (isteğe bağlı → resimli soru)
@liste Antalya ilçesi: ALANYA, KEMER, KAŞ
```

Üretici; Türk alfabesi dışı harfleri, cevabı ele veren soruları ve ipuçlarını eler, aynı cevabın
farklı sorularını birleştirir, bir bölümde aynı cevabı asla iki kez kullanmaz ve önce hiç
kullanılmamış cevapları seçer. Bankada ~2.900 benzersiz cevap vardır. 1000 bölümün tamamında
hiçbir cevabın tekrar etmemesi için ~16.000 benzersiz cevap gerekir. Bu yüzden ilk bölümler
tekrarsızdır, sonraki bölümlerde cevaplar (mümkünse farklı soru metniyle) yeniden kullanılır.
Bankaya yeni satırlar eklemek ve betiği yeniden çalıştırmak tekrarları doğrudan azaltır.
