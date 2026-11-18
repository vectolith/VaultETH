package com.vaulteth.app

import com.vaulteth.app.core.WalletEngine
import org.junit.Assert.*
import org.junit.Test
import java.math.BigInteger

class WalletEngineTest {

    @Test
    fun testMnemonicGenerationAndValidation() {
        val mnemonic = WalletEngine.generateMnemonic()
        assertEquals(12, mnemonic.size)
        assertTrue(WalletEngine.isValidMnemonic(mnemonic))
        assertFalse(WalletEngine.isValidMnemonic(List(12) { "abandon" }))
    }

    @Test
    fun testBip39ChecksumValidationAcrossAllEntropySizes() {
        val validFinalWords = mapOf(
            12 to "about",
            15 to "address",
            18 to "agent",
            21 to "admit",
            24 to "art"
        )

        validFinalWords.forEach { (wordCount, finalWord) ->
            val validPhrase = List(wordCount - 1) { "abandon" } + finalWord
            val invalidChecksumPhrase = List(wordCount - 1) { "abandon" } + "abandon"

            assertTrue("Expected $wordCount-word BIP-39 vector to pass", WalletEngine.isValidMnemonic(validPhrase))
            assertFalse("Expected altered $wordCount-word checksum to fail", WalletEngine.isValidMnemonic(invalidChecksumPhrase))
        }
    }

    @Test
    fun testBip39SeedPublishedVectorWithNfkdPassphrase() {
        val words = listOf(
            "abandon", "abandon", "abandon", "abandon",
            "abandon", "abandon", "abandon", "abandon",
            "abandon", "abandon", "abandon", "about"
        )
        val seed = WalletEngine.mnemonicToSeed(words, "TREZOR")
        val actual = seed.joinToString("") { "%02x".format(it) }
        assertEquals(
            "c55257c360c07c72029aebc1b53c05ed0362ada38ead3e3e9efa3708e53495531f09a6987599d18264c1e1c92f2cf141630c7a3c4ab7c81b2f001698e7463b04",
            actual
        )
        seed.fill(0)
    }

    @Test
    fun testAddressDerivation() {
        val testWords = listOf(
            "abandon", "abandon", "abandon", "abandon",
            "abandon", "abandon", "abandon", "abandon",
            "abandon", "abandon", "abandon", "about"
        )
        val seed = WalletEngine.mnemonicToSeed(testWords)
        assertNotNull(seed)
        assertEquals(64, seed.size)

        val evm = WalletEngine.deriveEVMAddress(seed)
        assertTrue(evm.second.startsWith("0x"))
        assertEquals(42, evm.second.length)
        assertTrue(WalletEngine.isValidAddress(evm.second))

        val solana = WalletEngine.deriveSolanaAddress(seed)
        assertEquals("HAgk14JpMQLgt6rVgv7cBQFJWFto5Dqxi472uT3DKpqk", solana)

        val btc = WalletEngine.deriveBitcoinAddress(seed)
        assertEquals("bc1qcr8te4kr609gcawutmrza0j4xv80jy8z306fyu", btc)
    }

    @Test
    fun testSlip0010Ed25519PublishedVector() {
        val seed = WalletEngine.hexToBytesSafe("000102030405060708090a0b0c0d0e0f")
        val publicKey = WalletEngine.deriveEd25519PublicKey(
            seed,
            intArrayOf(0x80000000.toInt())
        )
        val actual = publicKey.joinToString("") { "%02x".format(it) }
        assertEquals(
            "8c8a13df77a28f3445213a0f432fde644acaa215fc72dcdf300d5efaa85d350c",
            actual
        )
    }

    @Test
    fun testPaymentURIParsing() {
        val uriStr = "ethereum:0xde0b295669a9fd93d5f28d9ec85e40f4cb697bae?value=1000000000000000000"
        val parsed = WalletEngine.parsePaymentURI(uriStr)
        assertNotNull(parsed)
        assertEquals("0xde0b295669a9fd93d5f28d9ec85e40f4cb697bae", parsed?.recipient)
        assertEquals("1", parsed?.amountEth)
        assertEquals(BigInteger("1000000000000000000"), parsed?.valueWei)
    }

    @Test
    fun testWeiConversion() {
        val oneEthInWei = WalletEngine.ethToWei("1.5")
        assertEquals(BigInteger("1500000000000000000"), oneEthInWei)
        val backToEth = WalletEngine.weiToEth(BigInteger("1500000000000000000"))
        assertEquals("1.5", backToEth)
    }

    @Test
    fun testERC20BalanceOfEncodingAndDecoding() {
        val owner = "0xde0B295669a9FD93d5F28D9Ec85E40f4cb697BAe"
        val calldata = com.vaulteth.app.core.ERC20ABI.balanceOfCallData(owner)
        assertEquals("0x70a08231" + "0".repeat(24) + "de0b295669a9fd93d5f28d9ec85e40f4cb697bae", calldata)

        val result = "0x" + "0".repeat(48) + "0de0b6b3a7640000"
        assertEquals(BigInteger("1000000000000000000"), com.vaulteth.app.core.ERC20ABI.decodeBalance(result))
        assertThrows(IllegalArgumentException::class.java) {
            com.vaulteth.app.core.ERC20ABI.balanceOfCallData("0x1234")
        }
        assertThrows(IllegalArgumentException::class.java) {
            com.vaulteth.app.core.ERC20ABI.decodeBalance("0x01")
        }
    }

    @Test
    fun testENSUtilsAndWalletAccountWithENS() {
        // Normalization
        assertEquals("vitalik.eth", com.vaulteth.app.core.ENSUtils.normalizeENSName("vitalik"))
        assertEquals("vitalik.eth", com.vaulteth.app.core.ENSUtils.normalizeENSName("@vitalik.eth"))
        assertEquals("vitalik.eth", com.vaulteth.app.core.ENSUtils.normalizeENSName("VITALIK.ETH"))
        assertEquals("sat.eth", com.vaulteth.app.core.ENSUtils.normalizeENSName("  sat  "))

        // Annual Cost
        assertEquals(0.18, com.vaulteth.app.core.ENSUtils.estimateAnnualCost("abc.eth"), 0.0001)
        assertEquals(0.045, com.vaulteth.app.core.ENSUtils.estimateAnnualCost("abcd.eth"), 0.0001)
        assertEquals(0.0016, com.vaulteth.app.core.ENSUtils.estimateAnnualCost("vitalik.eth"), 0.0001)
        assertEquals(0.0, com.vaulteth.app.core.ENSUtils.estimateAnnualCost("ab.eth"), 0.0001)

        // Registration URL
        assertEquals("https://app.ens.domains/vitalik.eth", com.vaulteth.app.core.ENSUtils.registrationUrl("vitalik"))

        // VaultWallet model with ENS
        val wallet = com.vaulteth.app.core.VaultWallet(
            name = "Test Vault",
            address = "0xd8dA6BF26964aF9D7eEd9e03E53415D37aA96045",
            importedEnsName = "vitalik.eth"
        )
        assertEquals("vitalik.eth", wallet.importedEnsName)
    }
}
