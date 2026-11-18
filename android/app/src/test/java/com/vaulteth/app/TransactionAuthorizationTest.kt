package com.vaulteth.app

import com.vaulteth.app.core.BiometricTransactionAuthorizer
import com.vaulteth.app.core.NativeTransferPlan
import java.math.BigInteger
import java.security.KeyPairGenerator
import java.security.Signature
import java.security.spec.ECGenParameterSpec
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

class TransactionAuthorizationTest {

    @Test
    fun transactionPlanCalculatesMaximumFeeAndTotalDebit() {
        val plan = plan(
            valueWei = BigInteger("100000000000000000"),
            gasLimit = BigInteger("25200"),
            maxFeePerGasWei = BigInteger("30000000000")
        )

        assertEquals(BigInteger("756000000000000"), plan.estimatedFeeWei())
        assertEquals(
            BigInteger("100756000000000000"),
            plan.totalDebitWei()
        )
    }

    @Test
    fun transactionPlanUsesLegacyGasPriceWhenPresent() {
        val plan = plan(
            valueWei = BigInteger("500"),
            gasLimit = BigInteger("21000"),
            gasPriceWei = BigInteger("7"),
            maxFeePerGasWei = null,
            maxPriorityFeePerGasWei = null
        )

        assertEquals(BigInteger("147000"), plan.estimatedFeeWei())
        assertEquals(BigInteger("147500"), plan.totalDebitWei())
    }

    @Test
    fun authorizationPayloadChangesWhenAnyCriticalTransactionFieldChanges() {
        val original = plan()
        val originalPayload = original.authorizationPayload()

        val changedRecipient = original.copy(toAddress = "0x0000000000000000000000000000000000000003")
        val changedAmount = original.copy(valueWei = BigInteger("200"))
        val changedChain = original.copy(chainId = 1L)
        val changedFee = original.copy(maxFeePerGasWei = BigInteger("31"))
        val changedNonce = original.copy(transactionNonce = BigInteger("2"))

        assertFalse(originalPayload.contentEquals(changedRecipient.authorizationPayload()))
        assertFalse(originalPayload.contentEquals(changedAmount.authorizationPayload()))
        assertFalse(originalPayload.contentEquals(changedChain.authorizationPayload()))
        assertFalse(originalPayload.contentEquals(changedFee.authorizationPayload()))
        assertFalse(originalPayload.contentEquals(changedNonce.authorizationPayload()))
    }

    @Test
    fun mnemonicAndAddressChallengesAreBoundToWalletAndNonce() {
        val mnemonicChallenge = BiometricTransactionAuthorizer.mnemonicViewChallenge("wallet-a", "nonce-1")
        assertFalse(mnemonicChallenge.contentEquals(BiometricTransactionAuthorizer.mnemonicViewChallenge("wallet-b", "nonce-1")))
        assertFalse(mnemonicChallenge.contentEquals(BiometricTransactionAuthorizer.mnemonicViewChallenge("wallet-a", "nonce-2")))

        val addressChallenge = BiometricTransactionAuthorizer.crossChainAddressDerivationChallenge("wallet-a", "nonce-1")
        assertFalse(addressChallenge.contentEquals(mnemonicChallenge))
        assertFalse(addressChallenge.contentEquals(BiometricTransactionAuthorizer.crossChainAddressDerivationChallenge("wallet-a", "nonce-2")))
    }

    @Test
    fun biometricSignatureProofVerifiesOnlyForExactChallenge() {
        val keyPairGenerator = KeyPairGenerator.getInstance("EC")
        keyPairGenerator.initialize(ECGenParameterSpec("secp256r1"))
        val keyPair = keyPairGenerator.generateKeyPair()
        val challenge = plan().authorizationPayload()
        val signer = Signature.getInstance("SHA256withECDSA").apply {
            initSign(keyPair.private)
            update(challenge)
        }
        val proof = signer.sign()

        assertTrue(
            BiometricTransactionAuthorizer.verifyWithPublicKey(
                keyPair.public,
                challenge,
                proof
            )
        )
        assertFalse(
            BiometricTransactionAuthorizer.verifyWithPublicKey(
                keyPair.public,
                "different-transaction".toByteArray(),
                proof
            )
        )
    }

    private fun plan(
        valueWei: BigInteger = BigInteger("100"),
        gasLimit: BigInteger = BigInteger("21000"),
        gasPriceWei: BigInteger? = null,
        maxPriorityFeePerGasWei: BigInteger? = BigInteger("2"),
        maxFeePerGasWei: BigInteger? = BigInteger("10")
    ) = NativeTransferPlan(
        walletId = "wallet-1",
        networkId = "base",
        chainId = 8453L,
        fromAddress = "0x0000000000000000000000000000000000000001",
        toAddress = "0x0000000000000000000000000000000000000002",
        valueWei = valueWei,
        transactionNonce = BigInteger.ONE,
        gasLimit = gasLimit,
        gasPriceWei = gasPriceWei,
        maxPriorityFeePerGasWei = maxPriorityFeePerGasWei,
        maxFeePerGasWei = maxFeePerGasWei,
        authorizationNonce = "0123456789abcdef",
        createdAtEpochMillis = 1_000L,
        expiresAtEpochMillis = 121_000L
    )
}
