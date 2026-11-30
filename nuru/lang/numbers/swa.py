"""Swahili cardinal numbers (standard Kiswahili)."""
REVIEWED = False  # high confidence; awaiting native sign-off on tests/numbers/swa.tsv

UNITS = ["sifuri", "moja", "mbili", "tatu", "nne", "tano", "sita", "saba", "nane", "tisa"]
TENS = {10: "kumi", 20: "ishirini", 30: "thelathini", 40: "arobaini", 50: "hamsini",
        60: "sitini", 70: "sabini", 80: "themanini", 90: "tisini"}
SCALES = [(10**9, "bilioni"), (10**6, "milioni"), (1000, "elfu")]


def _below_100(n: int) -> tuple[str, bool]:
    """Words for 1..99 and whether the phrase already contains 'na'."""
    if n < 10:
        return UNITS[n], False
    t, u = divmod(n, 10)
    if u == 0:
        return TENS[t * 10], False
    return f"{TENS[t * 10]} na {UNITS[u]}", True


def _below_1000(n: int, joined: bool) -> str:
    """joined: a larger part (hundreds/thousands) precedes this one."""
    h, r = divmod(n, 100)
    parts = []
    if h:
        parts.append(f"mia {UNITS[h]}")
    if r:
        words, has_na = _below_100(r)
        parts.append(words if has_na or not (h or joined) else f"na {words}")
    return " ".join(parts)


def to_words(n: int) -> str:
    if n < 0:
        return "hasi " + to_words(-n)
    if n == 0:
        return UNITS[0]
    if n >= 10**12:
        raise OverflowError(n)
    parts = []
    for value, word in SCALES:
        q, n = divmod(n, value)
        if q:
            parts.append(f"{word} {to_words(q)}")
    if n:
        parts.append(_below_1000(n, joined=bool(parts)))
    return " ".join(parts)
