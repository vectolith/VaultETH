# VaultETH Store Submission Preparation

**Product brand:** Vectolith  
**App name:** VaultETH  
**Bundle ID / Android application ID:** `com.vaulteth.app`  
**Release status:** Not approved for public store submission. This document is a preparation checklist, not a declaration of store compliance.

## Verified feature scope

- Self-custodial wallet implementation with iOS Keychain and Android Keystore-backed storage. Android recovery-phrase reads and native transaction signing now require a fresh strong-biometric-bound Keystore proof in the reviewed source flows.
- Native-asset sends on supported EVM networks.
- Solana and Bitcoin address derivation for receiving only; signing and sending on those networks are not implemented.
- ERC-20 transfers are disabled and are not a released capability.
- Token catalogue, token holdings, USD prices, charts, and portfolio totals contain static demonstration data; they are not live prices or wallet-derived balances.
- Buy and swap flows are UI-only and do not settle transactions.
- No Vectolith-hosted wallet account service is required by the current wallet implementation.
- The app sends blockchain JSON-RPC requests to selected built-in or user-configured RPC endpoints.

## Release blockers

Do not submit until all of the following are resolved:
1. The legal seller/developer identity is confirmed against the actual registered entity and the relevant store account.
2. Privacy-policy and support URLs are deployed on a domain controlled by Vectolith and verified from a signed-out browser.
3. Apple App Privacy and Google Play Data Safety declarations account for third-party RPC provider processing. Do not select a blanket “no data collected” response without reviewing provider policies and the final app binary.
4. The exact iOS and Android release artifacts pass physical-device testing and the applicable automated test suites.
5. Android physical-device verification of biometric gating, key invalidation, recovery, transaction simulation and signing is complete; independent security review, release signing, store metadata, and rollback procedures are complete.

## 1. Store identity and URLs

