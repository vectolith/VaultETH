package com.vaulteth.app.core

import android.os.Build
import android.security.keystore.KeyGenParameterSpec
import android.security.keystore.KeyProperties
import android.security.keystore.KeyPermanentlyInvalidatedException
import java.security.InvalidAlgorithmParameterException
import java.security.KeyPair
import java.security.KeyPairGenerator
import java.security.KeyStore
import java.security.PrivateKey
import java.security.Signature
import java.security.UnrecoverableKeyException
import java.security.spec.ECGenParameterSpec
import java.security.PublicKey

/**
 * Per-transaction authorization backed by an Android Keystore EC key that requires
 * a fresh strong-biometric authentication for every signature operation.
 */
object BiometricTransactionAuthorizer {
    private const val KEY_ALIAS = "vaulteth.transaction.authorization.v1"
    private const val ANDROID_KEYSTORE = "AndroidKeyStore"

    @Synchronized
    fun prepareSignature(): Signature {
        val keyPair = loadOrCreateKeyPair()
        return Signature.getInstance("SHA256withECDSA").apply {
            initSign(keyPair.private)
        }
    }

    fun mnemonicViewChallenge(walletId: String, nonce: String): ByteArray {
        require(walletId.isNotBlank() && nonce.isNotBlank())
        return "vaulteth:mnemonic-view:v1:$walletId:$nonce".toByteArray(Charsets.UTF_8)
    }

    fun crossChainAddressDerivationChallenge(walletId: String, nonce: String): ByteArray {
        require(walletId.isNotBlank() && nonce.isNotBlank())
        return "vaulteth:derive-receive-addresses:v1:$walletId:$nonce".toByteArray(Charsets.UTF_8)
    }

    fun verify(challenge: ByteArray, proof: ByteArray): Boolean {
        val publicKey = loadPublicKey() ?: return false
        return verifyWithPublicKey(publicKey, challenge, proof)
    }

    internal fun verifyWithPublicKey(
        publicKey: PublicKey,
        challenge: ByteArray,
        proof: ByteArray
    ): Boolean {
        return try {
            Signature.getInstance("SHA256withECDSA").run {
                initVerify(publicKey)
                update(challenge)
                verify(proof)
            }
        } catch (_: Exception) {
            false
        }
    }

    private fun loadOrCreateKeyPair(): KeyPair {
        val keyStore = KeyStore.getInstance(ANDROID_KEYSTORE).apply { load(null) }
        if (keyStore.containsAlias(KEY_ALIAS)) {
            try {
                val privateKey = keyStore.getKey(KEY_ALIAS, null) as? PrivateKey
                val certificate = keyStore.getCertificate(KEY_ALIAS)
                if (privateKey != null && certificate != null) {
                    return KeyPair(certificate.publicKey, privateKey)
                }
                keyStore.deleteEntry(KEY_ALIAS)
            } catch (_: KeyPermanentlyInvalidatedException) {
                keyStore.deleteEntry(KEY_ALIAS)
            } catch (_: UnrecoverableKeyException) {
                keyStore.deleteEntry(KEY_ALIAS)
            }
        }
        return generateKeyPair()
    }

    private fun loadPublicKey(): PublicKey? {
        val keyStore = KeyStore.getInstance(ANDROID_KEYSTORE).apply { load(null) }
        return keyStore.getCertificate(KEY_ALIAS)?.publicKey
    }

    private fun generateKeyPair(): KeyPair {
        val generator = KeyPairGenerator.getInstance(
            KeyProperties.KEY_ALGORITHM_EC,
            ANDROID_KEYSTORE
        )
        val builder = KeyGenParameterSpec.Builder(
            KEY_ALIAS,
            KeyProperties.PURPOSE_SIGN or KeyProperties.PURPOSE_VERIFY
        )
            .setAlgorithmParameterSpec(ECGenParameterSpec("secp256r1"))
            .setDigests(KeyProperties.DIGEST_SHA256)
            .setUserAuthenticationRequired(true)
            .setInvalidatedByBiometricEnrollment(true)

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            builder.setUserAuthenticationParameters(
                0,
                KeyProperties.AUTH_BIOMETRIC_STRONG
            )
        } else {
            builder.setUserAuthenticationValidityDurationSeconds(-1)
        }

        try {
            generator.initialize(builder.build())
        } catch (error: InvalidAlgorithmParameterException) {
            throw IllegalStateException(
                "This device cannot create a biometric-bound transaction key",
                error
            )
        }
        return generator.generateKeyPair()
    }
}
