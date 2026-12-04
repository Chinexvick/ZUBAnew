# Post-quantum security plan

## Cryptographic inventory
The inventory lives in code (`nuru.platform.crypto.INVENTORY`) and is loaded into
`sec.crypto_inventory` for the Security Centre.

| Item | Algorithms | Quantum status | Where |
|---|---|---|---|
| Artifact and release signing | Ed25519 + ML-DSA-65 (FIPS 204), both required | Hybrid PQ | `crypto.SigningKey` |
| Sealing backups, exports and key material | HPKE: ML-KEM-768 + X25519 → HKDF-SHA-256 → AES-256-GCM | Hybrid PQ | `crypto.SealPublicKey.seal` |
| Data at rest | AES-256-GCM, 256-bit data keys wrapped by a KMS key | Strong (≈2¹²⁸ under Grover) | `crypto.encrypt_with_dek` |
| Integrity, dedupe, audit chain | SHA-384 | Strong | `crypto.sha384`, `sec.audit_event` |
| Dashboard passwords | Argon2id, 64 MiB, t=3, p=1, peppered | Not a public-key scheme | `keys.hash_password` |
| API keys | 256-bit random, HMAC-SHA-256 with pepper | Strong | `keys.new_api_key` |
| Client ↔ API transport | TLS 1.3, X25519MLKEM768 where the edge supports it | Hybrid PQ, **to verify** | Edge provider |

The library is pyca/cryptography 51 on OpenSSL 3.5+/4.x, which provides ML-KEM, ML-DSA and HPKE.
Nothing is hand-rolled.

## Hybrid TLS: verify at every termination point
Enabling PQ in one library does not make the path post-quantum. Each hop needs to be checked:

| Hop | What to check | How |
|---|---|---|
| Browser/SDK → edge (Vercel / Cloudflare) | Negotiated group is `X25519MLKEM768` | `openssl s_client -groups X25519MLKEM768 -connect api.zualingo.app:443` shows the group in the handshake; Chrome DevTools → Security |
| Edge → origin / API gateway | Origin TLS also offers hybrid groups, or the hop is a private network | Same check against the origin hostname |
| Gateway → model workers | Private network, mTLS with hybrid groups when the mesh supports it | Mesh config + handshake capture |
| Services → PostgreSQL / object storage | Provider support for hybrid groups; otherwise private endpoints only | Provider docs + `sslinfo` |
| SDKs (Python, JS, Dart) | The runtime's TLS library supports and prefers hybrid groups | Integration test per SDK |

Record each result in `sec.crypto_inventory` with a date. Re-check on provider changes.

## Key custody
- Production signing keys, sealing keys and the API-key pepper live in a cloud KMS/HSM or secrets
  manager, never in the repo, notebooks, logs or model files.
- `LocalKeyStore` (0600 files in `~/.nuru-keys`) is for development only.
- Separate keys by purpose (release signing, dataset manifests, backups, service identity), with a
  rotation schedule per key in the inventory.
- Key export, recovery and rotation exceptions need two-person approval, and every such action is
  written to the audit chain.

## ZUBA
Nuru's cryptography does not make a blockchain's signatures quantum-safe. Nuru never stores seed
phrases or wallet-signing keys. Rewards are an immutable ledger; payouts run through the separate,
audited multisig treasury process.

## Acceptance before production (nothing below is claimed done)
- [ ] Hybrid TLS verified at every hop in the table above
- [ ] KMS/HSM custody for signing keys, sealing keys and pepper; rotation and revocation tested
- [ ] Audit events shipped to an independent account that application admins cannot write to
- [ ] Backup restore drill timed and documented
- [ ] External penetration test and cryptographic configuration review; findings fixed
- [ ] AI red-team exercise covering prompt injection, poisoning and extraction