| Field | Value |
|---|---|
| Public product brand | Vectolith |
| App name | VaultETH |
| Bundle ID / package name | `com.vaulteth.app` |
| Category | Finance (confirm in each store's current questionnaire) |
| Legal seller/developer name | **Must match the verified registered legal entity and store account** |
| Marketing URL | **Not verified — do not submit yet** |
| Privacy policy URL | **Not verified — do not submit yet** |
| Support URL | **Not verified — do not submit yet** |

Do not reuse a personal GitHub Pages URL or a third-party domain as a Vectolith contact destination unless ownership and long-term control have been verified.

## 2. Product listing copy

### Promotional text

Self-custodial EVM wallet with local key protection, transaction review, and receive-only Solana and Bitcoin addresses.

### Description

VaultETH is a self-custodial wallet for native-asset transactions on supported EVM networks. Recovery phrases and signing material are protected using platform secure-storage facilities.

**Supported functionality**
- Create or import a wallet on the device.
- View native EVM balances from the selected RPC network.
- Send native assets on supported EVM networks after transaction review and local authorization.
- Derive Solana and Bitcoin addresses for receiving only.
- Resolve ENS names and display transaction history.
- Configure supported EVM networks and RPC endpoints.

**Important limitations**
- Solana and Bitcoin outgoing transactions are not supported.
- ERC-20 transfers and approvals are not enabled.
- Buy and swap screens do not execute purchases or swaps.
- Token lists, token holdings, portfolio totals, USD prices, percentage changes, and most chart ranges are demonstration data. They are not live market information or wallet-derived balances.
- A blockchain transaction is public and generally irreversible once confirmed. Always verify the network, recipient, asset, amount, and fee before authorizing a transaction.

**Network providers and privacy**
VaultETH uses blockchain RPC endpoints to read public chain state and broadcast signed transactions. The selected provider can receive the device's IP address, queried public wallet and contract addresses, RPC methods and parameters, request timestamps, and signed transaction payloads. RPC providers are independent third parties and apply their own logging and retention policies. The app is designed not to transmit recovery phrases or private keys.

The current codebase does not include an analytics or advertising SDK and does not require a Vectolith-hosted wallet account. These facts do not mean that no data is processed by RPC providers, app stores, public blockchains, or external websites.

## 3. App review instructions

No account registration is required for the current wallet flow. Reviewers can create a new test wallet or import the well-known public test phrase below. This phrase is public test material and must never be funded with real assets:

```text
abandon abandon abandon abandon abandon abandon abandon abandon abandon abandon abandon about
```

Test only on supported test networks and with no real funds. Buy and swap are not operational. Solana and Bitcoin are receive-only. ERC-20 transfers are disabled.

Permissions:
- Camera: QR-code scanning.
- Face ID / Touch ID / Android BiometricPrompt: local authorization for protected wallet operations. Android source enforces a fresh strong-biometric-bound Keystore proof before each reviewed recovery-phrase read or native transaction signing operation; physical-device verification remains outstanding.

## 4. Privacy and data-safety questionnaire preparation

### Data flows that must be reviewed

| Data / processing | Where it goes | Submission treatment |
|---|---|---|
| Recovery phrase and private signing material | Local Keychain / Keystore-backed storage | Verify final binary and platform storage controls; never declare as transmitted. |
| Wallet labels, preferences, local history | Local app storage | Explain local storage and user deletion controls. |
| Public wallet and contract addresses in JSON-RPC calls | Selected RPC provider | Review provider terms and disclose applicable collection/use under current Apple and Google definitions. |
| Device IP address and connection metadata | Selected RPC provider and hosting/network infrastructure | Review provider logs/retention and disclose applicable processing. |
| RPC method parameters, request times, and signed raw transaction broadcasts | Selected RPC provider | Explain that transaction payloads are public-chain transaction data; never include recovery phrases or private keys. |
| Confirmed blockchain transactions | Public blockchain | Explain that addresses, assets, amounts, fees, and contract interactions are publicly visible and generally immutable. |
| Analytics and advertising identifiers | No analytics or advertising SDK is present in the current codebase | Re-check the final binary, dependencies, and any future integrations before answering. |

### Apple App Privacy

- Do not choose “No data collected” solely because Vectolith does not operate a wallet account backend.
- Review whether the RPC provider's receipt and retention of IP addresses, public wallet addresses, RPC parameters, and signed transactions meets Apple's definition of data collection by the app or third-party partners.
- Determine whether each applicable data type is linked to the user and its purpose using Apple's current definitions and the actual providers' policies.
- The current `PrivacyInfo.xcprivacy` declares no tracking and no app-collected data types. This manifest is not proof that independent RPC providers do not process information. Reconcile the manifest with the final binary, SDK inventory, provider behavior, and Apple's current requirements before submission.
- Confirm required-reason API declarations and export-compliance answers against the final binary.

### Google Play Data Safety

- Do not mark every data category as “not collected” without evaluating third-party RPC processing.
- Review device/network identifiers, public wallet addresses, financial activity and transaction payloads against Google's current definitions.
- Disclose whether data is shared with RPC providers, whether it is encrypted in transit, and what deletion controls actually exist.
- Do not promise that uninstalling the app immediately deletes all Keychain/Keystore data or third-party provider logs. Public blockchain records cannot be deleted by VaultETH.

## 5. Security and functionality release checks

- [ ] Verify wallet creation, recovery, import, and address derivation on physical iOS and Android devices.
- [ ] Verify Android strong-biometric proof enforcement, cancellation/failure behavior, key invalidation after biometric enrollment changes, and rejection of replayed or wrong-wallet challenges.
- [ ] Verify local secret storage, biometric/passcode fallback, key invalidation, app-switcher privacy, and device compromise limitations.
- [ ] Confirm recovery phrases and private keys never appear in network requests, logs, analytics, crash reports, or screenshots.
- [ ] Test EVM chain-ID validation, recipient validation, transaction simulation, fee estimation, signing, broadcast, and receipt handling on physical Android and iOS devices.
- [ ] Verify custom RPC endpoint validation and HTTPS requirements for production.
- [ ] Verify that unsupported ERC-20, swap, purchase, Solana-send, and Bitcoin-send actions remain disabled and clearly described.
- [ ] Ensure demo balances and charts are prominently labeled and cannot be mistaken for real holdings or performance.
- [ ] Run iOS and Android unit/UI tests and retain evidence for the exact release commit.
- [ ] Complete VoiceOver/TalkBack, text scaling, contrast, focus, and reduced-motion checks.
- [ ] Complete independent review of transaction authorization and recovery flows.

## 6. Signing, artifacts, and distribution

The repository's GitHub Actions workflows can build artifacts. Android signing requires configured protected signing secrets; without them, artifacts must be clearly labeled unsigned. The current iOS workflow produces an unsigned IPA and does not submit to App Store Connect.

- [ ] Configure signing credentials in protected repository secrets; never commit signing keys or passwords.
- [ ] Verify artifact signatures and SHA-256 checksums.
- [ ] Test signed release artifacts on supported physical devices.
- [ ] Configure store service-account access only when a real release owner authorizes it.
- [ ] Do not announce an App Store or Google Play release until the store has approved and published the exact build.

## 7. Legal and policy review

Confirm current store rules for cryptocurrency wallet applications, seller identity, supported jurisdictions, age rating, export compliance, and any licensing or registration obligations. This checklist is technical preparation, not legal advice or proof of regulatory authorization.
