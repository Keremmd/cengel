#!/usr/bin/env python3
"""
Çengel Bulmaca bölüm üreticisi.

tools/data/*.txt dosyalarındaki soru bankasını okur, geleneksel çengel bulmaca
ızgaraları (soru hücreleri + oklar) kurar ve iOS uygulamasının kullandığı
ios/Cengel/Resources/levels.json dosyasını yazar.

Kullanım:  python3 tools/generate_levels.py [--levels 1000] [--daily 366] [--seed 1923]

Veri dosyası biçimi (satır başına bir giriş):
    @kategori Coğrafya
    @zorluk 1            (1 = kolay, 2 = orta, 3 = zor)
    CEVAP | Soru metni | Ek ipucu (isteğe bağlı) | Emoji (isteğe bağlı, resimli soru)
"""
import argparse
import glob
import json
import os
import random
import sys
import unicodedata
from collections import defaultdict

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
DATA_DIR = os.path.join(ROOT, "tools", "data")
OUT_PATH = os.path.join(ROOT, "ios", "Cengel", "Resources", "levels.json")
TOTAL_LEVELS = 1000
# Aile dostu olmayan cevaplar
BLOCKED = {"FAHİŞE", "KAHPE", "OROSPU", "PEZEVENK", "GENELEV", "KERHANE", "PUŞT", "İBNE", "GAVAT", "DEYYUS", "ZİNA"}

ALPHABET = set("ABCÇDEFGĞHIİJKLMNOÖPRSŞTUÜVYZ")

# Zorluk kademeleri: (ilk bölüm, son bölüm, ad, ızgara genişliği, yüksekliği, tercih edilen zorluk, en uzun cevap)
TIERS = [
    (1, 100, "Çok Kolay", 7, 9, 1, 6),
    (101, 250, "Kolay", 8, 9, 1, 7),
    (251, 450, "Orta", 8, 10, 2, 7),
    (451, 650, "Zorlayıcı", 8, 11, 2, 8),
    (651, 850, "Zor", 9, 11, 3, 8),
    (851, 1000, "Uzman", 9, 12, 3, 9),
]

# Bir bölümde aynı kategoriden en fazla kaç soru olabileceği

# Ok türleri (uygulamadaki ArrowKind ile aynı sırada)
ARROW_RIGHT, ARROW_DOWN, ARROW_DOWN_RIGHT, ARROW_RIGHT_DOWN = 0, 1, 2, 3


def tr_upper(s):
    s = unicodedata.normalize("NFC", s)
    return s.replace("i", "İ").replace("ı", "I").upper()


def normalize_answer(raw):
    s = tr_upper(raw.strip())
    s = s.replace("Â", "A").replace("Î", "İ").replace("Û", "U")
    for ch in " -'’.":
        s = s.replace(ch, "")
    return s


class Entry:
    __slots__ = ("answer", "variants", "difficulty", "category", "last_used", "uses")

    def __init__(self, answer, difficulty, category):
        self.answer = answer
        self.variants = []  # (soru, ipucu, emoji)
        self.difficulty = difficulty
        self.category = category
        self.last_used = -10_000
        self.uses = 0

    @property
    def has_image(self):
        return any(v[2] for v in self.variants)


def load_bank():
    entries = {}
    problems = []
    clue_count = 0
    for path in sorted(glob.glob(os.path.join(DATA_DIR, "*.txt"))):
        category, difficulty = "Genel Kültür", 1
        with open(path, encoding="utf-8") as f:
            for n, line in enumerate(f, 1):
                line = line.strip()
                if not line or line.startswith("#"):
                    continue
                if line.startswith("@kategori"):
                    category = line.split(None, 1)[1].strip()
                    continue
                if line.startswith("@zorluk"):
                    difficulty = int(line.split()[1])
                    continue
                if line.startswith("@liste"):
                    # @liste Soru metni: CEVAP1, CEVAP2, ...
                    body = line.split(None, 1)[1]
                    clue_text, _, items = body.rpartition(":")
                    lines = [f"{item.strip()} | {clue_text.strip()}" for item in items.split(",") if item.strip()]
                elif line.startswith("@"):
                    problems.append(f"{os.path.basename(path)}:{n}: bilinmeyen yönerge: {line}")
                    continue
                else:
                    lines = [line]
                for line in lines:
                    clue_count += add_line(entries, problems, path, n, line, difficulty, category)
    return entries, problems, clue_count


