import Foundation

enum ERC20ABI {
    /// Function selector for transfer(address,uint256)
    static let transferSelector = Data([0xa9, 0x05, 0x9c, 0xbb])

    static func transferCallData(to recipient: String, amount: Data) throws -> Data {
        let validated = try WalletEngine.validateRecipient(recipient)
        guard let addressData = Data(vaultHex: validated), addressData.count == 20 else {
            throw WalletError.invalidAddress
        }

        var data = transferSelector
        data.append(Data(repeating: 0, count: 12))
        data.append(addressData)
        data.append(amount.leftPadded(to: 32))
        return data
    }
}

extension Data {
    func leftPadded(to length: Int) -> Data {
        if count >= length { return self }
        return Data(repeating: 0, count: length - count) + self
    }
}