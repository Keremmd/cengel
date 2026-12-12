# Çengel – Nostaljik Türkçe Çengel Bulmaca (iOS)

Eski gazete ve bulmaca dergilerindeki **çengel bulmacayı** iPhone'a taşıyan, tamamen
**çevrimdışı**, **reklamsız** ve **ücretsiz** bir SwiftUI oyunu.

- Sorular ızgaranın içindeki gri hücrelerde, yön okları (→ ↓ ↳ ↴) ile; bir hücrede iki soru olabilir
- Soru paneli (yön, harf sayısı, ilerleme, ipucu) ekranın üstünde ya da klavyenin üstünde (Ayarlar'dan seçilir), altta Q-W-X'li Türkçe Q klavye
- Doğru cevap yeşil; **tek harf yanlışsa yalnızca o harf** işaretlenir, daha fazlasında “Yanlış cevap!”
- Her bölümde **3 ipucu + 3 harf açma + 1 rastgele** (ızgaranın farklı yerlerinde 4 harf) hakkı (mağaza yok, satın alma yok)
- 1000 bölüm (6 zorluk kademesi), 366 günlük bulmaca, emoji ve bayrak görselli resimli sorular (çevrimdışı)
- Otomatik kayıt, kaldığın yerden devam, istatistikler, çözülen bulmacalar arşivi, ses/titreşim/yazı boyutu ayarları, “Nasıl Oynanır?” rehberi

## Klasör yapısı

```
ios/                      Xcode projesi (Cengel.xcodeproj) ve SwiftUI kaynakları
  Cengel/Model            Veri modelleri, bölüm ve ilerleme depoları
  Cengel/Game             Oyun ekranı, ızgara, soru paneli, klavye, oyun mantığı
  Cengel/Screens          Ana menü, bölüm seçimi, istatistik, ayarlar, arşiv, rehber
  Cengel/Resources        levels.json (üretilmiş bölümler)
tools/
  data/0*.txt, 1*.txt     Elle yazılmış sorular (coğrafya, kelimeler, kültür, bilim, resimli…)
  data/50_vikisozluk.txt  Vikisözlük'ten derlenen sözcük tanımları (import_wiktionary.py)
  data/6*_wd_*.txt        Wikidata'dan derlenen ilçe, coğrafya, ünlü, eser, canlı soruları (import_wikidata.py)
  generate_levels.py      Izgara üreticisi → ios/Cengel/Resources/levels.json
  import_wiktionary.py    kaikki.org Türkçe Vikisözlük dökümünden sözcük soruları üretir
  fetch_wikidata.sh       wikidata_queries/*.rq sorgularını çalıştırır
  import_wikidata.py      Wikidata sonuçlarından soru dosyaları üretir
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
farklı sorularını birleştirir ve **önce hiç kullanılmamış cevapları** seçer. Kategori sınırları her
bölümde kalan cevap oranına göre ayarlanır; böylece hiçbir kategori erken tükenmez. Resimli sorular
1000 bölüme eşit yayılır.

### Soru bankası

| Kaynak | Ne | Lisans |
|---|---|---|
| Elle yazılmış (`tools/data/0*.txt`, `1*.txt`) | İller, ilçeler, dünya coğrafyası, eş anlamlılar, doğa, mutfak, kültür, bilim, emoji ve bayrak soruları | Proje |
| [Türkçe Vikisözlük](https://tr.wiktionary.org) ([kaikki.org](https://kaikki.org) dökümü) | Sözcük tanımları (bulmaca kelimeleri) | CC BY-SA 4.0 |
| [Wikidata](https://www.wikidata.org) | İlçeler, şehir/nehir/dağ/göl/ada, ünlüler, eserler, canlılar, ülke adları | CC0 |
| [FrequencyWords](https://github.com/hermitdave/FrequencyWords) (OpenSubtitles) | Kelime sıklığı → zorluk derecesi | CC BY-SA 4.0 |

Bankada ~16.500 benzersiz cevap ve ~20.000 soru vardır. 1000 bölümdeki ~15.300 sorunun neredeyse
tamamında cevaplar bölümler arasında **tekrar etmez** (tekrarlar en fazla birkaç bölümle sınırlıdır).
Günlük bulmacalar aynı bankadan ayrı bir tohumla üretilir.

Bankayı yeniden oluşturmak için:

```sh
python3 tools/import_wiktionary.py tr-extract.jsonl.gz tr_50k.txt     # → data/50_vikisozluk.txt
sh tools/fetch_wikidata.sh /tmp/wd && python3 tools/import_wikidata.py /tmp/wd   # → data/6*_wd_*.txt
python3 tools/generate_levels.py
```