def add_line(entries, problems, path, n, line, difficulty, category):
    where = f"{os.path.basename(path)}:{n}"
    parts = [p.strip() for p in line.split("|")]
    if len(parts) < 2 or not parts[0] or not parts[1]:
        problems.append(f"{where}: biçim hatası: {line}")
        return 0
    answer = normalize_answer(parts[0])
    if answer in BLOCKED:
        return 0
    bad = set(answer) - ALPHABET
    if bad:
        problems.append(f"{where}: Türk alfabesinde olmayan harf {bad}: {answer}")
        return 0
    if len(answer) < 2:
        problems.append(f"{where}: çok kısa: {answer}")
        return 0
    clue = parts[1]
    hint = parts[2] if len(parts) > 2 else ""
    emoji = parts[3] if len(parts) > 3 else ""
    # Cevabı ele veren soru ya da ipucu olmasın (2 harfli simgeler hariç)
    if len(answer) >= 3 and answer in normalize_answer(clue):
        problems.append(f"{where}: soru cevabı içeriyor: {answer} / {clue}")
        return 0
    if hint and len(answer) >= 3 and answer in normalize_answer(hint):
        hint = ""
    e = entries.get(answer)
    if e is None:
        e = entries[answer] = Entry(answer, difficulty, category)
    else:
        e.difficulty = min(e.difficulty, difficulty)
    if any(v[0] == clue and v[2] == emoji for v in e.variants):
        return 0
    e.variants.append((clue, hint, emoji))
    return 1


class Placement:
    __slots__ = ("entry", "r", "c", "d", "cr", "cc", "kind")

    def __init__(self, entry, r, c, d, cr, cc, kind):
        self.entry, self.r, self.c, self.d = entry, r, c, d
        self.cr, self.cc, self.kind = cr, cc, kind


class Grid:
    def __init__(self, w, h):
        self.w, self.h = w, h
        self.letters = {}
        self.owner = defaultdict(set)  # hücre -> yönler (0 yatay, 1 dikey)
        self.clues = defaultdict(int)  # hücre -> soru sayısı
        self.blocked = set()  # harf olamayacak hücreler
        self.words = []
        self.by_letter = defaultdict(list)

    def inside(self, r, c):
        return 0 <= r < self.h and 0 <= c < self.w

    def free_anchor(self, r, c):
        return (
            self.inside(r, c)
            and (r, c) not in self.letters
            and self.clues.get((r, c), 0) < 2
        )

    def check(self, word, r, c, d):
        """Yerleşim geçerliyse (kesişim sayısı, komşu cezası, soru hücresi) döndürür."""
        dr, dc = (0, 1) if d == 0 else (1, 0)
        n = len(word)
        er, ec = r + dr * (n - 1), c + dc * (n - 1)
        if not (self.inside(r, c) and self.inside(er, ec)):
            return None
        br, bc = r - dr, c - dc
        if (br, bc) in self.letters:
            return None
        ar, ac = er + dr, ec + dc
        if (ar, ac) in self.letters:
            return None
        crossings = 0
        side = 0
        letters, owner, blocked, clues = self.letters, self.owner, self.blocked, self.clues
        for i in range(n):
            cell = (r + dr * i, c + dc * i)
            if cell in blocked or cell in clues:
                return None
            ch = letters.get(cell)
            if ch is not None:
                if ch != word[i] or d in owner[cell]:
                    return None
                crossings += 1
            else:
                # yan yana düşen harfleri cezalandır
                if d == 0:
                    side += ((cell[0] - 1, cell[1]) in letters) + ((cell[0] + 1, cell[1]) in letters)
                else:
                    side += ((cell[0], cell[1] - 1) in letters) + ((cell[0], cell[1] + 1) in letters)
        # soru hücresi: önce düz ok, olmazsa kıvrık ok
        if self.free_anchor(br, bc):
            anchor = (br, bc, ARROW_RIGHT if d == 0 else ARROW_DOWN)
        else:
            if d == 0:
                anchor = (r - 1, c, ARROW_DOWN_RIGHT)
            else:
                anchor = (r, c - 1, ARROW_RIGHT_DOWN)
            if not self.free_anchor(anchor[0], anchor[1]):
                return None
            # kıvrık okun soru hücresi kelimenin hücreleri arasında olamaz
        if crossings == n:
            return None
        return crossings, side, anchor

    def place(self, entry, r, c, d, anchor):
        word = entry.answer
        dr, dc = (0, 1) if d == 0 else (1, 0)
        n = len(word)
        for i in range(n):
            cell = (r + dr * i, c + dc * i)
            if cell not in self.letters:
                self.letters[cell] = word[i]
                self.by_letter[word[i]].append(cell)
            self.owner[cell].add(d)
        for cell in ((r - dr, c - dc), (r + dr * n, c + dc * n)):
            if self.inside(*cell):
                self.blocked.add(cell)
        cr, cc, kind = anchor
        self.clues[(cr, cc)] += 1
        self.blocked.add((cr, cc))
        self.words.append(Placement(entry, r, c, d, cr, cc, kind))


