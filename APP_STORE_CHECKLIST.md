# App Store Submission Checklist & Guide

This checklist distinguishes repository implementation from account-owner and store-console actions. A checked repository item is not a substitute for testing the final signed release artifact.

## 1. Repository and application readiness

| Requirement | Current evidence | Release action |
|---|---|---|
| iOS privacy manifest | `PrivacyInfo.xcprivacy` declares no tracking and no collected-data types for app-controlled collection. | Reconcile this manifest with the final binary and every SDK/dependency before submission. Third-party RPC disclosure remains required in the privacy policy and app privacy questionnaire where applicable. |
| iOS secure storage | Recovery material uses the iOS Keychain with device-owner authentication. | Verify on supported physical devices and review the exact accessibility/access-control attributes in the release build. |
| Android secure storage | Android wallet storage uses Android Keystore-backed encryption. | Verify backup exclusions, key invalidation behavior, biometric fallback, and recovery on supported Android versions. |
| Network transport | Production RPC endpoints are required to use HTTPS. | Test every built-in and custom endpoint path; confirm invalid HTTP endpoints fail closed. |
| Privacy policy | `PRIVACY_POLICY.md` and `docs/privacy.html` describe local wallet data, RPC provider visibility, and public blockchain records. | Confirm the published policy matches the shipped binary and is publicly reachable at the exact URL entered in App Store Connect and Google Play Console. |
| Support information | `SUPPORT.md` documents user support and recovery guidance. | Verify the published support destination and response process before submission. |
| Security documentation | `SECURITY.md` and `THREAT_MODEL.md` describe security boundaries and disclosure. | Complete the release-specific threat review and resolve all critical/high findings. |

## 2. Developer account and legal identity

- [ ] Enroll and submit under the correct legal entity and developer account identity. The public product brand is **Vectolith**; the legal seller name must match the actual registered entity and platform requirements.
- [ ] Confirm the applicable Apple and Google policies for cryptocurrency wallet applications in each target region. Do not rely on this checklist as legal advice.
- [ ] Register and verify the bundle identifier `com.vaulteth.app` and the Android application ID.
- [ ] Configure the actual signing team, distribution certificates, and release signing keys. Never commit signing material.
- [ ] Verify that the person or organization submitting the app has authority to distribute it.

## 3. Store metadata and privacy declarations

- [ ] App name: `VaultETH`.
- [ ] Category and age rating: select based on the actual shipped functionality and current store questionnaires.
- [ ] Enter a publicly reachable privacy-policy URL controlled by Vectolith. Verify the exact URL from a signed-out browser before submission.
- [ ] Enter a publicly reachable support URL controlled by Vectolith. Verify the exact URL from a signed-out browser before submission.
- [ ] Complete Apple App Privacy and Google Play Data Safety declarations against the final release binary and all included SDKs.
- [ ] Do not select a blanket "no data collected" answer without evaluating third-party RPC processing. RPC providers can receive IP addresses, queried public wallet addresses, RPC method parameters, request timestamps, and signed transaction payloads.
- [ ] Disclose that public blockchain transactions are visible and generally immutable.
- [ ] Confirm whether custom RPC endpoints or external links introduce additional third-party processing.

## 4. Functional and security verification

- [ ] Test wallet creation, recovery phrase display, backup acknowledgement, wallet import, and address derivation on physical devices.
- [ ] Verify that recovery phrases and private keys are never sent in network requests or written to ordinary logs.
- [ ] Test biometric authorization, device-passcode fallback, app backgrounding, lock-screen/app-switcher privacy, and key invalidation.
- [ ] Test native-asset transfers on supported EVM networks using controlled test wallets and low-value test transactions.
- [ ] Verify chain-ID checks, recipient validation, transaction simulation, gas estimation, signing, broadcast, and receipt polling.
- [ ] Verify unsupported features remain disabled and are not presented as operational. Current limitations include ERC-20 transfers, swaps, fiat purchases, and non-EVM signing/broadcasting.
- [ ] Clearly label static portfolio, token-price, and sample-holding content as demonstration data; never present it as a live wallet balance or live market quote.
- [ ] Run all iOS and Android automated tests and retain the CI results for the exact release commit.
- [ ] Complete accessibility checks, including VoiceOver/TalkBack, text scaling, contrast, focus order, and reduced motion.

## 5. TestFlight and Play testing

- [ ] Produce signed release artifacts using protected signing credentials.
- [ ] Install and test the exact artifacts on supported physical iOS and Android devices.
- [ ] Run a limited TestFlight / Play testing track before public release.
- [ ] Verify installation, upgrade, backup/recovery guidance, transaction history, and failure recovery.
- [ ] Do not use real recovery phrases or significant funds in test runs.
- [ ] Resolve all critical and high-severity issues before public rollout.

## 6. Release evidence

For each release, retain the source commit, build workflow results, artifact checksums, dependency audit, test results, privacy review, threat-model changes, store metadata version, and rollback/withdrawal plan. A successful CI build alone does not establish App Store or Google Play approval.
