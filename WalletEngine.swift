import Foundation
import WalletCore

/// Key generation, import, address validation and transaction signing (via Trust Wallet Core).
/// Private keys are derived on demand from the Keychain-held phrase and never stored or logged.
final class WalletEngine: @unchecked Sendable {
    private let vault = KeychainVault()

    struct PaymentURI: Equatable {
        let recipient: String
        let amountETH: String?
    }

    static func parsePaymentURI(_ raw: String) -> PaymentURI {
        var s = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        var amountETH: String?

        if s.lowercased().hasPrefix("ethereum:") {
            s = String(s.dropFirst("ethereum:".count))
            if s.hasPrefix("//") { s = String(s.dropFirst(2)) }
            if s.lowercased().hasPrefix("pay-") { s = String(s.dropFirst(4)) }

            if let queryIndex = s.firstIndex(of: "?") {
                let queryString = String(s[s.index(after: queryIndex)...])
                s = String(s[..<queryIndex])

                for item in queryString.split(separator: "&") {
                    let pair = item.split(separator: "=", maxSplits: 1)
                    guard pair.count == 2 else { continue }
                    let key = pair[0].lowercased()
                    let val = String(pair[1])
                    if key == "amount" {
                        if (try? ETHAmount.wei(from: val)) != nil {
                            amountETH = val
                        }
                    } else if key == "value" {
                        if let formatted = parseWeiValue(val) {
                            amountETH = formatted
                        }
                    }
                }
            }

            if let atIndex = s.firstIndex(of: "@") {
                s = String(s[..<atIndex])
            }
        }

        return PaymentURI(recipient: s, amountETH: amountETH)
    }

    private static func parseWeiValue(_ val: String) -> String? {
        let v = val.lowercased()
        if v.contains("e") {
            let parts = v.split(separator: "e")
            guard parts.count == 2, let exp = Int(parts[1]), exp == 18 else { return nil }
            let base = String(parts[0])
            if (try? ETHAmount.wei(from: base)) != nil { return base }
            return nil
        }
        guard v