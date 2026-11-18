# Security Policy & Architecture

VaultETH is a self-custody multi-chain vault designed with zero trust principles and local-first cryptographic security.

## Public website boundary

The web deployment is demo-only. Secret imports, persistent keys, cloud backups,
repository exports and real-chain broadcasts are disabled. Legacy browser data
is preserved for recovery, not loaded into the demo. Treat any real-money keys
previously entered into the web demo as exposed and migrate through a trusted
wallet. See [web release readiness](docs/PRODUCTION_READINESS.md).

---

## 1. Cryptographic Key Architecture & Storage

- **iOS:** Recovery phrases are stored in the iOS Keychain with
  `kSecAttrAccessibleWhenUnlockedThisDeviceOnly` and `.userPresence`
  access control. They are not backed up to iCloud or migrated across devices.
- **Android:** Recovery phrases are persisted using
  `EncryptedSharedPreferences` backed by Android Keystore encryption
  (`AES256_GCM` / `AES256_SIV`). Recovery-phrase viewing, legacy receive-address re-derivation and native
  transaction signing require a fresh strong-biometric-bound Android Keystore
  proof in the reviewed application flows. Startup no longer reads legacy
  recovery phrases. Independent physical-device security testing and specialist
  review remain mandatory; Android is not approved for real-fund use.
- **Biometric gating:** iOS uses device-owner authentication. Android now requires
  a fresh strong-biometric-bound Keystore proof for recovery-phrase viewing,
  legacy receive-address re-derivation and native transaction signing. The
  SecureVault storage boundary verifies the proof before returning a mnemonic.
- **Zeroization in memory (best effort):**
  - iOS clears the documented Keychain and signing byte buffers with
    `resetBytes(in:)`. Swift `String` and runtime/provider copies cannot be
    guaranteed erased.
  - Android clears selected seed and derived-key byte arrays with
    `fill(0)`, but not every signing path or provider-managed copy is covered.
    Kotlin `String` and `BigInteger` values cannot be reliably zeroed.
- **Persistence boundary:** iOS does not store secrets in ordinary preferences,
  CoreData, SQLite, or application caches. Android uses encrypted preferences
  for its local secret store; this is encrypted at rest, not an absence of
  local persistence. Cloud backup is disabled in the Android manifest and
  iCloud backup is not used on iOS.

**Android release blocker:** Complete independent physical-device security
verification, key-material lifecycle review, and specialist approval before
any real-fund release. The biometric flow must remain enforced for every
recovery-phrase read and signing operation.
---

## 2. Network Transport & RPC Hardening

- **Mandatory TLS Encryption:** Both iOS and Android JSON-RPC engines enforce HTTPS (`https://`) across all production node endpoints. Plain HTTP is strictly forbidden and rejected at runtime, except for local development addresses (`localhost` / `127.0.0.1`).
- **Endpoint Failover:** Multi-endpoint fallback automatically reroutes requests if a public RPC provider experiences rate limiting (HTTP 429), timeouts, or synchronization lag.
- **Sanitized Logging:** Node error messages and diagnostic logs sanitize host paths and request URLs to ensure third-party API keys or query tokens are never logged or leaked to system logs.

---

## 3. Pre-Flight Transaction Simulation & Contract Safety

- **iOS simulation gate:** The iOS send flow simulates supported transactions via `eth_call` and gas estimation before requesting device-owner authorization. ABI revert reasons (`Error(string)`) are parsed and surfaced.
- **Android implementation:** The native-send path now performs pre-flight simulation and gas estimation, rechecks wallet/network/chain/nonce/balance state, and verifies a fresh strong-biometric-bound authorization proof before the signing path can read the mnemonic. Independent physical-device validation and specialist review remain mandatory.
- **Smart Contract Warnings:** Recipient addresses are inspected via `eth_getCode`. Verified contracts display an amber advisory warning users to confirm the contract accepts direct native transfers.
- **ERC-20 Read Foundation:** Token metadata and `balanceOf` ABI/RPC helpers are read-only. An ERC-20 `transfer` signing method exists (verifies node chain ID, simulates via `eth_call` before the biometric prompt, zeroes mnemonic/key bytes) but is **disabled by default** (`ERC20Feature.sendsEnabled`) pending review. Approvals and arbitrary contract calls are not supported.

See [THREAT_MODEL.md](THREAT_MODEL.md) for assets, trust boundaries, mitigations, and residual risks.

---

## 4. Release Gates & Verification

Android release builds use a keystore supplied through GitHub Actions secrets. When those secrets are unavailable, the workflow labels the Android APK and AAB as unsigned; it never creates a fallback signing key. Google Play deployment requires both Android signing secrets and `GOOGLE_PLAY_SERVICE_ACCOUNT_JSON`. iOS artifacts are unsigned IPAs and are not App Store-ready.

VaultETH does not charge or collect protocol fees. Outgoing transfers are native-asset EVM transactions; Solana and Bitcoin addresses are receive-only. The token prices, holdings, and portfolio valuations shown in the app are static demo data and are not live or wallet-derived. Buy and swap functionality is not integrated. Android remains prototype-only pending passing CI on the updated head, independent physical-device security testing, key-material lifecycle review and specialist approval; do not use it with real funds.

| Gate | Status | Verification |
|---|---|---|
| **Automated CI Workflows** | ✅ Active | GitHub Actions runs unit tests on macOS-14 for iOS and Ubuntu for Android on every push/PR. |
| **Brace & AST Depth Audits** | ✅ Passed | Python AST and bracket depth validation across all 22 Swift files and 15 Kotlin files with zero balance errors. |
| **App-Switcher Privacy** | ✅ Active | Sensitive screens wipe seed phrase views immediately when the app enters the background. |
| **Privacy Manifest** | ✅ Compliant | `PrivacyInfo.xcprivacy` declares zero user tracking and zero third-party telemetry. |

---

## Reporting Vulnerabilities

If you discover a security vulnerability in VaultETH, use GitHub's private vulnerability-reporting process for this repository. Do not include recovery phrases, private keys, signing proofs, or live access tokens in a report.
