"""Crypto-agile primitives for Nuru, built only on pyca/cryptography (OpenSSL 3.5+).

Nothing here invents cryptography. Every algorithm is a NIST/IETF standard provided by a
maintained, reviewed library:

    artifact & release signing   hybrid  Ed25519 (RFC 8032)  +  ML-DSA-65 (FIPS 204)
                                 both signatures must verify, so security holds while
                                 either one is unbroken
    sealing secrets / backups    HPKE (RFC 9180) with the hybrid ML-KEM-768 + X25519 KEM,
                                 HKDF-SHA-256, AES-256-GCM
    data at rest                 AES-256-GCM envelope encryption (random 96-bit nonce per
                                 message, data key wrapped by a key-encryption key in KMS)
    integrity                    SHA-384

Algorithms are named in every envelope ("alg"), so they can be replaced without
redesigning callers (crypto agility). Key custody belongs to a KMS/HSM in production;
`LocalKeyStore` exists for development and tests only.
"""
from __future__ import annotations

import base64
import hashlib
import json
import os
import stat
from dataclasses import dataclass
from pathlib import Path

from cryptography.exceptions import InvalidSignature
from cryptography.hazmat.primitives import hpke, serialization
from cryptography.hazmat.primitives.asymmetric.ed25519 import Ed25519PrivateKey, Ed25519PublicKey
from cryptography.hazmat.primitives.asymmetric.mldsa import MLDSA65PrivateKey, MLDSA65PublicKey
from cryptography.hazmat.primitives.asymmetric.mlkem import MLKEM768PrivateKey, MLKEM768PublicKey
from cryptography.hazmat.primitives.asymmetric.x25519 import X25519PrivateKey, X25519PublicKey
from cryptography.hazmat.primitives.ciphers.aead import AESGCM

SIG_ALG = ["Ed25519", "ML-DSA-65"]
SEAL_SUITE = "HPKE(ML-KEM-768+X25519, HKDF-SHA256, AES-256-GCM)"
_SUITE = hpke.Suite(hpke.KEM.MLKEM768_X25519, hpke.KDF.HKDF_SHA256, hpke.AEAD.AES_256_GCM)


def b64(b: bytes) -> str:
    return base64.b64encode(b).decode()


def unb64(s: str) -> bytes:
    return base64.b64decode(s)


def sha384(data: bytes) -> bytes:
    return hashlib.sha384(data).digest()


def sha384_file(path: Path, chunk: int = 1 << 20) -> bytes:
    h = hashlib.sha384()
    with open(path, "rb") as f:
        for block in iter(lambda: f.read(chunk), b""):
            h.update(block)
    return h.digest()


def canonical(obj) -> bytes:
    """Deterministic JSON encoding for anything that gets hashed or signed."""
    return json.dumps(obj, sort_keys=True, separators=(",", ":"), ensure_ascii=False).encode("utf-8")


# ----------------------------------------------------------------------------- signing

@dataclass
class SigningKey:
    key_id: str
    ed: Ed25519PrivateKey
    ml: MLDSA65PrivateKey

    @classmethod
    def generate(cls, key_id: str) -> "SigningKey":
        return cls(key_id, Ed25519PrivateKey.generate(), MLDSA65PrivateKey.generate())

    def public(self) -> "VerifyKey":
        return VerifyKey(self.key_id, self.ed.public_key(), self.ml.public_key())

    def sign(self, message: bytes, context: str) -> dict:
        """Hybrid signature over SHA-384(context || 0x00 || message). The context string
        (e.g. 'nuru/model-manifest/v1') stops a signature from being replayed elsewhere."""
        digest = sha384(context.encode() + b"\x00" + message)
        return {"v": 1, "alg": SIG_ALG, "key_id": self.key_id, "context": context,
                "ed25519": b64(self.ed.sign(digest)), "ml_dsa_65": b64(self.ml.sign(digest))}

    def private_bytes(self) -> dict:
        return {"key_id": self.key_id,
                "ed25519": b64(self.ed.private_bytes_raw()),
                "ml_dsa_65_seed": b64(self.ml.private_bytes_raw())}

    @classmethod
    def from_private_bytes(cls, d: dict) -> "SigningKey":
        return cls(d["key_id"], Ed25519PrivateKey.from_private_bytes(unb64(d["ed25519"])),
                   MLDSA65PrivateKey.from_seed_bytes(unb64(d["ml_dsa_65_seed"])))


@dataclass
class VerifyKey:
    key_id: str
    ed: Ed25519PublicKey
    ml: MLDSA65PublicKey

    def verify(self, message: bytes, sig: dict, context: str) -> bool:
        """True only if BOTH signatures verify, for this key, algorithm set and context."""
        if sig.get("v") != 1 or sig.get("alg") != SIG_ALG or sig.get("key_id") != self.key_id \
                or sig.get("context") != context:
            return False
        digest = sha384(context.encode() + b"\x00" + message)
        try:
            self.ed.verify(unb64(sig["ed25519"]), digest)
            self.ml.verify(unb64(sig["ml_dsa_65"]), digest)
        except (InvalidSignature, KeyError, ValueError):
            return False
        return True

    def to_dict(self) -> dict:
        return {"key_id": self.key_id, "alg": SIG_ALG,
                "ed25519": b64(self.ed.public_bytes_raw()), "ml_dsa_65": b64(self.ml.public_bytes_raw())}

    @classmethod
    def from_dict(cls, d: dict) -> "VerifyKey":
        return cls(d["key_id"], Ed25519PublicKey.from_public_bytes(unb64(d["ed25519"])),
                   MLDSA65PublicKey.from_public_bytes(unb64(d["ml_dsa_65"])))


