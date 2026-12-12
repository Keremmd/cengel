#!/usr/bin/env python3
"""
Türkçe Vikisözlük dökümünden (kaikki.org tr-extract.jsonl.gz, CC BY-SA 4.0)
çengel bulmacaya uygun sözcük soruları üretir → tools/data/50_vikisozluk.txt

Kullanım:
  python3 tools/import_wiktionary.py <tr-extract.jsonl.gz> <tr_50k.txt>

tr_50k.txt: FrequencyWords (OpenSubtitles) Türkçe sıklık listesi; zorluk belirlemek için.

Seçim kuralları:
  - yalnız ad, sıfat ve belirteçler; 2–9 harf; tek sözcük; özel ad değil
  - çekim biçimleri, kısaltmalar, eski yazımlar atılır
  - tanım cevabı ya da cevabın kökünü içermez ("parlaklık: parlak olma durumu" gibi döngüsel tanımlar atılır)
  - en kısa uygun tanım soru, ikinci tanım ipucu olur
  - sıklık listesinde olmayan nadir sözcükler yalnız kısa ve türetilmemişse alınır (zorluk 3)
"""
import gzip
import json
import os
import re
import sys
import unicodedata

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "tools", "data", "50_vikisozluk.txt")

ALPHA = set("abcçdefgğhıijklmnoöprsştuüvyzâîû")
BAD_GLOSS = re.compile(
    r"sözcüğünün|çekim|çoğul|hâli\b|hali\b|halidir|yazımı|yazılışı|kısaltma|bkz|→|yönelme|belirtme|"
    r"ayrılma|bulunma|tamlayan|eski dilde|eskimiş|argo|kaba|küfür|cinsel|hakaret|aşağılayıcı|"
    r"fahişe|orospu|kaltak|sürtük|pezevenk|ibne|genelev|kerhane|müstehcen|uyuşturucu|esrar|tecavüz|zina|"
    r"düşkün kadın|hafifmeşrep|şehvet|cinsiyet organ|edep yeri|ayıp yer|dışkı|bok|çiş|sidik|osur|"
    r"ağız\b|yöresel|halk ağzında|mecaz|alay|sitem|\bişi\b|\bişi veya|olma durumu|olma işi|durumu$|biçimi$|sözcüğü|kelimesi|bir tür yazım|harfi|ünlem",
    re.I,
)
BAD_WORDS = {
    # gereksiz ya da uygunsuz olabilecek sözcükler (kaba/ayrımcı içerik süzgeci)
}
DERIVED_SUFFIXES = ("lık", "lik", "luk", "lük", "sızlık", "sizlik", "ma", "me", "maca", "mece", "ış", "iş", "uş", "üş",
                    "cı", "ci", "cu", "cü", "çı", "çi", "çu", "çü", "sız", "siz", "suz", "süz", "lı", "li", "lu", "lü",
                    "laşma", "leşme", "lanma", "lenme", "daş", "deş")


def norm(s):
    s = unicodedata.normalize("NFC", s)
    return s.replace("i", "İ").replace("ı", "I").upper().replace("Â", "A").replace("Î", "İ").replace("Û", "U")


def capitalize_tr(g):
    first = g[0]
    if first == "i":
        first = "İ"
    elif first == "ı":
        first = "I"
    else:
        first = first.upper()
    return first + g[1:]


def clean_gloss(g):
    g = g.replace("\n", " ").strip()
    g = re.sub(r"\([^)]*\)", "", g)  # parantez içleri (Latince adlar, kaynak notları)
    g = re.sub(r"\[[^\]]*\]", "", g)
    g = re.sub(r"\s+", " ", g).strip(" .;:,-–")
    if ";" in g:
        g = g.split(";")[0].strip()
    if not g:
        return ""
    return capitalize_tr(g)


