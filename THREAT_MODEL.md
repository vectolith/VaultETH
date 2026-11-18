# VaultETH Threat Model

## Scope and security objectives

VaultETH is a self-custodial wallet for EVM native-asset transfers. The primary security objectives are to keep recovery phrases and derived signing keys under the user's control, prevent unauthorized signing, and make the network and transaction details visible before authorization.

The iOS and Android apps share wallet concepts but have platform-specific key storage and UI implementations. The iOS client has device-owner authentication and pre-flight transaction simulation. The current Android client encrypts its local secret store but does not enforce `BiometricPrompt` before mnemonic reads or signing, and does not implement the equivalent simulation gate; Android is therefore prototype-only and not approved for real-fund use. ERC-20 support currently consists only of token metadata and a read-only `balanceOf` call foundation. It does not enable token transfers, approvals, swaps, or contract execution. Solana and Bitcoin addresses are receive-only.

## Assets and trust boundaries

| Asset or boundary | Security relevance |
|---|---|
| Recovery phrase and derived private keys | Control over wallet funds; must not leave protected local storage except for signing. |
| Wallet addresses, transaction history, and user labels | Public or user-visible data stored locally; may reveal financial activity if the device is shared. |
| Device and operating system | Enforce local authentication and protect app storage; a compromised or unlocked device can defeat app-level controls. |
| RPC providers and the public blockchain | Supply untrusted balances, iOS simulation results, fees, and transaction status; providers can observe queried addresses and IP addresses. |
| Token contract and token metadata | Contract responses and token names/symbols are untrusted; a contract may be malicious or non-standard. |
| Demo portfolio data | Static sample values can be mistaken for real balances or market prices unless clearly labeled. |

## Threats and mitigations

| Threat | Mitigation and remaining limitation |
|---|---|
| Recovery phrase theft from app storage | iOS uses the Keychain with device-owner authentication. Android uses Android Keystore-backed encrypted preferences, but its current app path does not require user authentication before decrypting a mnemonic; this is a release blocker. Cloud backup is disabled. Platform compromise, malicious accessibility tooling, and memory inspection remain out of scope. |
| Unauthorized signing on a shared or unattended device | iOS sensitive key access requires device-owner authentication. Android currently lacks a BiometricPrompt gate before mnemonic reads and signing, so Android must not be used with real funds. Signing is local; the app does not send recovery phrases or private keys to RPC providers. Authentication cannot protect a device already controlled by an attacker. |
| Phishing, wrong recipient, or network confusion | On iOS, address validation, chain-ID checks, transaction review, simulation, and fee/outlay presentation reduce mistakes. Android has no equivalent pre-flight simulation gate yet and remains prototype-only. ENS resolution and RPC responses are not independent proof of recipient intent; users must verify the final address and network. |
| Malicious, stale, or unavailable RPC response | RPC is treated as untrusted input, HTTPS is required for production endpoints, and configured endpoints can fail over. A provider may still lie about state, censor requests, or observe queried addresses. Simulation is advisory and cannot guarantee later execution. |
| Malicious token contract or counterfeit token metadata | ERC-20 reads are limited to `eth_call` of `balanceOf`; returned data and token metadata must not be treated as verified. Token transfers and approvals are not supported. A read result does not establish token legitimacy or value. |
| Confusion between sample portfolio figures and real holdings | Portfolio holdings and most displayed market values are static demo data and are labeled as such. The separately identified native EVM balance is read from the selected network. Demo values must never be used to authorize or calculate a transaction. |
| Loss of funds from unsupported chains or contract behavior | Native sends are EVM-only; Solana and Bitcoin are receive-only. The app does not provide a guarantee that a contract will behave as expected or that a transaction can be reversed. |

## Out of scope and release requirements

This model does not claim protection against a compromised operating system, a malicious or modified app build, coercion, user disclosure of a recovery phrase, compromised signing dependencies, blockchain consensus failure, or loss caused by an irreversible user-authorized transaction.

Before handling real funds, release candidates still require passing platform CI, independent review of key derivation/storage/signing, and physical-device testing of backup, recovery, and authentication flows. Android additionally requires hardware-enforced authentication for secret access/signing and a pre-flight simulation/gas-estimation gate; until both are implemented and independently tested, Android remains prototype-only. ERC-20 transaction signing must not be enabled without a separate review of token decimals, contract/network identity, simulation, approval semantics, and transaction review.
