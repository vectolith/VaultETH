import XCTest
@testable import VaultETH

final class WalletEngineTests: XCTestCase {
    private let testMnemonic = "abandon abandon abandon abandon abandon abandon abandon abandon abandon abandon abandon about"

    func testDerivesKnownAddress() {
        XCTAssertEqual(WalletEngine.address(forMnemonic: testMnemonic), "0x9858EfFD232B4033E47d90003D41EC34EcaEda94")
    }

    func testMnemonicNormalizationAndValidation() {
        XCTAssertEqual(WalletEngine.address(forMnemonic: "  ABANDON abandon\nabandon abandon abandon abandon abandon abandon abandon abandon abandon ABOUT "),
                       "0x9858EfFD232B4033E47d90003D41EC34EcaEda94")
        XCTAssertNil(WalletEngine.address(forMnemonic: "abandon abandon abandon"))
        XCTAssertNil(WalletEngine.address(forMnemonic: "abandon abandon abandon abandon abandon abandon abandon abandon abandon abandon abandon abandon"))
    }

    func testRPCEndpointValidation() {
        XCTAssertTrue(EthereumRPC.isSecureEndpoint("https://ethereum-rpc.publicnode.com"))
        XCTAssertTrue(EthereumRPC.isSecureEndpoint("http://localhost:8545"))
        XCTAssertFalse(EthereumRPC.isSecureEndpoint("http://example.com"))
        XCTAssertFalse(EthereumRPC.isSecureEndpoint("ftp://example.com"))
        XCTAssertFalse(EthereumRPC.isSecureEndpoint("not-a-url"))
    }

    func testERC20BalanceOfEncodingAndDecoding() throws {
        let owner = "0xde0B295669a9FD93d5F28D9Ec85E40f4cb697BAe"
        let calldata = try ERC20ABI.balanceOfCallData(ownerAddress: owner)
        XCTAssertEqual(calldata, "0x70a08231" + String(repeating: "0", count: 24) + "de0b295669a9fd93d5f28d9ec85e40f4cb697bae")

        let result = "0x" + String(repeating: "0", count: 48) + "0de0b6b3a7640000"
        XCTAssertEqual(try ERC20ABI.decodeBalance(result), Data(vaultHex: result)!)
        XCTAssertThrowsError(try ERC20ABI.balanceOfCallData(ownerAddress: "0x1234"))
        XCTAssertThrowsError(try ERC20ABI.decodeBalance("0x01"))
    }

    func testParsePaymentURI() {
        let uri1 = WalletEngine.parsePaymentURI("ethereum:0x9858EfFD232B4033E47d90003D41EC34EcaEda94?value=1000000000000000000")
        XCTAssertEqual(uri1.recipient, "0x9858EfFD232B4033E47d90003D41EC34EcaEda94")
        XCTAssertEqual(uri1.amountETH, "1")

        let uri2 = WalletEngine.parsePaymentURI("ethereum:pay-0x9858EfFD232B4033E47d90003D41EC34EcaEda94@1?value=500000000000000000")
        XCTAssertEqual(uri2.recipient, "0x9858EfFD232B4033E47d90003D41EC34EcaEda94")
        XCTAssertEqual(uri2.amountETH, "0.5")

        let uri3 = WalletEngine.parsePaymentURI("ethereum:vitalik.eth?amount=2.5")
        XCTAssertEqual(uri3.recipient, "vitalik.eth")
        XCTAssertEqual(uri3.amountETH, "2.5")

        let uri4 = WalletEngine.parsePaymentURI("ethereum:0x1234?value=1.5e18")
        XCTAssertEqual(uri4.recipient, "0x1234")
        XCTAssertEqual(uri4.amountETH, "1.5")

        let uri5 = WalletEngine.parsePaymentURI("0x9858EfFD232B4033E47d90003D41EC34EcaEda94")
        XCTAssertEqual(uri5.recipient, "0x9858EfFD232B4033E47d90003D41EC34EcaEda94")
        XCTAssertNil(uri5.amountETH)
    }

    func testRecipientValidation() throws {
        let checksummed = "0x9d8A62f656a8d1615C1294fd71e9CFb3E4855A4F"
        XCTAssertEqual(try WalletEngine.validateRecipient(checksummed), checksummed)
        XCTAssertEqual(try WalletEngine.validateRecipient(checksummed.lowercased()), checksummed)
        XCTAssertEqual(try WalletEngine.validateRecipient("  \(checksummed)\n"), checksummed)
        XCTAssertEqual(try WalletEngine.validateRecipient("ethereum:\(checksummed)"), checksummed)
        XCTAssertEqual(try WalletEngine.validateRecipient("ethereum:pay-\(checksummed)@1?value=1e18"), checksummed)

        XCTAssertThrowsError(try WalletEngine.validateRecipient("0x9D8A62f656a8d1615C1294fd71e9CFb3E4855A4F")) {
            XCTAssertEqual($0 as? WalletError, .invalidChecksum)
        }
        XCTAssertThrowsError(try WalletEngine.validateRecipient("0x1234")) { XCTAssertEqual($0 as? WalletError, .invalidAddress) }
        XCTAssertThrowsError(try WalletEngine.validateRecipient("9d8A62f656a8d1615C1294fd71e9CFb3E4855A4F")) { XCTAssertEqual($0 as? WalletError, .invalidAddress) }
        XCTAssertThrowsError(try WalletEngine.validateRecipient("0xZZ8A62f656a8d1615C1294fd71e9CFb3E4855A4F")) { XCTAssertEqual($0 as? WalletError, .invalidAddress) }
        XCTAssertThrowsError(try WalletEngine.validateRecipient("0x0000000000000000000000000000000000000000")) { XCTAssertEqual($0 as? WalletError, .burnAddress) }
    }