def build_grid(rng, w, h, candidates, target, max_len, caps, want_images=3):
    g = Grid(w, h)
    pool = [e for e in candidates if len(e.answer) <= max_len]
    img_pool = [e for e in pool if e.has_image]
    text_pool = [e for e in pool if not e.has_image]
    used = set()
    starters = [e for e in pool if 4 <= len(e.answer) <= min(max_len, w - 1)]
    if not starters:
        return g
    first = rng.choice(starters[:40])
    r0 = rng.randint(0, 1)
    c0 = rng.randint(1, max(1, w - len(first.answer)))
    res = g.check(first.answer, r0, c0, 0)
    if res is None:
        return g
    g.place(first, r0, c0, 0, res[2])
    used.add(first.answer)

    stall = 0
    while len(g.words) < target and stall < 3:
        short_count = sum(1 for p in g.words if len(p.entry.answer) == 2)
        cat_count = defaultdict(int)
        for p in g.words:
            cat_count[p.entry.category] += 1
        img_count = sum(1 for p in g.words if p.entry.has_image)
        # Resimli cevaplar az; bölüm kotası dolunca yalnız resimsizlerden seç
        raw = rng.sample(text_pool, min(len(text_pool), 70))
        if img_count < want_images and img_pool:
            raw += rng.sample(img_pool, min(len(img_pool), 12))
        sample = [
            e for e in raw
            if e.answer not in used
            and (len(e.answer) > 2 or short_count < 2)
            and cat_count[e.category] < caps.get(e.category, 3)
        ]
        best = []
        for e in sample:
            word = e.answer
            for i, ch in enumerate(word):
                for (lr, lc) in g.by_letter.get(ch, ()):
                    owners = g.owner[(lr, lc)]
                    if len(owners) == 2:
                        continue
                    d = 1 if 0 in owners else 0
                    r, c = (lr, lc - i) if d == 0 else (lr - i, lc)
                    res = g.check(word, r, c, d)
                    if res is None:
                        continue
                    crossings, side, anchor = res
                    score = (
                        (2.5 if e.uses == 0 else 0.0)
                        + crossings * 4.0
                        + len(word) * 0.6
                        - side * 2.2
                        + (0.4 if anchor[2] in (ARROW_RIGHT, ARROW_DOWN) else 0)
                        + (3.0 if e.has_image and img_count < want_images else 0.0)
                        + rng.random() * 1.5
                    )
                    best.append((score, e, r, c, d, anchor))
        if not best:
            stall += 1
            continue
        stall = 0
        best.sort(key=lambda t: -t[0])
        _, e, r, c, d, anchor = best[min(len(best) - 1, int(rng.random() ** 3 * 3))]
        g.place(e, r, c, d, anchor)
        used.add(e.answer)
    return g


def crop(g):
    cells = set(g.letters) | {(p.cr, p.cc) for p in g.words}
    min_r = min(r for r, _ in cells)
    max_r = max(r for r, _ in cells)
    min_c = min(c for _, c in cells)
    max_c = max(c for _, c in cells)
    return min_r, min_c, max_r - min_r + 1, max_c - min_c + 1


def grid_quality(g):
    if not g.words:
        return -1
    _, _, hh, ww = crop(g)
    filled = len(g.letters) + len({(p.cr, p.cc) for p in g.words})
    return filled / (hh * ww)


def choose_variant(entry, want_image):
    variants = entry.variants
    if want_image:
        imgs = [v for v in variants if v[2]]
        if imgs:
            return imgs[entry.uses % len(imgs)]
    texts = [v for v in variants if not v[2]] or variants
    return texts[entry.uses % len(texts)]


def hint_for(entry, chosen):
    clue, hint, emoji = chosen
    if hint:
        return hint
    for v in entry.variants:
        if v[0] != clue and not v[2]:
            return v[0]
        if v[1]:
            return v[1]
    a = entry.answer
    return f"Kategori: {entry.category}. {len(a)} harfli; “{a[0]}” harfiyle başlıyor."