def near_variant(word, gloss):
    """Tanım tek sözcükse ve cevaptan yalnızca bir harf farklıysa (yazım çeşidi) True."""
    a, b = norm(word), norm(gloss)
    if " " in b or abs(len(a) - len(b)) > 1:
        return False
    if len(a) == len(b):
        return sum(x != y for x, y in zip(a, b)) <= 1
    short, long_ = (a, b) if len(a) < len(b) else (b, a)
    return any(long_[:i] + long_[i + 1:] == short for i in range(len(long_)))


def leaks(word, gloss):
    w = norm(word)
    g = norm(gloss)
    if w in g:
        return True
    stem = w[: max(3, len(w) - 3)] if len(w) >= 6 else (w[:-1] if len(w) >= 4 else w)
    return len(stem) >= 3 and stem in g


def main(extract_path, freq_path):
    rank = {}
    with open(freq_path, encoding="utf-8") as f:
        for i, line in enumerate(f):
            parts = line.split()
            if parts:
                rank.setdefault(parts[0], i)

    entries = {}
    with gzip.open(extract_path, "rt", encoding="utf-8") as f:
        for line in f:
            if '"lang_code": "tr"' not in line:
                continue
            e = json.loads(line)
            if e.get("lang_code") != "tr" or e.get("pos") not in ("noun", "adj", "adv"):
                continue
            w = e.get("word", "")
            if not (2 <= len(w) <= 9) or not set(w) <= ALPHA or w in BAD_WORDS:
                continue
            glosses = []
            for s in e.get("senses", []):
                if "form_of" in s or "alt_of" in s:
                    continue
                tags = set(s.get("tags", [])) | set(s.get("raw_tags", []))
                if tags & {"obsolete", "archaic", "slang", "vulgar", "offensive", "dialectal", "eskimiş", "argo", "kaba", "ağız"}:
                    continue
                for g in s.get("glosses", []):
                    if BAD_GLOSS.search(g):
                        continue
                    c = clean_gloss(g)
                    if (3 <= len(c) <= 60 and not leaks(w, c) and not near_variant(w, c)
                            and not re.match(r"(Bu|Şu|O|Bunun|Bunlar)\b", c)):
                        glosses.append(c)
            if glosses:
                entries.setdefault(w, []).extend(glosses)

    out = {1: [], 2: [], 3: []}
    for w, gl in entries.items():
        uniq = []
        for g in gl:
            if g not in uniq:
                uniq.append(g)
        # Ana anlam (ilk tanım) kısaysa onu, değilse en kısa tanımı soru yap
        primary = uniq[0] if len(uniq[0]) <= 45 else min(uniq, key=len)
        rest = [g for g in uniq if g != primary]
        uniq = [primary] + sorted(rest, key=len)
        r = rank.get(w)
        if r is not None and r < 12000:
            level = 1 if len(w) <= 7 else 2
        elif r is not None:
            level = 2
        else:
            # Nadir sözcük: yalnızca kısa tanımlı ve türetilmemişse
            if len(uniq[0]) > 26 or len(w) < 3 or (len(w) > 4 and w.endswith(DERIVED_SUFFIXES)):
                continue
            level = 3
        clue = uniq[0]
        hint = uniq[1] if len(uniq) > 1 and len(uniq[1]) <= 70 else ""
        out[level].append((norm(w), clue, hint))

    with open(OUT, "w", encoding="utf-8") as f:
        f.write("# Türkçe Vikisözlük'ten (CC BY-SA 4.0) otomatik derlenmiş sözcük soruları\n")
        f.write("# Kaynak: https://tr.wiktionary.org (kaikki.org wiktextract dökümü)\n")
        f.write("@kategori Sözcük Bilgisi\n")
        for level in (1, 2, 3):
            f.write(f"@zorluk {level}\n")
            for w, clue, hint in sorted(out[level]):
                clue = clue.replace("|", "/")
                hint = hint.replace("|", "/")
                f.write(f"{w} | {clue}" + (f" | {hint}" if hint else "") + "\n")
    print({k: len(v) for k, v in out.items()}, "→", os.path.relpath(OUT, ROOT))


if __name__ == "__main__":
    main(sys.argv[1], sys.argv[2])
