import Foundation
import WalletCore

// MARK: - ERC-20 Models & ABI

struct ERC20TokenContract: Hashable, Sendable {
    let chainID: UInt64
    let contractAddress: String
    let name: String
    let symbol: String
    let decimals: Int
}

enum ERC20ABI {
    /// Function selector for transfer(address,uint256)
    static let transferSelector = Data([0xa9, 0x05, 0x9c, 0xbb])

    static func transferCallData(to recipient: String, amount: Data) throws -> Data {
        let validated = try WalletEngine.validateRecipient(recipient)
        guard let addressData = Data(vaultHex: validated), addressData.count == 20 else {
            throw WalletError.invalidAddress
        }

        var data = transferSelector
        // Left-pad address to 32 bytes
        data.append(Data(repeating: 0, count: 12))
        data.append(addressData)
        // Left-pad amount to 32 bytes
        data.append(amount.leftPadded(to: 32))
        return data
    }
}

extension Data {
    /// Left-pads the data with zero bytes to the given length.
    func leftPadded(to length: Int) -> Data {
        if count >= length { return self }
        return Data(repeating: 0, count: length - count) + self
    }
}

// MARK: - Signing

extension WalletEngine {
    /// Signs an ERC-20 `transfer` call.
    /// - Important: Gas estimation, nonce, and `eth_call` simulation must still be
    ///   performed by the caller using the same helpers used for native sends.
    func signERC20Transfer(
        token: ERC20TokenContract,
        to recipient: String,
        amount: Data,
        accountID: UUID,
        network: BlockchainNetwork,
        nonce: Data,
        gasLimit: Data,
        maxFeePerGas: Data,
        maxPriorityFeePerGas: Data
    ) async throws -> String {
        guard network.chainID == token.chainID else {
            throw WalletError.wrongNetwork
        }

        var mnemonicData = try await vault.loadData(
            id: accountID,
            reason: "Authorize sending \(token.symbol)"
        )
        defer {
            mnemonicData.resetBytes(in: 0..<mnemonicData.count)
        }

        let callData = try ERC20ABI.transferCallData(to: recipient, amount: amount)

        guard let mnemonic = String(data: mnemonicData, encoding: .utf8),
              let wallet = HDWallet(mnemonic: mnemonic, passphrase: ""),
              let privateKey = wallet.getKeyForCoin(coin: .ethereum) else {
            throw WalletError.signingFailed
        }

        var input = EthereumSigningInput()
        input.chainID = Data(Wei.from(network.chainID))
        input.privateKey = privateKey.data

        var transaction = EthereumTransaction()
        transaction.toAddress = token.contractAddress
        transaction.data = callData
        transaction.nonce = nonce
        transaction.gasLimit = gasLimit
        transaction.maxFeePerGas = maxFeePerGas
        transaction.maxInclusionFeePerGas = maxPriorityFeePerGas
        // transaction.gasPrice can be set instead for legacy networks if needed

        input.transaction = transaction

        let output: EthereumSigningOutput = AnySigner.sign(input: input, coin: .ethereum)
        guard output.error == .ok, !output.encoded.isEmpty else {
            throw WalletError.signingFailed
        }

        return output.encoded.vaultHex0x
    }
}