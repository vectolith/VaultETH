import Foundation

struct ERC20TokenContract: Hashable, Sendable {
    let chainID: UInt64
    let contractAddress: String
    let name: String
    let symbol: String
    let decimals: Int
}

/// Token sends stay disabled until the feature has been security reviewed.
enum ERC20Feature {
    static let sendsEnabled = false
}

enum ERC20ABI {
    private static let balanceOfSelector = "70a08231"
    static let transferSelector = Data([0xa9, 0x05, 0x9c, 0xbb])

    static func balanceOfCallData(ownerAddress: String) throws -> String {
        let address = try WalletEngine.validateRecipient(ownerAddress)
        let word = String(address.dropFirst(2)).lowercased()
        return "0x\(balanceOfSelector)\(String(repeating: "0", count: 64 - word.count))\(word)"
    }

    static func decodeBalance(_ result: String) throws -> Data {
        guard let balance = Data(vaultHex: result), balance.count == 32 else {
            throw WalletError.rpcMalformedResult
        }
        return balance
    }

    static func transferCallData(to recipient: String, amount: Data) throws -> Data {
        let validated = try WalletEngine.validateRecipient(recipient)
        guard let addressData = Data(vaultHex: validated), addressData.count == 20 else {
            throw WalletError.invalidAddress
        }
        var data = transferSelector
        data.append(Data(repeating: 0, count: 12) + addressData)
        data.append(amount.leftPadded(to: 32))
        return data
    }
}

extension Data {
    func leftPadded(to length: Int) -> Data {
        count >= length ? self : Data(repeating: 0, count: length - count) + self
    }
}