def serialize(g, level_id, rng, image_quota):
    r0, c0, hh, ww = crop(g)
    words = sorted(g.words, key=lambda p: (p.cr, p.cc, p.kind))
    image_capable = [p for p in words if p.entry.has_image]
    rng.shuffle(image_capable)
    image_set = set(id(p) for p in image_capable[:image_quota])
    out = []
    for p in words:
        chosen = choose_variant(p.entry, id(p) in image_set)
        item = {
            "a": p.entry.answer,
            "q": chosen[0],
            "i": hint_for(p.entry, chosen),
            "g": p.entry.category,
            "r": p.r - r0,
            "c": p.c - c0,
            "d": p.d,
            "cr": p.cr - r0,
            "cc": p.cc - c0,
            "k": p.kind,
        }
        if chosen[2]:
            item["e"] = chosen[2]
        out.append(item)
    return {"id": level_id, "w": ww, "h": hh, "words": out}


def tier_for(level):
    for t in TIERS:
        if t[0] <= level <= t[1]:
            return t
    return TIERS[-1]


def category_caps(fresh, target=17, scale=1.0):
    """Kategori sınırlarını kalan taze cevap oranına göre belirler: her kategori aynı hızda tükenir."""
    counts = defaultdict(int)
    for e in fresh:
        counts[e.category] += 1
    total = max(1, len(fresh))
    caps = {}
    for cat, n in counts.items():
        caps[cat] = min(15, max(2, int(target * n / total * 1.5 * scale + 1.5)))
    return caps


def make_level(rng, entries_list, level_no, w, h, pref_diff, max_len, recency_gap, fresh_only=False, cap_scale=1.0):
    def key(e):
        return (abs(e.difficulty - pref_diff), rng.random())

    eligible = [e for e in entries_list if level_no - e.last_used > recency_gap and len(e.answer) <= max_len]
    fresh = [e for e in eligible if e.uses == 0]
    caps = category_caps(fresh if len(fresh) > 300 else eligible, scale=cap_scale)

    def proportional(items, limit):
        """Her kategoriden, kalan payı oranında aday alır (zorluğa en yakın olanlar önce)."""
        groups = defaultdict(list)
        for e in items:
            groups[e.category].append(e)
        total = max(1, len(items))
        out = []
        for cat, lst in groups.items():
            lst.sort(key=key)
            quota = max(25, int(limit * len(lst) / total * 1.15))
            out.extend(lst[:quota])
        return out

    fresh_imgs = [e for e in fresh if e.has_image]
    # Resimli soruları 1000 bölüme eşit yay: kalan resimli cevap / kalan bölüm
    ratio = len(fresh_imgs) / max(1, TOTAL_LEVELS + 1 - level_no) if level_no <= TOTAL_LEVELS else 2.5
    want_images = min(3, int(ratio) + (1 if rng.random() < ratio - int(ratio) else 0))

    def attempt_with(candidates, tries, imgs):
        candidates = list(candidates)
        have = set(id(e) for e in candidates)
        for e in imgs:
            if id(e) not in have:
                candidates.append(e)
        rng.shuffle(candidates)
        best, best_q = None, -1
        for attempt in range(tries):
            target = rng.randint(15, 20)
            g = build_grid(rng, w, h, candidates, target, max_len, caps, want_images)
            if len(g.words) < 15:
                continue
            q = (grid_quality(g) + 0.05 * min(want_images, sum(1 for p in g.words if p.entry.has_image))
                 + 0.03 * sum(1 for p in g.words if p.entry.uses == 0))
            if q > best_q:
                best, best_q = g, q
            if attempt >= 4 and best is not None:
                break
        return best

    if fresh_only:
        if len(fresh) < 60:
            return None
        return attempt_with(proportional(fresh, 1000), 12, sorted(fresh_imgs, key=key)[:40])
    old = sorted((e for e in eligible if e.uses > 0),
                 key=lambda e: (e.uses, e.last_used, abs(e.difficulty - pref_diff), rng.random()))[:600]
    imgs = sorted((e for e in eligible if e.has_image), key=lambda e: (e.uses, e.last_used))[:20]
    return attempt_with(proportional(fresh, 600) + old, 14, imgs)


