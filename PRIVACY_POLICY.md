# VaultETH Privacy Policy

**Last updated:** November 18, 2026  
**Product owner:** Vectolith  
**Applies to:** VaultETH for iOS and Android

VaultETH is designed as a self-custodial wallet. The current application does not require a Vectolith-hosted account or wallet service. That does not mean that no information is transmitted: blockchain network requests necessarily disclose certain connection metadata and public wallet information to the RPC provider selected for the active network.

## 1. Information stored on your device

VaultETH stores wallet and app data locally, which may include:
- Recovery phrases and derived signing material in the platform's protected storage (iOS Keychain and Android Keystore-backed storage).
- Public wallet addresses, wallet labels, imported ENS names, and wallet preferences.
- Locally maintained transaction history, including transaction hashes, recipients, amounts, timestamps, and status.
- App preferences and local backup-confirmation state.

The app is designed not to upload recovery phrases or private keys to Vectolith servers or RPC providers. Do not share your recovery phrase with anyone, including support personnel. Device compromise, malware, operating-system compromise, or a user intentionally exporting a secret can defeat local protections.

## 2. Blockchain RPC providers and network metadata

To resolve balances, estimate fees, read public contract data, resolve ENS names, and broadcast signed transactions, VaultETH sends JSON-RPC requests to network endpoints. Built-in endpoints vary by chain and may include PublicNode, Cloudflare, and the official or community RPC endpoint configured for that network. You may also configure a custom RPC endpoint where supported.

An RPC provider may receive:
- Your device's public IP address and ordinary connection metadata.
- Public wallet addresses and contract addresses included in query parameters.
- Requested RPC methods, timestamps, and request metadata.
- A signed raw transaction when you broadcast a transaction. This transaction contains public transaction data and a signature; it does not contain your recovery phrase or private key.

RPC providers operate independently of Vectolith and apply their own privacy, logging, and retention policies. Review the provider's terms and privacy policy before using an endpoint. Using a custom endpoint changes which provider receives this information.

## 3. Public blockchain information

Transactions broadcast to a public blockchain can permanently expose the sender and recipient addresses, transferred assets and amounts, fees, transaction hashes, and related contract interactions. This information is public and generally cannot be removed by Vectolith or VaultETH.

## 4. Analytics, advertising, and Vectolith-operated services

The current app codebase does not include an analytics or advertising SDK, and VaultETH does not require a Vectolith-hosted account service for the wallet operations described above. This statement does not cover third-party RPC providers, blockchain explorers, ENS services, app distribution platforms, or websites you choose to open.

If future releases add analytics, account services, cloud backup, customer support integrations, or other third-party processing, this policy and the relevant app-store privacy disclosures must be updated before release.

## 5. Data retention and deletion

Wallet information and transaction history are maintained locally by the app. Use the app's wallet-management controls to remove wallet data where available. Removing a wallet from the app does not erase transactions already published to a blockchain, and it may not erase copies you exported or stored elsewhere. OS-level secure-storage behavior can differ between iOS and Android; do not assume that uninstalling the app is a substitute for explicitly removing wallet data and safely managing recovery phrases.

RPC providers may retain request logs under their own policies. Vectolith does not control those provider retention periods.

## 6. Children's privacy

VaultETH is a financial software product and is not designed to solicit personal information from children. Users must comply with the age and eligibility requirements that apply in their jurisdiction and in the relevant app store.

## 7. Security

VaultETH uses platform-provided secure storage and HTTPS for configured production RPC endpoints. These controls reduce risk but cannot guarantee security on a compromised device, protect against every malicious RPC response, or guarantee transaction success. Review transaction details and network selection before authorizing a transfer.

Report security vulnerabilities through the private vulnerability-reporting process described in the repository's SECURITY.md. Never include a recovery phrase or private key in a report.

## 8. Changes and contact

This policy may be updated when the app's data flows or third-party services change. The effective date above will be revised when material changes are published. For product support, use the in-app Support & FAQ information. Security reports should use the private reporting route in SECURITY.md.
