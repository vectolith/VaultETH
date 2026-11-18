# VaultETH App Store & Google Play Submission Kit
**Product Owner:** Vectolith  
**Store Developer Account Display Name:** Verify against the active App Store Connect / Google Play Console accounts before submission  
**Bundle ID / Package Name:** `com.vaulteth.app`  
**Version:** `1.0.0` (Build `1`)  
**Product Site:** `https://ganiyucall911.github.io/VaultETH/`  
**Privacy Policy:** `https://ganiyucall911.github.io/VaultETH/privacy.html`  
**Support URL:** `https://ganiyucall911.github.io/VaultETH/support.html`  

This file contains draft store metadata and disclosures. The iOS and Android release gates are different; the Android listing below is **not approved for submission** until its authentication and transaction-simulation gaps are closed.

**Feature disclosure:** Token prices, holdings, charts, and USD portfolio totals are static demo data, not live or wallet-derived. Buy and swap are not integrated. Outgoing sends support native assets on EVM networks only; Solana and Bitcoin addresses are receive-only. VaultETH does not charge or collect protocol fees. The current Android build does not enforce BiometricPrompt authorization before mnemonic access/signing and does not implement the iOS pre-flight simulation gate; it is prototype-only and not approved for real-fund use or Google Play submission.

---

## Part 1: Apple App Store Connect

### 1. App Information
| Field | Value |
|---|---|
| **App Name** | `VaultETH` |
| **Subtitle** | `Self-Custody Multi-Chain Vault` (29/30 characters) |
| **Bundle ID** | `com.vaulteth.app` |
| **Primary Category** | `Finance` |
| **Secondary Category** | `Utilities` |
| **Content Rights** | Does not contain, display, or access third-party content without rights (Owned by developer). |
| **Age Rating** | 17+ (Financial / Cryptocurrency management). Unrestricted Web Access: **No**. Gambling: **No**. |

### 2. Description & Promotional Text

#### Promotional Text (170 characters max):
> Self-custodial EVM wallet with native-asset sends, secure key storage, and transaction simulation. Solana and Bitcoin addresses are receive-only.

#### Description (4,000 characters max):
```markdown
VaultETH is an executive, self-custodial multi-chain crypto wallet engineered for sovereign asset security and uncompromising privacy. Built natively in Swift and SwiftUI, VaultETH places complete cryptographic ownership directly into your hands.

SOVEREIGN SELF-CUSTODY
Your 12-word recovery phrase and private keys are generated on-device and stored in the iOS Keychain using `kSecAttrAccessibleWhenUnlockedThisDeviceOnly` with device-owner authentication (Face ID / Touch ID / passcode). They are not sent to external servers or included in cloud backups.

UNIVERSAL MULTI-CHAIN ARCHITECTURE
Derive addresses from one recovery phrase across supported networks. Outgoing sends are currently limited to native assets on EVM networks:
• Ethereum Mainnet
• Arbitrum One
• Base
• Optimism
• Polygon PoS
• BNB Smart Chain
• Avalanche C-Chain
• Linea
• Sepolia Testnet
• Custom EVM Networks (User-configurable RPC and Chain ID)
• Receive-only derived addresses for Solana and Bitcoin SegWit (outgoing sends are not supported)

Token holdings, prices, charts, and USD portfolio totals shown in the app are static demo data, not wallet balances or live market information. Buy and swap features are not integrated.

PRE-FLIGHT TRANSACTION SIMULATION
Never sign blindly. VaultETH runs dry-run execution (eth_call) and gas estimation before you authorize any transfer. Revert reasons and contract failures are parsed and surfaced instantly, protecting your funds from failed transaction fees.

ENS DOMAIN RESOLUTION & CRYPTOGRAPHIC CRESTS
• Native Ethereum Name Service (ENS) forward resolution and reverse lookup with spoofing verification.
• VaultIdenticon: Deterministic keystone crests uniquely derived from recipient addresses to eliminate copy-paste and clipping mistakes.
• EIP-681 / EIP-831 payment URI parsing for instant QR and clipboard prefill.

DISCREET PRIVACY MODE
Mask the displayed balance with a single tap (•••••••• ETH) when operating in public spaces or recording screen captures. The portfolio value is static demo data; the native EVM balance is queried from the selected network.

ZERO TRACKING. ZERO DATA COLLECTION.
• No analytics frameworks, telemetry, or user tracking SDKs.
• No account registration, email, phone number, or KYC required.
• Strict transport encryption (HTTPS) across all RPC communication.
• VaultETH charges no protocol fee. EVM sends require network gas, which is paid to the blockchain network.
```

#### Keywords (100 characters max):
`crypto,wallet,ethereum,eth,bitcoin,solana,arbitrum,base,optimism,polygon,defi,web3,self-custody,vault`

