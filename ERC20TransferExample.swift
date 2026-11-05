import Foundation

// Example of how to call the signing method from your existing send flow.
// Delete this file once you have wired it into the real UI.

enum ERC20TransferExample {
    static func example(
        engine: WalletEngine,
        token: ERC20TokenContract,
        recipient: String,
        amount: Data,
        from: String,
        accountID: UUID,
        network: BlockchainNetwork,
        nonce: Data,
        gasLimit: Data,
        maxFeePerGas: Data,
        maxPriorityFeePerGas: Data
    ) async throws -> String {
        try await engine.signERC20Transfer(
            token: token,
            to: recipient,
            amount: amount,
            from: from,
            accountID: accountID,
            network: network,
            nonce: nonce,
            gasLimit: gasLimit,
            maxFeePerGas: maxFeePerGas,
            maxPriorityFeePerGas: maxPriorityFeePerGas
        )
    }
}