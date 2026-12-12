#!/usr/bin/env python3
"""
Wikidata (CC0) sorgu sonuçlarından çengel bulmaca soruları üretir.

Kullanım:
  python3 tools/import_wikidata.py <wd_*.json dosyalarının klasörü>

Sorgular tools/wikidata_queries/*.rq içindedir; her biri query.wikidata.org üzerinde
çalıştırılıp wd_<ad>.json olarak kaydedilir (bkz. tools/fetch_wikidata.sh).
Çıktı: tools/data/6x_wd_*.txt
"""
import json
import os
import re
import sys
import unicodedata
from collections import defaultdict

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
DATA = os.path.join(ROOT, "tools", "data")
ALPHA = set("ABCÇDEFGĞHIİJKLMNOÖPRSŞTUÜVYZ")


def norm(s):
    s = unicodedata.normalize("NFC", s)
    s = s.replace("i", "İ").replace("ı", "I").upper()
    s = s.replace("Â", "A").replace("Î", "İ").replace("Û", "U")
    return re.sub(r"[\s\-'’.]", "", s)


def usable(answer, max_len=9):
    return 2 <= len(answer) <= max_len and set(answer) <= ALPHA


def rows(folder, name):
    """Sorgu sonucunu okur; zaman aşımında yarım kalmış JSON'dan da kurtarabildiğini alır.
    wd_<ad>.json ve parça dosyaları (wd_<ad>__*.json) birleştirilir."""
    import glob
    paths = sorted(glob.glob(os.path.join(folder, f"wd_{name}.json")) + glob.glob(os.path.join(folder, f"wd_{name}__*.json")))
    out = []
    for path in paths:
        out.extend(_rows_from(path))
    return out


def _rows_from(path):
    raw = open(path, encoding="utf-8", errors="ignore").read()
    try:
        data = json.loads(raw, strict=False)
        return [{k: v["value"] for k, v in b.items()} for b in data["results"]["bindings"]]
    except Exception:
        out = []
        for m in re.finditer(r"\{\s*(\"[^{}]*?\"\s*:\s*\{[^{}]*\}\s*,?\s*)+\}", raw):
            try:
                b = json.loads(m.group(0), strict=False)
                out.append({k: v["value"] for k, v in b.items() if isinstance(v, dict) and "value" in v})
            except Exception:
                pass
        return out


# --- Türkçe ekler ----------------------------------------------------------

BACK = set("aıouâû")
FRONT = set("eiöüî")
HARD = set("fstkçşhp")


def last_vowel(word):
    for ch in reversed(word.lower()):
        if ch in BACK or ch in FRONT:
            return ch
    return "e"


def locative(name):
    """Fransa → Fransa'da, Nepal → Nepal'de, Irak → Irak'ta, Birleşik Krallık → ...'ta"""
    last_word = name.split()[-1]
    v = last_vowel(last_word)
    vowel = "a" if v in BACK else "e"
    end = last_word[-1].lower()
    possessive = len(name.split()) > 1 and end in "ıiuü"
    if possessive:
        return f"{name}'n{'d'}{vowel}"
    cons = "t" if end in HARD else "d"
    return f"{name}'{cons}{vowel}"


SKIP_COUNTRY = {"Türkiye"}


def is_label_ok(label):
    return label and not re.match(r"^Q\d+$", label) and "(" not in label and "," not in label


def write(fname, header, sections):
    """sections: [(kategori, zorluk, [(cevap, soru, ipucu)])]"""
    path = os.path.join(DATA, fname)
    count = 0
    with open(path, "w", encoding="utf-8") as f:
        f.write(f"# {header}\n# Kaynak: Wikidata (CC0) — otomatik üretildi, elle düzenlemeyin\n")
        for category, level, items in sections:
            if not items:
                continue
            f.write(f"@kategori {category}\n@zorluk {level}\n")
            for a, q, h in sorted(set(items)):
                f.write(f"{a} | {q.replace('|', '/')}" + (f" | {h.replace('|', '/')}" if h else "") + "\n")
                count += 1
    print(f"{fname}: {count}")