def make_level_robust(rng, entries_list, level_no, w, h, pref, max_len, gap, stats):
    # Önce yalnız hiç kullanılmamış cevaplarla; gerekirse ızgarayı büyüt, sınırları gevşet
    tries = ((w, h, max_len, 1.0), (w, h + 1, max_len, 1.0), (min(w + 1, 10), h + 1, max_len + 1, 1.3),
             (min(w + 1, 10), h + 2, max_len + 1, 2.0), (min(w + 2, 10), h + 2, max_len + 2, 3.0))
    tries += ((10, h + 3, 9, 3.0), (10, 13, 9, 4.0))
    for gw, gh, ml, sc in tries:
        g = make_level(rng, entries_list, level_no, gw, gh, pref, min(ml, 9), gap, fresh_only=True, cap_scale=sc)
        if g:
            stats["fresh"] = stats.get("fresh", 0) + 1
            return g
    stats["mixed"] = stats.get("mixed", 0) + 1
    print(f"  bölüm {level_no}: taze cevaplar yetmedi, eski cevaplar da kullanılıyor", flush=True)
    gw, gh = w, h
    for grow in range(6):
        g = make_level(rng, entries_list, level_no, gw, gh, pref, max_len, gap)
        if g:
            return g
        if grow % 2:
            gw = min(gw + 1, 10)
        else:
            gh = min(gh + 1, 13)
        gap = gap // 2
    return make_level(rng, entries_list, level_no, gw, gh, pref, 9, 0, cap_scale=3.0)


def generate(levels_count, daily_count, seed):
    global TOTAL_LEVELS
    TOTAL_LEVELS = levels_count
    entries, problems, clue_count = load_bank()
    for p in problems:
        print("UYARI:", p, file=sys.stderr)
    entries_list = sorted(entries.values(), key=lambda e: e.answer)
    rng = random.Random(seed)
    print(f"Soru bankası: {len(entries_list)} benzersiz cevap, {clue_count} soru "
          f"({sum(1 for e in entries_list if e.has_image)} cevapta resimli soru)")

    levels = []
    first_repeat_level = None
    stats = {}
    for level_no in range(1, levels_count + 1):
        _, _, _, w, h, pref, max_len = tier_for(level_no)
        g = make_level_robust(rng, entries_list, level_no, w, h, pref, max_len, 60, stats)
        if g is None:
            sys.exit(f"Bölüm {level_no} üretilemedi: soru bankası yetersiz")
        level = serialize(g, level_no, rng, 4)
        for p in g.words:
            if p.entry.uses > 0 and first_repeat_level is None:
                first_repeat_level = level_no
            p.entry.uses += 1
            p.entry.last_used = level_no
        levels.append(level)
        if level_no % 50 == 0:
            print(f"  {level_no} bölüm hazır ({stats})", flush=True)

    TOTAL_LEVELS = 0  # günlük bulmacalarda resim kotası sabit (2–3)
    # Günlük bulmacalar: ayrı tohumla, tüm bankadan, orta boy ızgara
    daily = []
    drng = random.Random(seed * 7 + 1)
    for e in entries_list:
        e.last_used = -10_000
    for day in range(1, daily_count + 1):
        g = make_level_robust(drng, entries_list, day, 8, 10, 1 + (day % 3), 8, 20, stats)
        if g is None:
            sys.exit(f"Günlük bulmaca {day} üretilemedi")
        level = serialize(g, day, drng, 2)
        for p in g.words:
            p.entry.uses += 1
            p.entry.last_used = day
        daily.append(level)

    tiers = [{"from": t[0], "to": t[1], "name": t[2]} for t in TIERS]
    data = {"version": 1, "tiers": tiers, "levels": levels, "daily": daily}
    with open(OUT_PATH, "w", encoding="utf-8") as f:
        json.dump(data, f, ensure_ascii=False, separators=(",", ":"))

    total_words = sum(len(l["words"]) for l in levels)
    image_words = sum(1 for l in levels for w in l["words"] if "e" in w)
    distinct = len({w["a"] for l in levels for w in l["words"]})
    distinct_clues = len({(w["a"], w["q"]) for l in levels for w in l["words"]})
    counts = [len(l["words"]) for l in levels]
    print(f"{levels_count} bölüm, {total_words} soru (bölüm başına {min(counts)}–{max(counts)}), "
          f"{image_words} resimli (%{100 * image_words / total_words:.1f})")
    print(f"Kullanılan benzersiz cevap: {distinct}, benzersiz soru-cevap çifti: {distinct_clues}")
    print(f"İlk cevap tekrarı: bölüm {first_repeat_level or '-'} (öncesindeki bölümlerde hiçbir cevap tekrar etmez)")
    print(f"{daily_count} günlük bulmaca. Çıktı: {os.path.relpath(OUT_PATH, ROOT)} "
          f"({os.path.getsize(OUT_PATH) // 1024} KB)")


if __name__ == "__main__":
    ap = argparse.ArgumentParser()
    ap.add_argument("--levels", type=int, default=1000)
    ap.add_argument("--daily", type=int, default=366)
    ap.add_argument("--seed", type=int, default=1923)
    args = ap.parse_args()
    generate(args.levels, args.daily, args.seed)
