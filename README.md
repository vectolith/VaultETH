<p align="center">
  <img src="docs/assets/vault-logo.svg" width="88" alt="VaultETH">
</p>

<h1 align="center">VaultETH</h1>

<p align="center"><strong>Product owner: Vectolith</strong></p>

<p align="center">
  <strong>Universal self-custodial multi-chain wallet</strong><br>
  An executive, non-custodial crypto vault — built natively for iOS and Android.
</p>

<p align="center">
  <a href="https://github.com/ganiyucall911/VaultETH/actions/workflows/ios.yml"><img src="https://github.com/ganiyucall911/VaultETH/actions/workflows/ios.yml/badge.svg" alt="iOS CI"></a>
  <a href="https://github.com/ganiyucall911/VaultETH/actions/workflows/android.yml"><img src="https://github.com/ganiyucall911/VaultETH/actions/workflows/android.yml/badge.svg" alt="Android CI"></a>
  <a href="https://ganiyucall911.github.io/VaultETH/"><img src="https://github.com/ganiyucall911/VaultETH/actions/workflows/pages.yml/badge.svg" alt="Pages"></a>
  <img src="https://img.shields.io/badge/platform-iOS%20%7C%20Android-111418" alt="Platform">
  <img src="https://img.shields.io/badge/license-Proprietary-red" alt="License: Proprietary">
</p>

<p align="center">
  <img src="docs/assets/promo-banner.jpg" width="840" alt="VaultETH banner">
</p>

---

VaultETH is an executive, self-custodial multi-chain wallet engineered for sovereign asset ownership and uncompromising privacy. Built natively for **iOS (SwiftUI, iOS 17+)** and **Android (Jetpack Compose, Android 8.0+)**, it manages multi-chain assets from a single 12-word master seed phrase — no accounts, no cloud dependency, and no telemetry.

VaultETH is a standalone wallet product. It owns its native clients, wallet identity, key lifecycle, signing, transaction validation, local state and release lifecycle. It does not require PLUCO Network, Velnor, Models by Vectolith, or another Vectolith product. Blockchain RPC endpoints and optional wallet-connect surfaces are configured and secured by VaultETH itself.

## Screenshots

<p align="center">
  <img src="docs/assets/show-home.webp" width="180" alt="VaultETH wallet home">
  <img src="docs/assets/show-assets.webp" width="180" alt="VaultETH assets">
  <img src="docs/assets/show-add.webp" width="180" alt="VaultETH add asset">
  <img src="docs/assets/show-activity.webp" width="180" alt="VaultETH activity timeline">
  <img src="docs/assets/show-buy.webp" width="180" alt="VaultETH buy amount">
      <img src="docs/assets/show-review.webp" width="180" alt="VaultETH checkout review">
      <img src="docs/assets/show-swap.webp" width="180" alt="VaultETH swap">
      <img src="docs/assets/show-settings.webp" width="180" alt="VaultETH settings">
    </p>

    <p align="center">
      <a href="https://ganiyucall911.github.io/VaultETH/"><strong>Live showcase</strong></a> ·
      <a href="https://ganiyucall911.github.io/VaultETH/app.html">Web demo</a>
    </p>

## Design System

VaultETH uses one liquid glass language across every screen:

- Materials: translucent surfaces over a live ambient backdrop (mint, azure and violet pooled light), with a hairline rim on the top edge and specular highlights that read like glass over dark.
- Palette: a single accent mint #28D17C on near-black #0A0B0D, with opacity-based hairlines instead of hard borders.
- Icons: monochrome line marks only, no emoji, no filled illustrations.
- Spacing: an 8pt rhythm, one clear action per screen.

The same materials drive the marketing site in docs/.

## Supported Blockchain Networks

- **Ethereum Mainnet** (Chain ID: 1)
- **Arbitrum One** (Chain ID: 42161)
- **Base** (Chain ID: 8453)
- **Optimism** (Chain ID: 10)
- **Polygon PoS** (Chain ID: 137)
- **BNB Smart Chain** (Chain ID: 56)
- **Avalanche C-Chain** (Chain ID: 43114)
- **Linea** (Chain ID: 59144)
- **Sepolia Testnet** (Chain ID: 11155111)
- **Custom EVM Networks** (User-configurable RPC URL and Chain ID)
- **Cross-Chain Derived Addresses**: Native deposit derivation for **Solana** (Ed25519) and **Bitcoin SegWit** (BIP-84 Bech32)