#### Support & Marketing URLs:
- **Support URL:** `https://ganiyucall911.github.io/VaultETH/support.html`
- **Marketing URL:** `https://ganiyucall911.github.io/VaultETH/`
- **Privacy Policy URL:** `https://ganiyucall911.github.io/VaultETH/privacy.html`

---

### 3. App Review Information (Reviewer Notes)

#### Notes for the App Review Team:
```text
Hello App Review Team,

VaultETH is a non-custodial cryptocurrency software wallet compliant with App Store Review Guideline 3.1.5(a) (Cryptocurrencies):

1. Non-Custodial Architecture:
- VaultETH does not hold, transmit, custody, or manage user funds on central servers.
- The application does not facilitate fiat-to-crypto purchases, fiat currency exchange, initial coin offerings, or custodial exchange trading.
- BIP-39 recovery phrases and private keys are generated directly on the user's device and stored exclusively in the iOS Keychain with hardware-backed biometric access control (kSecAccessControlUserPresence).
- The developer has zero access to user keys or funds.

2. Testing Instructions (No Login Required):
- The app does not require account creation, email, password, or KYC.
- On launch, tap "Create a New Vault" to generate a fresh wallet with a single tap.
- Alternatively, tap "I Already Have a Vault" and import the following test recovery phrase:
  "abandon abandon abandon abandon abandon abandon abandon abandon abandon abandon abandon about"
- You can test Face ID / Passcode biometric authorization, network switching (including Sepolia testnet), QR generation, ENS resolution, and address derivation without spending real funds.

3. Permissions:
- Camera: Used exclusively for scanning recipient payment QR codes (EIP-681 / address).
- Face ID / LocalAuthentication: Used exclusively to authorize local Keychain decryption for viewing the recovery phrase and signing outgoing transactions.

Thank you for your review.
```

---

### 4. App Privacy Nutrition Label

| Question | Selection | Details |
|---|---|---|
| **Do you or your third-party partners collect data from this app?** | **No, we do not collect data from this app** | App does not collect or transmit user data. |
| **Tracking** | **No** | App does not track users across other companies' apps or websites. |
| **Privacy Manifest** | Included in bundle (`PrivacyInfo.xcprivacy`) | Declares `NSPrivacyTracking: false`, `NSPrivacyCollectedDataTypes: []`, and `UserDefaults` API reason `CA92.1`. |

---

### 5. Export Compliance Questionnaire

| Question | Answer |
|---|---|
| **Does your product use encryption?** | **Yes** |
| **Does your product qualify for any exemptions?** | **Yes** |
| **Exemption Reason** | App uses encryption limited to standard digital signatures, authentication, and public blockchain signing implemented via standard public open-source libraries (Trust Wallet Core). Qualifies for Category 5 Part 2 non-controlled exemptions. |
| **Info.plist Setting** | `ITSAppUsesNonExemptEncryption = false` (configured in `project.yml`). Xcode automatically handles export compliance on upload without requiring a French CCAT or BIS declaration. |

---

## Part 2: Google Play Console

### 1. App Details
| Field | Value |
|---|---|
| **App Name** | `VaultETH: Multi-Chain Wallet` |
| **Short Description** | `Self-custodial EVM wallet with receive-only Solana & Bitcoin addresses.` |
| **Package Name** | `com.vaulteth.app` |
| **Default Language** | English (US) – en-US |
| **Category** | Finance |
| **Developer Name** | `vault.` |

#### Full Description (Google Play, 4,000 characters max):
```markdown
NOT APPROVED FOR STORE SUBMISSION — ANDROID PROTOTYPE ONLY

The current Android build is not ready for real-fund use. Recovery phrases are stored using EncryptedSharedPreferences backed by Android Keystore encryption, but the app does not currently require BiometricPrompt authorization before mnemonic reads or transaction signing. The Android native-send path also lacks the iOS pre-flight eth_call and gas-estimation gate.

The Android app supports local wallet creation/import, EVM address derivation, and receive-only Solana/Bitcoin addresses. The Solana and Bitcoin addresses are now derived using SLIP-0010 Ed25519 and BIP-84 respectively, with published-vector tests. Token prices, holdings, charts, and USD portfolio totals are static demo data. Buy and swap are not integrated.

Do not submit this Android build to Google Play or use it to protect or transfer real funds until hardware-enforced user authentication, transaction simulation, key-material lifecycle handling, and independent physical-device security tests are implemented and pass.
```

---

### 2. Google Play Data Safety Form Responses

