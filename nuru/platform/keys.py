"""API keys and passwords.

API keys
  * 256 bits from the OS CSPRNG, shown to the developer exactly once:
        nuru_live_<43 url-safe chars>   /   nuru_test_<...>
  * stored as HMAC-SHA-256(pepper, key). The pepper lives in the secrets manager
    (NURU_KEY_PEPPER), never in the database, so a database leak alone does not allow
    offline guessing (and 256-bit keys cannot be guessed anyway).
  * lookup is by hash (unique index); comparison is constant-time.

Passwords (dashboard accounts)
  * Argon2id via argon2-cffi, unique salt per hash, parameters above the OWASP baseline
    (64 MiB, 3 passes, 1 lane by default; tune with NURU_ARGON2_* after benchmarking).
  * optional pepper: the password is HMAC'd with the pepper before hashing.
  * `needs_rehash` lets the platform upgrade parameters on next login.
"""
from __future__ import annotations

import hashlib
import hmac
import os
import secrets
from dataclasses import dataclass

from argon2 import PasswordHasher, Type
from argon2.exceptions import InvalidHashError, VerificationError, VerifyMismatchError

KEY_PREFIXES = ("nuru_live_", "nuru_test_")


def _pepper() -> bytes:
    p = os.getenv("NURU_KEY_PEPPER")
    if not p:
        if os.getenv("NURU_ENV", "dev") == "production":
            raise RuntimeError("NURU_KEY_PEPPER must be set in production (secrets manager)")
        p = "dev-only-pepper-do-not-use-in-production"
    return p.encode()


@dataclass
class NewKey:
    plaintext: str      # give to the developer once; never store or log
    prefix: str         # store + display
    key_hash: bytes     # store


def new_api_key(environment: str = "live") -> NewKey:
    if environment not in ("live", "test"):
        raise ValueError("environment must be live or test")
    token = f"nuru_{environment}_{secrets.token_urlsafe(32)}"
    return NewKey(token, token[:14], hash_api_key(token))


def hash_api_key(key: str) -> bytes:
    return hmac.new(_pepper(), key.encode(), hashlib.sha256).digest()


def looks_like_key(key: str) -> bool:
    return isinstance(key, str) and key.startswith(KEY_PREFIXES) and 40 <= len(key) <= 80


def verify_api_key(key: str, stored_hash: bytes) -> bool:
    return looks_like_key(key) and hmac.compare_digest(hash_api_key(key), stored_hash)


def mask(key: str) -> str:
    """For logs and dashboards: never print more than the prefix."""
    return (key[:14] + "…") if isinstance(key, str) else "?"


_ph = PasswordHasher(
    time_cost=int(os.getenv("NURU_ARGON2_T", "3")),
    memory_cost=int(os.getenv("NURU_ARGON2_M_KIB", str(64 * 1024))),
    parallelism=int(os.getenv("NURU_ARGON2_P", "1")),
    hash_len=32, salt_len=16, type=Type.ID)


def _peppered(password: str) -> bytes:
    return hmac.new(_pepper(), password.encode("utf-8"), hashlib.sha256).digest()


def hash_password(password: str) -> str:
    if not isinstance(password, str) or len(password) < 12:
        raise ValueError("password must be at least 12 characters")
    if len(password) > 1024:
        raise ValueError("password too long")
    return _ph.hash(_peppered(password))


def verify_password(password: str, stored: str) -> bool:
    try:
        return _ph.verify(stored, _peppered(password))
    except (VerifyMismatchError, VerificationError, InvalidHashError):
        return False


def needs_rehash(stored: str) -> bool:
    return _ph.check_needs_rehash(stored)