---

## Current Limitations

VaultETH is intentionally scoped and honest about what ships today:

- Outgoing sends are supported only for **native assets** on the listed EVM networks.
- Solana and Bitcoin addresses are derived for **receiving deposits only** — VaultETH cannot sign or broadcast Solana or Bitcoin transactions. Legacy Android wallets are not opened for mnemonic access during startup. Their Solana and Bitcoin receive addresses remain unavailable until the owner explicitly requests re-derivation and completes fresh strong-biometric authorization; a missing recovery phrase produces no address, never an EVM-address fallback.
- **ERC-20 / token transfers are not supported.** The iOS and Android codebases include token metadata and read-only `balanceOf` foundations. The iOS client contains an ERC-20 `transfer` signing path that is **disabled by default** (`ERC20Feature.sendsEnabled = false`) and is not reachable from the UI until it passes security review; Android does not implement ERC-20 transfer signing. Approvals and swaps are not supported.
- **Android is not approved for real-fund release.** Recovery-phrase viewing, legacy receive-address re-derivation and native transaction signing require a fresh strong-biometric-bound Android Keystore proof. The send path rechecks chain ID, nonce, balance and transaction simulation before signing. Independent physical-device security testing and specialist review remain mandatory before real-fund use or store release.
- The token list, holdings, USD prices, percentage changes, charts, and portfolio total shown in the apps are **static demo data**, not live market data.
- **Buy and Swap are UI-only.** Both flows ship as complete, working screens (amount, payment method, review) over demo data; no fiat on-ramp, DEX or swap router is wired to them yet, so they do not settle on-chain. VaultETH charges no protocol fee; sends are single native-asset transactions to the recipient, and the displayed outlay is the transfer amount plus the estimated network gas fee.

---

## Core Architecture & Features

1. **Platform Key Storage and Authentication**
   - **iOS:** Stored in the iOS Keychain with `kSecAttrAccessibleWhenUnlockedThisDeviceOnly` and gated by device-owner authentication (Face ID / Touch ID / passcode).
   - **Android:** Recovery phrases are stored using `EncryptedSharedPreferences` backed by Android Keystore encryption (`AES256_GCM` / `AES256_SIV`). Every reviewed app-initiated read of a stored recovery phrase—recovery-phrase viewing, legacy receive-address re-derivation and transaction signing—requires a fresh strong-biometric-bound Android Keystore proof. The `SecureVault` read boundary verifies the proof before releasing the phrase. Legacy wallets are not read automatically at startup.
   - Cloud backup is disabled (`allowBackup="false"`, no iCloud sync).
   - **iOS:** Keychain byte buffers are cleared with `resetBytes` on the documented signing and storage paths. Android byte arrays are cleared at selected derivation points, but Kotlin `String` and provider-managed copies cannot be reliably zeroed.

2. **Pre-Flight Transaction Simulation (iOS and Android)**
   - Both send flows execute a pre-flight simulation and gas estimation before authorization.
   - Android rechecks wallet/network identity, chain ID, nonce and balance, then simulates the exact reviewed transfer again before signing. The authorization proof is bound to the transaction plan and expires after two minutes.
   - The iOS flow parses standard ABI revert reasons (`Error(string)`) so failed contract calls can be caught before spending gas. Android's implementation is under CI and physical-device verification in the current security PR.

3. **EVM Native-Asset Transaction Signing**
   - Dynamic dual-mode signing: EIP-1559 (Type 2) and legacy gas pricing, applied per network.
   - Deterministic derivation: BIP-39 / BIP-32 / BIP-44 (`m/44'/60'/0'/0/x`).

4. **Discreet Privacy & Zero Telemetry**
   - One-tap discreet balance masking (`•••••••• ETH`) for public environments.
   - **Zero** analytics SDKs, trackers, third-party advertising, or remote telemetry.
   - All external RPC communication strictly enforces TLS/HTTPS transport encryption.