TURKISH_WORDS = set()


def looks_turkish(label):
    low = label.lower()
    if set(low) & set("çğıöşü"):
        return True
    words = re.split(r"[\s\-]+", low)
    return all(w in TURKISH_WORDS for w in words if w)


def main(folder):
    freq = os.path.join(folder, "tr_50k.txt")
    if os.path.exists(freq):
        for line in open(freq, encoding="utf-8"):
            parts = line.split()
            if parts:
                TURKISH_WORDS.add(parts[0])
    # İlçeler
    items = []
    for r in rows(folder, "ilce"):
        d, p = r.get("dLabel", ""), r.get("pLabel", "")
        if not (is_label_ok(d) and is_label_ok(p)) or d.lower().startswith("merkez"):
            continue
        a = norm(d)
        if usable(a) and norm(p) != a:
            items.append((a, f"{p} ilçesi", ""))
    write("60_wd_ilceler.txt", "Türkiye'nin ilçeleri", [("Türkiye'nin İlçeleri", 3, items)])

    # Coğrafya
    geo = defaultdict(list)
    for r in rows(folder, "sehir"):
        c, k = r.get("cLabel", ""), r.get("kLabel", "")
        if not (is_label_ok(c) and is_label_ok(k)) or k in SKIP_COUNTRY:
            continue
        a = norm(c)
        if usable(a) and a != norm(k):
            pop = float(r.get("pop", 0) or 0)
            geo[2 if pop > 2_000_000 else 3].append((a, f"{locative(k)} bir şehir", ""))
    for name, word in (("nehir", "nehir"), ("dag", "dağ"), ("gol", "göl"), ("ada", "ada")):
        for r in rows(folder, name):
            label = r.get("rLabel") or r.get("mLabel") or ""
            k = r.get("kLabel", "")
            if not (is_label_ok(label) and is_label_ok(k)):
                continue
            base = re.sub(r"\s+(Nehri|Irmağı|Çayı|Dağı|Gölü|Adası|Dağları)$", "", label)
            a = norm(base)
            if not usable(a) or a == norm(k):
                continue
            if k in SKIP_COUNTRY:
                q = {"nehir": "Türkiye'de bir akarsu", "dağ": "Türkiye'de bir dağ",
                     "göl": "Türkiye'de bir göl", "ada": "Türkiye'ye ait bir ada"}[word]
            else:
                q = f"{locative(k)} bir {word}"
            geo[3].append((a, q, f"{label}" if norm(label) != a and a not in norm(q) else ""))
    write("61_wd_cografya.txt", "Dünya şehirleri, nehirleri, dağları, gölleri ve adaları",
          [("Dünya Coğrafyası", lvl, geo[lvl]) for lvl in (2, 3)])

    # Ünlüler: "Şarkıcı Barış ..." → MANÇO
    occupation_priority = [
        "romancı", "yazar", "şair", "şarkıcı", "oyuncu", "sinema oyuncusu", "film oyuncusu", "televizyon oyuncusu",
        "besteci", "müzisyen", "ressam", "heykeltıraş", "mimar", "yönetmen", "film yönetmeni", "futbolcu",
        "basketbolcu", "voleybolcu", "güreşçi", "halterci", "atlet", "teniscisi", "fizikçi", "kimyager",
        "matematikçi", "biyolog", "astronom", "filozof", "tarihçi", "gazeteci", "siyasetçi", "sosyolog",
        "mucit", "kâşif", "piyanist", "kemancı", "rapçi", "komedyen", "sunucu", "fotoğrafçı", "karikatürist",
    ]
    rank = {o: i for i, o in enumerate(occupation_priority)}
    min_links = {"turkkisi": 14, "dunyakisi": 90}
    strict_occ = {"futbolcu", "siyasetçi", "basketbolcu", "voleybolcu", "sunucu", "televizyon oyuncusu"}
    for name, level_of in (("turkkisi", lambda sl: 2 if sl > 40 else 3), ("dunyakisi", lambda sl: 2 if sl > 150 else 3)):
        people = defaultdict(lambda: {"given": set(), "family": set(), "occ": set(), "sl": 0})
        for r in rows(folder, name):
            p = people[r.get("p", "")]
            p["given"].add(r.get("givenLabel", ""))
            p["family"].add(r.get("familyLabel", ""))
            p["occ"].add(r.get("occLabel", ""))
            p["sl"] = max(p["sl"], int(r.get("sl", 0) or 0))
        bucket = defaultdict(list)
        for p in people.values():
            if len(p["given"]) != 1 or len(p["family"]) != 1:
                continue
            given, family = next(iter(p["given"])), next(iter(p["family"]))
            if not (is_label_ok(given) and is_label_ok(family)):
                continue
            occs = sorted((o for o in p["occ"] if o in rank), key=lambda o: rank[o])
            if not occs:
                continue
            a = norm(family)
            if not usable(a) or a in norm(given):
                continue
            occ = occs[0]
            need = min_links[name] * (2 if occ in strict_occ else 1)
            if p["sl"] < need:
                continue
            q = f"{occ[0].upper()}{occ[1:]} {given} ..."
            h = f"Soyadı sorulan ünlü: {', '.join(occs[:3])}"
            bucket[level_of(p["sl"])].append((a, q, h))
        write(f"62_wd_{name}.txt", "Ünlü kişilerin soyadları",
              [("Ünlüler", lvl, bucket[lvl]) for lvl in (2, 3)])

    # Eserler ve filmler
    works = []
    for r in rows(folder, "eser"):
        b, fam = r.get("bLabel", ""), r.get("familyLabel", "")
        if not (is_label_ok(b) and is_label_ok(fam)) or len(b) > 30 or re.search(r"\d", b):
            continue
        a = norm(fam)
        if usable(a) and a not in norm(b):
            works.append((a, f"'{b}' adlı eserin yazarı", "Yazarın soyadı"))
    films = []
    for r in rows(folder, "film"):
        f_, fam = r.get("fLabel", ""), r.get("familyLabel", "")
        if not (is_label_ok(f_) and is_label_ok(fam)) or len(f_) > 30:
            continue
        a = norm(fam)
        if usable(a) and a not in norm(f_):
            year = r.get("year", "")
            films.append((a, f"'{f_}' filminin yönetmeni", f"{year} yapımı film; yönetmenin soyadı" if year else "Yönetmenin soyadı"))
    write("63_wd_eserler.txt", "Türk edebiyatı eserlerinin yazarları ve Türk filmlerinin yönetmenleri",
          [("Edebiyat", 3, works), ("Sinema ve Televizyon", 3, films)])

    # Canlı türleri
    kinds = [("kus", "Bir kuş türü"), ("memeli", "Bir memeli hayvan"), ("balik", "Bir balık türü"),
             ("bocek", "Bir böcek türü"), ("surungen", "Bir sürüngen"), ("bitki", "Bir bitki")]
    taxa = []
    seen = set()
    for name, clue in kinds:
        for r in rows(folder, name):
            label = r.get("tl", "")
            if not is_label_ok(label) or len(label.split()) > 2 or not looks_turkish(label):
                continue
            a = norm(label)
            if usable(a) and a not in seen:
                seen.add(a)
                taxa.append((a, clue, "Türkçe adı iki sözcükten oluşur" if " " in label else ""))
    write("64_wd_canlilar.txt", "Hayvan ve bitki türleri", [("Doğa ve Hayvanlar", 3, taxa)])


if __name__ == "__main__":
    main(sys.argv[1])