# ----------------------------------------------------------------------------- sealing (hybrid PQ HPKE)

@dataclass
class SealKey:
    key_id: str
    mlkem: MLKEM768PrivateKey
    x25519: X25519PrivateKey

    @classmethod
    def generate(cls, key_id: str) -> "SealKey":
        return cls(key_id, MLKEM768PrivateKey.generate(), X25519PrivateKey.generate())

    def _hpke_private(self):
        return hpke.MLKEM768X25519PrivateKey(self.mlkem, self.x25519)

    def public(self) -> "SealPublicKey":
        return SealPublicKey(self.key_id, self.mlkem.public_key(), self.x25519.public_key())

    def open(self, sealed: dict, info: str) -> bytes:
        if sealed.get("alg") != SEAL_SUITE or sealed.get("key_id") != self.key_id or sealed.get("info") != info:
            raise ValueError("sealed object does not match this key / suite / purpose")
        return _SUITE.decrypt(unb64(sealed["ct"]), self._hpke_private(), info.encode())

    def private_bytes(self) -> dict:
        return {"key_id": self.key_id, "mlkem768_seed": b64(self.mlkem.private_bytes_raw()),
                "x25519": b64(self.x25519.private_bytes_raw())}

    @classmethod
    def from_private_bytes(cls, d: dict) -> "SealKey":
        return cls(d["key_id"], MLKEM768PrivateKey.from_seed_bytes(unb64(d["mlkem768_seed"])),
                   X25519PrivateKey.from_private_bytes(unb64(d["x25519"])))


@dataclass
class SealPublicKey:
    key_id: str
    mlkem: MLKEM768PublicKey
    x25519: X25519PublicKey

    def seal(self, plaintext: bytes, info: str) -> dict:
        """Encrypt to the holder of the matching SealKey. `info` binds the ciphertext to a purpose
        (e.g. 'nuru/backup/2026-12-04'); opening with another purpose fails."""
        pub = hpke.MLKEM768X25519PublicKey(self.mlkem, self.x25519)
        ct = _SUITE.encrypt(plaintext, pub, info.encode())
        return {"v": 1, "alg": SEAL_SUITE, "key_id": self.key_id, "info": info, "ct": b64(ct)}


# ----------------------------------------------------------------------------- envelope encryption

def encrypt_with_dek(plaintext: bytes, aad: bytes = b"") -> tuple[bytes, dict]:
    """Encrypt with a fresh 256-bit data key. Returns (data_key, envelope). The caller wraps
    data_key with the KMS key-encryption key and stores only the wrapped key."""
    dek = AESGCM.generate_key(bit_length=256)
    nonce = os.urandom(12)
    ct = AESGCM(dek).encrypt(nonce, plaintext, aad)
    return dek, {"v": 1, "alg": "AES-256-GCM", "nonce": b64(nonce), "ct": b64(ct), "aad": b64(aad)}


def decrypt_with_dek(dek: bytes, env: dict) -> bytes:
    if env.get("alg") != "AES-256-GCM":
        raise ValueError(f"unsupported algorithm {env.get('alg')}")
    return AESGCM(dek).decrypt(unb64(env["nonce"]), unb64(env["ct"]), unb64(env["aad"]))


# ----------------------------------------------------------------------------- dev key store

class LocalKeyStore:
    """Development-only key store: private keys as 0600 files outside the repo.
    Production uses a KMS/HSM adapter with the same three methods."""

    def __init__(self, root: Path | str | None = None):
        self.root = Path(root or os.getenv("NURU_KEYSTORE", Path.home() / ".nuru-keys"))
        self.root.mkdir(parents=True, exist_ok=True)
        os.chmod(self.root, stat.S_IRWXU)

    def _write(self, name: str, d: dict):
        p = self.root / f"{name}.json"
        fd = os.open(p, os.O_WRONLY | os.O_CREAT | os.O_TRUNC, 0o600)
        with os.fdopen(fd, "w") as f:
            json.dump(d, f)

    def signing_key(self, key_id: str) -> SigningKey:
        p = self.root / f"sign-{key_id}.json"
        if p.exists():
            return SigningKey.from_private_bytes(json.loads(p.read_text()))
        k = SigningKey.generate(key_id)
        self._write(f"sign-{key_id}", k.private_bytes())
        return k

    def seal_key(self, key_id: str) -> SealKey:
        p = self.root / f"seal-{key_id}.json"
        if p.exists():
            return SealKey.from_private_bytes(json.loads(p.read_text()))
        k = SealKey.generate(key_id)
        self._write(f"seal-{key_id}", k.private_bytes())
        return k


INVENTORY = [
    # item, purpose, algorithms, quantum_safe, location
    ("artifact-signing", "model/dataset manifests and release records", SIG_ALG, "hybrid", "nuru.platform.crypto"),
    ("secret-sealing", "backups, exported keys, sensitive exports", [SEAL_SUITE], "hybrid", "nuru.platform.crypto"),
    ("data-at-rest", "object storage / DB field encryption", ["AES-256-GCM"], "yes", "nuru.platform.crypto + KMS"),
    ("integrity", "content hashes, audit chain", ["SHA-384"], "yes", "nuru.platform.crypto, sec.audit_event"),
    ("password-hash", "dashboard passwords", ["Argon2id"], "n/a", "nuru.platform.secrets"),
    ("api-key-hash", "API key verification", ["HMAC-SHA-256 with pepper"], "yes", "nuru.platform.secrets"),
    ("tls-edge", "client <-> API transport", ["TLS 1.3, X25519MLKEM768 where edge supports it"], "hybrid",
     "CDN / load balancer — verify per termination point"),
]