## Project Layout

```text
├── Assets.xcassets/          # App icon (1024x1024) and visual assets
├── project.yml               # XcodeGen project specification (single source of truth)
├── PrivacyInfo.xcprivacy     # Apple privacy manifest (CA92.1 required reason)
├── *.swift                   # Native iOS Swift & SwiftUI application source
│   ├── VaultETHApp.swift      # App entry point
│   ├── LiquidGlass.swift      # Design system: materials, rims, ambient backdrop
│   ├── RootView.swift         # Shell, tab bar and Home
│   ├── BuyFlowView.swift      # Buy: amount -> payment -> review
│   ├── SwapFlowView.swift     # Swap: pay -> receive -> review
│   ├── AddAssetView.swift     # Token catalogue and custom ERC-20 entry
│   ├── TransactionHistoryView.swift  # Day-grouped activity timeline
│   ├── WalletEngine.swift     # TrustWalletCore signing & derivation
│   ├── WalletStore.swift      # State management & balance polling
│   ├── EthereumRPC.swift      # JSON-RPC client & simulation engine
│   ├── KeychainVault.swift    # Secure keychain storage
│   └── ...                    # Send/Receive/ENS/QR UI
├── android/                  # Native Android application (Jetpack Compose + Keystore)
    ├── docs/                     # Interactive web showcase & documentation (GitHub Pages)
    │   └── vendor/               # Pinned ethers UMD bundle so the demo runs on static hosting
    ├── server.js                 # Local dev server for the web demo (npm run dev)
    ├── package.json              # Web tooling: express, qrcode, ethers
├── SUBMISSION_KIT.md         # App Store Connect & Google Play metadata
├── APP_STORE_CHECKLIST.md    # Pre-flight release checklist
├── PRIVACY_POLICY.md         # Privacy policy
├── SECURITY.md               # Security release gates and disclosures
└── THREAT_MODEL.md           # Assets, trust boundaries, mitigations, residual risks
```

## Web showcase safety and release checks

The deployed website is a **disposable Sandbox demo**, not a real-money wallet.
It never accepts real secret imports or broadcasts to external chains. Demo keys
and simulated balances live only in the current tab and reset on reload. Sample
prices are not a live market feed; swaps and purchases do not execute.

Run `npm ci --ignore-scripts`, `npm run build`, `npm test`, and
`npm audit --omit=dev --audit-level=high` before shipping web changes. Start the
Express server with `npm start` (`PORT` defaults to 3000).
See [web release readiness](docs/PRODUCTION_READINESS.md) for existing-browser
wallet migration, security boundaries, preview checks and remaining audit gates.

## Build & Testing

### iOS (Xcode 15 / 16, macOS 14+)

```bash
brew install xcodegen                 # one-time
xcodegen generate --spec project.yml   # generate VaultETH.xcodeproj
open VaultETH.xcodeproj
xcodebuild test -scheme VaultETH -destination 'platform=iOS Simulator,name=iPhone 16 Pro'
```

*CI:* verified on GitHub Actions with `macos-14` and Xcode 16.

### Android (Android Studio / Gradle, JDK 17)

```bash
cd android
./gradlew testDebugUnitTest
./gradlew assembleDebug
```

*CI:* verified on GitHub Actions with Ubuntu and Temurin JDK 17.

## Security

- VaultETH is strictly a self-custodial software wallet. The developers have **no access** to your funds, passwords, or recovery phrases.
- Release signing uses repository secrets only. Without signing secrets, the release workflow publishes explicitly named unsigned artifacts.
- **Never commit seed phrases, private keys, keystores (`*.jks`, `*.keystore`), certificates, or API secrets.** Strict `.gitignore` rules prevent sensitive artifacts from being tracked.
- See `SECURITY.md` and `THREAT_MODEL.md` for the full disclosure process and threat model.

## License

**Proprietary — All Rights Reserved.** Copyright (c) 2026 Ganiyu

This software and its source are proprietary. No part of it may be copied, modified, distributed, sublicensed, sold, or used to create derivative or competing works without prior written permission from the copyright holder. See `LICENSE` for the full terms.
