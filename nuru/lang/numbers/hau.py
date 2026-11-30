"""Hausa cardinal numbers (standard Kano Hausa, boko spelling). DRAFT."""
REVIEWED = False  # draft: needs native review of tests/numbers/hau.tsv

UNITS = ["sifili", "ɗaya", "biyu", "uku", "huɗu", "biyar", "shida", "bakwai", "takwas", "tara"]
TENS = {10: "goma", 20: "ashirin", 30: "talatin", 40: "arbaʼin", 50: "hamsin",
        60: "sittin", 70: "sabaʼin", 80: "tamanin", 90: "casaʼin"}
SCALES = [(10**9, "biliyan"), (10**6, "miliyan"), (1000, "dubu")]


def _below_100(n: int) -> str:
    if n < 10:
        return UNITS[n]
    t, u = divmod(n, 10)
    if t == 1:
        return "goma" if u == 0 else f"goma sha {UNITS[u]}"
    return TENS[t * 10] if u == 0 else f"{TENS[t * 10]} da {UNITS[u]}"


def _below_1000(n: int) -> str:
    h, r = divmod(n, 100)
    if not h:
        return _below_100(r)
    head = "ɗari" if h == 1 else f"ɗari {UNITS[h]}"
    return head if not r else f"{head} da {_below_100(r)}"


def to_words(n: int) -> str:
    if n == 0:
        return UNITS[0]
    if n < 0 or n >= 10**12:
        raise OverflowError(n)
    parts = []
    for value, word in SCALES:
        q, n = divmod(n, value)
        if q:
            parts.append(word if (q == 1 and word == "dubu") else f"{word} {to_words(q)}")
    if n:
        parts.append(_below_1000(n))
    return " da ".join(parts)
