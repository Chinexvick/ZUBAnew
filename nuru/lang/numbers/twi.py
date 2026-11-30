"""Asante Twi cardinal numbers. DRAFT."""
REVIEWED = False  # draft: needs native review of tests/numbers/twi.tsv

UNITS = ["hwee", "baako", "mmienu", "mmiɛnsa", "ɛnan", "enum", "nsia", "nson", "nwɔtwe", "nkron"]
TEENS = ["du", "dubaako", "dumienu", "dumiɛnsa", "dunan", "dunum", "dunsia", "dunson", "dunwɔtwe", "dunkron"]
TENS = {20: "aduonu", 30: "aduasa", 40: "aduanan", 50: "aduonum", 60: "aduosia",
        70: "aduoson", 80: "aduowɔtwe", 90: "aduokron"}
HUNDREDS = {1: "ɔha", 2: "ahanu", 3: "ahasa", 4: "ahanan", 5: "ahanum", 6: "ahansia",
            7: "ahanson", 8: "ahanwɔtwe", 9: "ahankron"}


def _below_100(n: int) -> str:
    if n < 10:
        return UNITS[n]
    if n < 20:
        return TEENS[n - 10]
    t, u = divmod(n, 10)
    return TENS[t * 10] if u == 0 else f"{TENS[t * 10]} {UNITS[u]}"


def _below_1000(n: int) -> str:
    h, r = divmod(n, 100)
    parts = [HUNDREDS[h]] if h else []
    if r:
        parts.append(_below_100(r))
    return " ne ".join(parts)


def to_words(n: int) -> str:
    if n == 0:
        return UNITS[0]
    if n < 0 or n >= 10**9:
        raise OverflowError(n)
    parts = []
    m, n = divmod(n, 10**6)
    if m:
        parts.append("ɔpepem" if m == 1 else f"ɔpepem {_below_1000(m)}")
    k, n = divmod(n, 1000)
    if k:
        parts.append("apem" if k == 1 else f"mpem {_below_1000(k)}")
    if n:
        parts.append(_below_1000(n))
    return " ne ".join(parts)
