# Çengel — Tasarım Sözleşmesi

**Dünya:** iki mürekkepli Cumartesi bulmaca eki. Gri gazete kâğıdı, siyah baskı mürekkebi,
tramlı spot sarı. Oyuncunun yazdıkları "kalem katmanı"dır: mavi tükenmez.

## Renk
| Rol | Gündüz | Gece baskısı |
|---|---|---|
| Kâğıt | `#E6E2D6` | `#1B1A17` |
| Mürekkep | `#1C1B19` | `#ECE7DA` |
| Spot sarı (seçili soru, ana düğme) | `#F0BE2C` | `#E2B12A` |
| Kalem (oyuncu harfleri, seçim) | `#22408F` | `#9DB4F2` |
| Kırmızı (yalnızca hata ve damga) | `#BE3128` | `#F08A7F` |
| Çözüldü | `#D5E0C3` / `#2C5A22` | `#2D3A25` / `#A9D394` |

Kırmızı süs değildir; yalnızca yanlış harf ve "ÇÖZÜLDÜ" damgasında kullanılır.

## Yazı (OFL, uygulamaya gömülü)
- **Anton**: manşetler, düğmeler
- **Noticia Text**: metin, soru cümleleri
- **Barlow Condensed**: etiketler, ızgaradaki soru metinleri, klavye
- **Courier Prime**: veriler, süre, sayılar
- **Patrick Hand**: oyuncunun el yazısı harfleri

## Baskı dili
- Soru kutuları: düz, açık sarı zemin (`#F6E7B4`, gece `#3A3322`); okunurluk için tram yok.
- Resimli sorular: emoji orijinal renkleriyle (bayraklar tanınsın), üstünde yalnızca hafif bir baskı tramı (`PrintedEmoji`).
- Çift çizgi (kalın + ince) bölüm ayırıcıdır; kayık gölge, ikon kutusu ızgarası, başlık üstü etiketi yok.

## Hareket
- Basışta ölçek 0.97, easeOut 120 ms; ease-in yok, arayüz hareketi 300 ms altında.
- Klavyede animasyon yok (yüksek frekanslı yüzey).
- Çözülen kelime harf harf yeşile döner (35 ms aralık); damga yaylı iner.
- "Hareketi azalt" açıksa süpürme ve yay yerine düz geçiş.

## Platform
44 pt dokunma alanı, kenardan kaydırarak geri, Dinamik Yazı, Karanlık Mod birinci sınıf,
sistem kontrolleri (segmentli seçici, anahtar).
