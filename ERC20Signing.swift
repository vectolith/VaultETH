import Foundation
import WalletCore

extension WalletEngine {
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

        guard
            let mnemonic = String(data: mnemonicData, encoding: .utf8),
            let wallet = HDWallet(mnemonic: mnemonic, passphrase: ""),
            let privateKey = wallet.getKeyForCoin(coin: .ethereum)
        else {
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

        input.transaction = transaction

        let output: EthereumSigningOutput = AnySigner.sign(input: input, coin: .ethereum)
        guard output.error == .ok, !output.encoded.isEmpty else {
            throw WalletError.signingFailed
        }

        return output.encoded.vaultHex0x
    }
}