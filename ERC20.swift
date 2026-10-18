import Foundation

struct ERC20TokenContract: Hashable, Sendable {
    let chainID: UInt64
    let contractAddress: String
    let name: String
    let symbol: String
    let decimals: Int
}

enum ERC20ABI {
    private static let balanceOfSelector = "70a08231"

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
}