| Data Category | Collected? | Shared? | Purpose / Reason |
|---|---|---|---|
| **Personal Info** (Name, email, phone, address, user IDs) | **No** | **No** | Not collected. |
| **Financial Info** (Credit card, bank account, credit score) | **No** | **No** | Not collected. On-chain wallet transactions are processed directly on decentralized networks without intermediaries. |
| **Location** (Approximate or precise) | **No** | **No** | Not collected. |
| **Messages / SMS / Photos / Audio** | **No** | **No** | Not collected. |
| **App Activity / Performance / Device IDs** | **No** | **No** | Zero analytics or crash reporting SDKs installed. |
| **Data Encryption in Transit** | **Yes** | — | All external communications (JSON-RPC) use strict HTTPS encryption. |
| **Data Deletion Request** | **Not applicable** | — | App does not store user data on remote servers. Deleting the wallet or uninstalling the app deletes all local data immediately. |

---

### 3. Financial Features & Policy Declaration
- **Financial Feature:** Virtual Currency / Crypto Wallet
- **Custody Type:** Non-Custodial Software Wallet
- **Fiat Currency Exchange / Custodial Brokerage:** No (VaultETH does not offer custodial brokerage or fiat payment processing).
- **Compliance Statement:**
  > "VaultETH is a self-hosted, non-custodial software wallet tool. Users generate and maintain exclusive custody of their cryptographic keys locally on their devices. The application does not offer fiat financial services, custody of funds, lending, or regulated investment advice."

---

## Part 3: Asset Verification & Links Checklist

- [x] **App Icon (iOS):** `Assets.xcassets/AppIcon.appiconset/AppIcon-1024.png` (1024x1024 PNG)
- [x] **App Icon (Android):** `android/app/src/main/res/mipmap-xxxhdpi/ic_launcher.png`
- [x] **Feature Graphic (1024x500):** `docs/assets/promo-banner.jpg` (16:9 / 1920x1080 high-res)
- [x] **App Store Screenshots (iPhone 15 Pro, 1290x2796 — real simulator captures):**
  - `docs/assets/appstore-screen-1.jpg` (Vault home: balance, real token icons, trending)
  - `docs/assets/appstore-screen-2.jpg` (Wallets manager)
  - `docs/assets/appstore-screen-3.jpg` (Activity history)
  - `docs/assets/appstore-screen-4.jpg` (Settings & security)
- [x] **Privacy Policy Web Page:** `https://ganiyucall911.github.io/VaultETH/privacy.html`
- [x] **Support & FAQ Web Page:** `https://ganiyucall911.github.io/VaultETH/support.html`

---

## Part 4: Automated CI/CD Release & Distribution

VaultETH includes full GitHub Actions release automation via [`.github/workflows/release.yml`](.github/workflows/release.yml) to eliminate manual local builds.

### 1. Triggering an Automated Build & Release
You can trigger the pipeline in two ways:

- **Option A: Push a Version Tag (CLI):**
  ```bash
  git tag v1.0.0
  git push origin v1.0.0
  ```
- **Option B: One-Click in GitHub Actions UI:**
  1. Go to your repository's **Actions** tab on GitHub.
  2. Select **Build & Release Distribution**.
  3. Click **Run workflow**, enter your desired version (e.g. `1.0.0`), and run.

### 2. Generated Release Assets
The automated workflow will build and publish a GitHub Release containing:
- `VaultETH-Android-release.apk` / `VaultETH-Android-release-unsigned.apk`: Signed only when all Android signing secrets are configured; otherwise clearly marked unsigned.
- `VaultETH-Android-release.aab` / `VaultETH-Android-release-unsigned.aab`: Signed only when all Android signing secrets are configured; otherwise clearly marked unsigned. Store deployment also requires the Google Play service-account secret.
- `VaultETH-Android-debug.apk`: Debug APK with verbose logging.
- `VaultETH-iOS-unsigned.ipa`: Packaged iOS app bundle compiled on macOS-14.
- `SHA256SUMS.txt`: Cryptographic integrity checksums.

The workflow does not sign iOS builds or submit them to App Store Connect.

### 3. Optional Google Play Delivery
Google Play Internal Testing delivery is currently blocked. In addition to the service-account secret and Android signing secrets, the workflow requires the repository Actions variable `ANDROID_RELEASE_READY=true`. Set that variable only after Android biometric authorization, pre-flight transaction simulation, key-material lifecycle review, and physical-device security tests have all passed. The current Android build does not satisfy those gates, so do not set the variable or submit the build. TestFlight delivery and iOS release signing are not configured.

| Secret Name | Platform | Description |
|---|---|---|
| `GOOGLE_PLAY_SERVICE_ACCOUNT_JSON` | Google Play | JSON key file contents of a Google Cloud Service Account linked to Google Play Developer API with release management permissions. |
