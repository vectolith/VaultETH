# VaultETH Support

VaultETH is a self-custodial wallet product maintained by **Vectolith**.

## Frequently asked questions

### 1. What does non-custodial mean?

Wallet signing material is protected on your device. Vectolith does not operate a hosted wallet account or custody service. Never share your recovery phrase or private key with anyone, including support personnel.

### 2. Can my wallet be recovered if I lose my recovery phrase?

No. If you lose your recovery phrase and cannot access the protected key material on your device, Vectolith cannot recover the wallet. Back up your recovery phrase securely before relying on the wallet. Do not assume uninstalling the app removes all platform secure-storage items; use the wallet-management controls and verify the platform behavior.

### 3. What information is sent to blockchain providers?

VaultETH sends HTTPS JSON-RPC requests to the selected network endpoint. The provider can receive your IP address, queried public wallet and contract addresses, RPC methods and parameters, request timestamps, and signed transaction payloads. RPC providers are independent third parties with their own privacy and retention policies. The app is designed not to transmit recovery phrases or private keys.

Confirmed public-chain transactions may permanently reveal addresses, assets, amounts, fees, and contract interactions.

### 4. Does VaultETH charge fees?

VaultETH does not charge a protocol fee. EVM transactions require network gas fees. Token holdings, token prices, portfolio totals, and most chart data shown in the app are static demonstration data, not live market information or wallet-derived balances.

### 5. Which networks can I send from?

Outgoing sends are supported for native assets on the listed EVM networks. Solana and Bitcoin addresses are receive-only. ERC-20/token transfers are not enabled.

### 6. Can I buy or swap crypto in VaultETH?

No. Buy and swap screens are demonstration UI only and do not execute purchases or exchanges.

### 7. What if a transaction is pending?

Network congestion or RPC-provider issues can delay confirmation. Use the Activity screen to refresh transaction status. A transaction hash can also be checked with a trusted block explorer for the selected network.

### 8. Why does VaultETH require biometric or device-passcode authorization?

The operating system uses local authentication to protect access to wallet secrets and signing operations. Availability and fallback behavior depend on the device and platform.

## Support and security

- **Product owner:** Vectolith.
- **In-app help:** Settings → Support & FAQ.
- **Privacy:** See [PRIVACY_POLICY.md](PRIVACY_POLICY.md).
- **Security reports:** See [SECURITY.md](SECURITY.md).

Support will never ask for your recovery phrase, private key, or live access token. Never send them in a support request.
