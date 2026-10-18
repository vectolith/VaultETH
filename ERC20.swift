import Foundation

struct ERC20TokenContract: Hashable, Sendable {
    let chainID: UInt64
    let contractAddress: String
    let name: String
    let symbol: String
    let decimals: Int
}

enum ERC20ABI {
    static let transferSelector = Data([0xa9, 0x05, 0x9c, 0xbb]) // transfer(address,uint256)

    static func transferCallData(to: String, amount: Data) throws -> Data {
        guard let toAddress = Data(vaultHex: to), toAddress.count == 20 else {
            throw WalletError.invalidAddress
        }
        var data = transferSelector
        data.append(Data(repeating: 0, count: 12) + toAddress) // left-pad address to 32 bytes
        data.append(amount.leftPadded(to: 32))
        return data
    }
}