    func testSignsKnownEIP1559Transfer() throws {
        let fee = FeeQuote(gasLimit: Data(vaultHex: "5208")!,
                           maxFeePerGas: Data(vaultHex: "06fc23ac00")!,
                           maxPriorityFeePerGas: Data(vaultHex: "77359400")!)
        let transfer = PreparedTransfer(from: "0x9d8A62f656a8d1615C1294fd71e9CFb3E4855A4F",
                                       to: "0x3535353535353535353535353535353535353535",
                                       valueWei: try ETHAmount.wei(from: "1"),
                                       nonce: Data([9]), chainID: Data([1]), fee: fee, recipientIsContract: false)
        let key = Data(vaultHex: "0x4646464646464646464646464646464646464646464646464646464646464646")!
        let raw = try WalletEngine.sign(transfer, privateKey: key)
        XCTAssertTrue(raw.hasPrefix("0x"))
        XCTAssertGreaterThan(raw.count, 100)
    }

    func testMaximumOutlayIncludesOnlySignedValueAndNetworkFee() throws {
        let fee = FeeQuote(gasLimit: Data(vaultHex: "5208")!,
                           maxFeePerGas: Data(vaultHex: "06fc23ac00")!,
                           maxPriorityFeePerGas: Data(vaultHex: "77359400")!)
        let value = try ETHAmount.wei(from: "1")
        let transfer = PreparedTransfer(from: "0x9d8A62f656a8d1615C1294fd71e9CFb3E4855A4F",
                                        to: "0x3535353535353535353535353535353535353535",
                                        valueWei: value,
                                        nonce: Data([9]),
                                        chainID: Data([1]),
                                        fee: fee,
                                        recipientIsContract: false)

        XCTAssertEqual(transfer.maxTotalWei, Wei.add(value, fee.maxFeeWei))
    }

    func testERC20TransferCallDataEncoding() throws {
        let data = try ERC20ABI.transferCallData(to: "0xde0B295669a9FD93d5F28D9Ec85E40f4cb697BAe",
                                                 amount: Data([0x0d, 0xe0, 0xb6, 0xb3, 0xa7, 0x64, 0x00, 0x00]))
        XCTAssertEqual(data.count, 68)
        XCTAssertEqual(data.prefix(4), Data([0xa9, 0x05, 0x9c, 0xbb]))
        XCTAssertEqual(data.subdata(in: 16..<36), Data(vaultHex: "de0b295669a9fd93d5f28d9ec85e40f4cb697bae")!)
        XCTAssertEqual(data.suffix(32), Data(repeating: 0, count: 24) + Data([0x0d, 0xe0, 0xb6, 0xb3, 0xa7, 0x64, 0x00, 0x00]))
        XCTAssertThrowsError(try ERC20ABI.transferCallData(to: "0x1234", amount: Data([1])))
    }

    func testERC20SendsDisabledByDefault() async {
        XCTAssertFalse(ERC20Feature.sendsEnabled)
        let token = ERC20TokenContract(chainID: 1, contractAddress: "0xde0B295669a9FD93d5F28D9Ec85E40f4cb697BAe",
                                       name: "Test", symbol: "TST", decimals: 18)
        do {
            _ = try await WalletEngine().signERC20Transfer(
                token: token, to: "0x9858EfFD232B4033E47d90003D41EC34EcaEda94", amount: Data([1]),
                from: "0x9858EfFD232B4033E47d90003D41EC34EcaEda94", accountID: UUID(), network: .ethereum,
                nonce: Data([0]), gasLimit: Data([0x52, 0x08]), maxFeePerGas: Data([1]), maxPriorityFeePerGas: Data([1]))
            XCTFail("Expected tokenSendsDisabled")
        } catch {
            XCTAssertEqual(error as? WalletError, .tokenSendsDisabled)
        }
    }

    func testERC20WrongChainRejectedWhenEnabled() async {
        let token = ERC20TokenContract(chainID: 137, contractAddress: "0xde0B295669a9FD93d5F28D9Ec85E40f4cb697BAe",
                                       name: "Test", symbol: "TST", decimals: 18)
        do {
            _ = try await WalletEngine().signERC20Transfer(
                token: token, to: "0x9858EfFD232B4033E47d90003D41EC34EcaEda94", amount: Data([1]),
                from: "0x9858EfFD232B4033E47d90003D41EC34EcaEda94", accountID: UUID(), network: .ethereum,
                nonce: Data([0]), gasLimit: Data([0x52, 0x08]), maxFeePerGas: Data([1]), maxPriorityFeePerGas: Data([1]),
                sendsEnabled: true)
            XCTFail("Expected wrongNetwork")
        } catch {
            XCTAssertEqual(error as? WalletError, .wrongNetwork)
        }
    }
}
