package com.vaulteth.app.core

import org.bouncycastle.crypto.digests.KeccakDigest
import org.bouncycastle.crypto.digests.RIPEMD160Digest
import org.bouncycastle.crypto.digests.SHA256Digest
import org.bouncycastle.crypto.digests.SHA512Digest
import org.bouncycastle.crypto.macs.HMac
import org.bouncycastle.crypto.params.ECDomainParameters
import org.bouncycastle.crypto.params.ECPrivateKeyParameters
import org.bouncycastle.crypto.params.Ed25519PrivateKeyParameters
import org.bouncycastle.crypto.params.KeyParameter
import org.bouncycastle.crypto.signers.ECDSASigner
import org.bouncycastle.crypto.signers.HMacDSAKCalculator
import org.bouncycastle.jce.ECNamedCurveTable
import java.io.ByteArrayOutputStream
import java.math.BigDecimal
import java.math.BigInteger
import java.nio.ByteBuffer
import java.nio.charset.StandardCharsets
import java.security.SecureRandom
import java.security.MessageDigest
import java.text.Normalizer
import java.util.Locale

object WalletEngine {

    // BIP-39 English word list (the complete 2,048-word list).
    private val standardWords by lazy { Bip39EnglishWordList.words }
    private val wordIndexes by lazy {
        standardWords.withIndex().associate { it.value to it.index }
    }

    fun generateMnemonic(): List<String> {
        val entropy = ByteArray(16) // 128 bits = 12 words
        SecureRandom().nextBytes(entropy)
        return try {
            entropyToMnemonic(entropy)
        } finally {
            entropy.fill(0)
        }
    }

    fun isValidMnemonic(words: List<String>): Boolean {
        if (words.size !in listOf(12, 15, 18, 21, 24)) return false
        val normalized = words.map {
            Normalizer.normalize(it.trim().lowercase(Locale.ROOT), Normalizer.Form.NFKD)
        }
        val indices = normalized.map { wordIndexes[it] ?: return false }
        val totalBits = indices.size * 11
        val checksumBits = indices.size / 3
        val entropyBits = totalBits - checksumBits
        val entropy = ByteArray(entropyBits / 8)

        fun mnemonicBit(position: Int): Int {
            val wordIndex = position / 11
            val bitInWord = position % 11
            return (indices[wordIndex] ushr (10 - bitInWord)) and 1
        }

        for (position in 0 until entropyBits) {
            if (mnemonicBit(position) == 1) {
                val byteIndex = position / 8
                val bitIndex = 7 - (position % 8)
                entropy[byteIndex] = (entropy[byteIndex].toInt() or (1 shl bitIndex)).toByte()
            }
        }

        val checksum = MessageDigest.getInstance("SHA-256").digest(entropy)
        entropy.fill(0)
        for (bit in 0 until checksumBits) {
            val expected = (checksum[bit / 8].toInt() ushr (7 - (bit % 8))) and 1
            if (mnemonicBit(entropyBits + bit) != expected) {
                checksum.fill(0)
                return false
            }
        }
        checksum.fill(0)
        return true
    }

    fun mnemonicToSeed(words: List<String>, passphrase: String = ""): ByteArray {
        val mnemonicStr = Normalizer.normalize(
            words.joinToString(" ") { it.trim().lowercase(Locale.ROOT) },
            Normalizer.Form.NFKD
        )
        val normalizedPassphrase = Normalizer.normalize(passphrase, Normalizer.Form.NFKD)
        val salt = "mnemonic$normalizedPassphrase".toByteArray(StandardCharsets.UTF_8)
        val password = mnemonicStr.toByteArray(StandardCharsets.UTF_8)

        val mac = HMac(SHA512Digest())
        mac.init(KeyParameter(password))

        // PBKDF2 with HMAC-SHA512, 2048 iterations, 64-byte key
        val result = ByteArray(64)
        val u = ByteArray(64)
        val uTemp = ByteArray(64)
        val saltBlock = ByteArray(salt.size + 4)
        System.arraycopy(salt, 0, saltBlock, 0, salt.size)
        saltBlock[saltBlock.size - 1] = 1

        try {
            mac.update(saltBlock, 0, saltBlock.size)
            mac.doFinal(u, 0)
            System.arraycopy(u, 0, result, 0, 64)

            for (iter in 1 until 2048) {
                mac.update(u, 0, u.size)
                mac.doFinal(uTemp, 0)
                System.arraycopy(uTemp, 0, u, 0, 64)
                for (j in 0 until 64) {
                    result[j] = (result[j].toInt() xor u[j].toInt()).toByte()
                }
            }
            return result
        } finally {
            password.fill(0)
            salt.fill(0)
            saltBlock.fill(0)
            u.fill(0)
            uTemp.fill(0)
        }
    }

    // Derive Master Key & EVM Key (m/44'/60'/0'/0/0)
    fun deriveEVMAddress(seed: ByteArray): Pair<ByteArray, String> {
        // m/44'/60'/0'/0/0
        val hardened = 0x80000000.toInt()
        val path = intArrayOf(44 or hardened, 60 or hardened, hardened, 0, 0)
        var node = deriveMasterKey(seed)
        for (index in path) {
            val child = deriveChildKey(node.first, node.second, index)
            node.first.fill(0)
            node.second.fill(0)
            node = child
        }

        val privateKey = node.first
        val address = privateKeyToAddress(privateKey)
        node.second.fill(0)
        return Pair(privateKey, address)
    }

    /**
     * Solana account derivation using SLIP-0010 Ed25519 at m/44'/501'/0'/0'.
     * Ed25519 child derivation is hardened-only; the returned address is the
     * Base58 encoding of the raw 32-byte Ed25519 public key.
     */
    fun deriveSolanaAddress(seed: ByteArray): String {
        val hardened = 0x80000000.toInt()
        val publicKey = deriveEd25519PublicKey(
            seed,
            intArrayOf(44 or hardened, 501 or hardened, hardened, hardened)
        )
        return Base58.encode(publicKey)
    }

    /**
     * Derive a SLIP-0010 Ed25519 public key for a hardened-only child path.
     * Exposed internally so the published SLIP-0010 vectors can test the
     * implementation independently of the Solana path constants.
     */
    internal fun deriveEd25519PublicKey(seed: ByteArray, path: IntArray): ByteArray {
        val hmac = HMac(SHA512Digest())
        hmac.init(KeyParameter("ed25519 seed".toByteArray(StandardCharsets.US_ASCII)))
        val master = ByteArray(64)
        hmac.update(seed, 0, seed.size)
        hmac.doFinal(master, 0)

        var privateKeyBytes = master.copyOfRange(0, 32)
        var chainCode = master.copyOfRange(32, 64)
        master.fill(0)

        try {
            for (index in path) {
                require(index < 0) { "SLIP-0010 Ed25519 requires hardened child indices" }
                val data = ByteArray(37)
                data[0] = 0
                System.arraycopy(privateKeyBytes, 0, data, 1, privateKeyBytes.size)
                ByteBuffer.wrap(data, 33, 4).putInt(index)

                val child = ByteArray(64)
                hmac.init(KeyParameter(chainCode))
                hmac.update(data, 0, data.size)
                hmac.doFinal(child, 0)
                data.fill(0)

                privateKeyBytes.fill(0)
                chainCode.fill(0)
                privateKeyBytes = child.copyOfRange(0, 32)
                chainCode = child.copyOfRange(32, 64)
                child.fill(0)
            }

            return Ed25519PrivateKeyParameters(privateKeyBytes, 0)
                .generatePublicKey().encoded
        } finally {
            privateKeyBytes.fill(0)
            chainCode.fill(0)
        }
    }

    /**
     * Native SegWit P2WPKH address at BIP-84 path m/84'/0'/0'/0/0.
     */
    fun deriveBitcoinAddress(seed: ByteArray): String {
        val hardened = 0x80000000.toInt()
        val path = intArrayOf(84 or hardened, hardened, hardened, 0, 0)
        var node = deriveMasterKey(seed)
        for (index in path) {
            val child = deriveChildKey(node.first, node.second, index)
            node.first.fill(0)
            node.second.fill(0)
            node = child
        }

        try {
            val curve = ECNamedCurveTable.getParameterSpec("secp256k1")
            val publicKey = curve.g.multiply(BigInteger(1, node.first))
                .normalize().getEncoded(true)

            val sha = SHA256Digest()
            val publicKeyHash = ByteArray(32)
            sha.update(publicKey, 0, publicKey.size)
            sha.doFinal(publicKeyHash, 0)

            val ripemd = RIPEMD160Digest()
            ripemd.update(publicKeyHash, 0, publicKeyHash.size)
            val hash160 = ByteArray(20)
            ripemd.doFinal(hash160, 0)
            publicKeyHash.fill(0)
            return Bech32.encode("bc", 0, hash160)
        } finally {
            node.first.fill(0)
            node.second.fill(0)
        }
    }

    fun privateKeyToAddress(privateKey: ByteArray): String {
        val ecSpec = ECNamedCurveTable.getParameterSpec("secp256k1")
        val q = ecSpec.g.multiply(BigInteger(1, privateKey)).normalize()
        val x = q.affineXCoord.encoded
        val y = q.affineYCoord.encoded

        val pubKey = ByteArray(64)
        System.arraycopy(x, 0, pubKey, 0, 32)
        System.arraycopy(y, 0, pubKey, 32, 32)

        val hash = keccak256(pubKey)
        val rawAddress = ByteArray(20)
        System.arraycopy(hash, 12, rawAddress, 0, 20)

        return toChecksumAddress(rawAddress)
    }

    fun toChecksumAddress(rawAddress: ByteArray): String {
        val hex = rawAddress.joinToString("") { "%02x".format(it) }
        val hash = keccak256(hex.toByteArray(StandardCharsets.US_ASCII))
        val hashHex = hash.joinToString("") { "%02x".format(it) }

        val sb = StringBuilder("0x")
        for (i in hex.indices) {
            val c = hex[i]
            if (c in '0'..'9') {
                sb.append(c)
            } else {
                val nibble = Character.digit(hashHex[i], 16)
                if (nibble >= 8) sb.append(c.uppercaseChar()) else sb.append(c)
            }
        }
        return sb.toString()
    }

    fun keccak256(input: ByteArray): ByteArray {
        val digest = KeccakDigest(256)
        digest.update(input, 0, input.size)
        val out = ByteArray(32)
        digest.doFinal(out, 0)
        return out
    }

    // EIP-1559 Transaction Signing
    fun signEIP1559(
        chainId: Long,
        nonce: BigInteger,
        maxPriorityFeePerGas: BigInteger,
        maxFeePerGas: BigInteger,
        gasLimit: BigInteger,
        to: String,
        value: BigInteger,
        data: ByteArray,
        privateKey: ByteArray
    ): String {
        val cleanTo = to.removePrefix("0x").removePrefix("0X")
        val toBytes = hexToBytes(cleanTo)

        // RLP: [chainId, nonce, maxPriorityFee, maxFee, gasLimit, to, value, data, accessList=[]]
        val payloadFields = listOf(
            RLP.encode(BigInteger.valueOf(chainId)),
            RLP.encode(nonce),
            RLP.encode(maxPriorityFeePerGas),
            RLP.encode(maxFeePerGas),
            RLP.encode(gasLimit),
            RLP.encode(toBytes),
            RLP.encode(value),
            RLP.encode(data),
            RLP.encodeList(emptyList()) // empty accessList
        )
        val rlpPayload = RLP.encodeList(payloadFields)

        // Prepend type 0x02 for EIP-1559
        val signData = ByteArray(1 + rlpPayload.size)
        signData[0] = 0x02
        System.arraycopy(rlpPayload, 0, signData, 1, rlpPayload.size)

        val txHash = keccak256(signData)
        val sig = signSecp256k1(txHash, privateKey)

        // Final payload: 0x02 || RLP([chainId, nonce, maxPriority, maxFee, gasLimit, to, value, data, accessList, yParity, r, s])
        val signedFields = payloadFields + listOf(
            RLP.encode(BigInteger.valueOf(sig.recId.toLong())),
            RLP.encode(sig.r),
            RLP.encode(sig.s)
        )
        val signedRlp = RLP.encodeList(signedFields)
        val result = ByteArray(1 + signedRlp.size)
        result[0] = 0x02
        System.arraycopy(signedRlp, 0, result, 1, signedRlp.size)

        return "0x" + result.joinToString("") { "%02x".format(it) }
    }

    // Legacy Transaction Signing (EIP-155)
    fun signLegacy(
        chainId: Long,
        nonce: BigInteger,
        gasPrice: BigInteger,
        gasLimit: BigInteger,
        to: String,
        value: BigInteger,
        data: ByteArray,
        privateKey: ByteArray
    ): String {
        val cleanTo = to.removePrefix("0x").removePrefix("0X")
        val toBytes = hexToBytes(cleanTo)

        val fieldsToHash = listOf(
            RLP.encode(nonce),
            RLP.encode(gasPrice),
            RLP.encode(gasLimit),
            RLP.encode(toBytes),
            RLP.encode(value),
            RLP.encode(data),
            RLP.encode(BigInteger.valueOf(chainId)),
            RLP.encode(BigInteger.ZERO),
            RLP.encode(BigInteger.ZERO)
        )
        val txHash = keccak256(RLP.encodeList(fieldsToHash))
        val sig = signSecp256k1(txHash, privateKey)

        val v = BigInteger.valueOf(chainId * 2 + 35 + sig.recId)
        val signedFields = listOf(
            RLP.encode(nonce),
            RLP.encode(gasPrice),
            RLP.encode(gasLimit),
            RLP.encode(toBytes),
            RLP.encode(value),
            RLP.encode(data),
            RLP.encode(v),
            RLP.encode(sig.r),
            RLP.encode(sig.s)
        )
        val signedRlp = RLP.encodeList(signedFields)
        return "0x" + signedRlp.joinToString("") { "%02x".format(it) }
    }

    data class ECDSASignature(val r: BigInteger, val s: BigInteger, val recId: Int)

    private fun signSecp256k1(hash: ByteArray, privateKey: ByteArray): ECDSASignature {
        val ecSpec = ECNamedCurveTable.getParameterSpec("secp256k1")
        val domain = ECDomainParameters(ecSpec.curve, ecSpec.g, ecSpec.n, ecSpec.h)
        val keyParams = ECPrivateKeyParameters(BigInteger(1, privateKey), domain)

        val signer = ECDSASigner(HMacDSAKCalculator(SHA256Digest()))
        signer.init(true, keyParams)
        val components = signer.generateSignature(hash)
        var r = components[0]
        var s = components[1]

        val halfCurveOrder = ecSpec.n.shiftRight(1)
        var recId = 0
        if (s > halfCurveOrder) {
            s = ecSpec.n.subtract(s)
            recId = 1
        }
        return ECDSASignature(r, s, recId)
    }

    private fun deriveMasterKey(seed: ByteArray): Pair<ByteArray, ByteArray> {
        val hmac = HMac(SHA512Digest())
        hmac.init(KeyParameter("Bitcoin seed".toByteArray(StandardCharsets.US_ASCII)))
        hmac.update(seed, 0, seed.size)
        val out = ByteArray(64)
        hmac.doFinal(out, 0)
        val key = out.copyOfRange(0, 32)
        val chainCode = out.copyOfRange(32, 64)
        out.fill(0)

        val curve = ECNamedCurveTable.getParameterSpec("secp256k1")
        val scalar = BigInteger(1, key)
        if (scalar.signum() == 0 || scalar >= curve.n) {
            key.fill(0)
            chainCode.fill(0)
            throw IllegalStateException("Invalid BIP-32 master key")
        }
        return Pair(key, chainCode)
    }

    private fun deriveChildKey(parentKey: ByteArray, parentChainCode: ByteArray, index: Int): Pair<ByteArray, ByteArray> {
        val hmac = HMac(SHA512Digest())
        hmac.init(KeyParameter(parentChainCode))

        val isHardened = (index and 0x80000000.toInt()) != 0
        val data = ByteArray(37)
        if (isHardened) {
            data[0] = 0
            System.arraycopy(parentKey, 0, data, 1, 32)
        } else {
            val ecSpec = ECNamedCurveTable.getParameterSpec("secp256k1")
            val q = ecSpec.g.multiply(BigInteger(1, parentKey)).normalize()
            val pub = q.getEncoded(true)
            System.arraycopy(pub, 0, data, 0, 33)
        }
        ByteBuffer.wrap(data, 33, 4).putInt(index)

        hmac.update(data, 0, data.size)
        val out = ByteArray(64)
        hmac.doFinal(out, 0)
        data.fill(0)

        val ecSpec = ECNamedCurveTable.getParameterSpec("secp256k1")
        val ilBytes = out.copyOfRange(0, 32)
        val childChainCode = out.copyOfRange(32, 64)
        out.fill(0)
        val il = BigInteger(1, ilBytes)
        ilBytes.fill(0)
        val parent = BigInteger(1, parentKey)
        if (il >= ecSpec.n) {
            childChainCode.fill(0)
            throw IllegalStateException("Invalid BIP-32 child derivation")
        }

        val childScalar = il.add(parent).mod(ecSpec.n)
        if (childScalar.signum() == 0) {
            childChainCode.fill(0)
            throw IllegalStateException("Invalid BIP-32 child scalar")
        }
        val childBytes = childScalar.toByteArray()
        val normalizedChildKey = ByteArray(32)
        val srcPos = if (childBytes.size > 32) childBytes.size - 32 else 0
        val destPos = if (childBytes.size < 32) 32 - childBytes.size else 0
        val length = minOf(32, childBytes.size)
        System.arraycopy(childBytes, srcPos, normalizedChildKey, destPos, length)
        childBytes.fill(0)

        return Pair(normalizedChildKey, childChainCode)
    }

    fun parsePaymentURI(uri: String): PaymentURI? {
        val trimmed = uri.trim()
        val raw = if (trimmed.startsWith("ethereum:", ignoreCase = true)) {
            trimmed.substring(9)
        } else if (trimmed.startsWith("pay-", ignoreCase = true)) {
            trimmed.substring(4)
        } else {
            trimmed
        }

        val parts = raw.split("?", limit = 2)
        var addressPart = parts[0]
        var chainId: Long? = null

        if (addressPart.contains("@")) {
            val atParts = addressPart.split("@", limit = 2)
            addressPart = atParts[0]
            chainId = atParts[1].toLongOrNull()
        }

        if (!isValidAddress(addressPart)) return null

        var amountEth: String? = null
        var valueWei: BigInteger? = null

        if (parts.size > 1) {
            val queryParams = parts[1].split("&")
            for (param in queryParams) {
                val kv = param.split("=", limit = 2)
                if (kv.size == 2) {
                    val key = kv[0].lowercase(Locale.ROOT)
                    val value = kv[1]
                    if (key == "value") {
                        valueWei = parseWeiValue(value)
                        if (valueWei != null) {
                            amountEth = weiToEth(valueWei)
                        }
                    } else if (key == "amount") {
                        amountEth = value
                        valueWei = ethToWei(value)
                    }
                }
            }
        }
        return PaymentURI(addressPart, amountEth, valueWei, chainId)
    }

    fun isValidAddress(address: String): Boolean {
        if (!address.startsWith("0x", ignoreCase = true)) return false
        if (address.length != 42) return false
        return address.substring(2).all { it in '0'..'9' || it in 'a'..'f' || it in 'A'..'F' }
    }

    fun ethToWei(eth: String): BigInteger? {
        return try {
            val bd = BigDecimal(eth.trim())
            bd.multiply(BigDecimal.TEN.pow(18)).toBigInteger()
        } catch (_: Exception) {
            null
        }
    }

    fun weiToEth(wei: BigInteger): String {
        val bd = BigDecimal(wei).divide(BigDecimal.TEN.pow(18), 6, java.math.RoundingMode.HALF_UP)
        return bd.stripTrailingZeros().toPlainString()
    }

    private fun parseWeiValue(raw: String): BigInteger? {
        return try {
            if (raw.contains("e", ignoreCase = true)) {
                BigDecimal(raw).toBigInteger()
            } else {
                BigInteger(raw)
            }
        } catch (_: Exception) {
            null
        }
    }

    private fun entropyToMnemonic(entropy: ByteArray): List<String> {
        val sha = SHA256Digest()
        sha.update(entropy, 0, entropy.size)
        val hash = ByteArray(32)
        sha.doFinal(hash, 0)

        val totalBits = entropy.size * 8 + entropy.size * 8 / 32
        val bitBuffer = BooleanArray(totalBits)

        var idx = 0
        for (b in entropy) {
            for (i in 7 downTo 0) {
                bitBuffer[idx++] = ((b.toInt() ushr i) and 1) == 1
            }
        }
        val checksumBits = entropy.size * 8 / 32
        for (i in 7 downTo 8 - checksumBits) {
            bitBuffer[idx++] = ((hash[0].toInt() ushr i) and 1) == 1
        }

        val words = mutableListOf<String>()
        val numWords = totalBits / 11
        for (i in 0 until numWords) {
            var wordIdx = 0
            for (j in 0 until 11) {
                wordIdx = (wordIdx shl 1) or (if (bitBuffer[i * 11 + j]) 1 else 0)
            }
            words.add(standardWords[wordIdx])
        }
        return words
    }

    fun hexToBytesSafe(hex: String): ByteArray {
        val clean = if (hex.length % 2 != 0) "0$hex" else hex
        val len = clean.length
        val data = ByteArray(len / 2)
        var i = 0
        while (i < len) {
            data[i / 2] = ((Character.digit(clean[i], 16) shl 4) + Character.digit(clean[i + 1], 16)).toByte()
            i += 2
        }
        return data
    }

    fun hexToBytes(hex: String): ByteArray = hexToBytesSafe(hex)
}

// Minimal RLP Encoder
object RLP {
    fun encode(bigInt: BigInteger): ByteArray {
        if (bigInt == BigInteger.ZERO) {
            return byteArrayOf(0x80.toByte())
        }
        val bytes = bigInt.toByteArray().dropWhile { it == 0.toByte() }.toByteArray()
        return if (bytes.size == 1 && (bytes[0].toInt() and 0xFF) < 0x80) {
            bytes
        } else {
            encodeLength(bytes.size, 0x80) + bytes
        }
    }

    fun encode(bytes: ByteArray): ByteArray {
        return if (bytes.size == 1 && (bytes[0].toInt() and 0xFF) < 0x80) {
            bytes
        } else {
            encodeLength(bytes.size, 0x80) + bytes
        }
    }

    fun encodeList(items: List<ByteArray>): ByteArray {
        val total = ByteArrayOutputStream()
        items.forEach { total.write(it) }
        val payload = total.toByteArray()
        return encodeLength(payload.size, 0xC0) + payload
    }

    private fun encodeLength(len: Int, offset: Int): ByteArray {
        return if (len < 56) {
            byteArrayOf((len + offset).toByte())
        } else {
            val lenBytes = BigInteger.valueOf(len.toLong()).toByteArray().dropWhile { it == 0.toByte() }.toByteArray()
            byteArrayOf((lenBytes.size + offset + 55).toByte()) + lenBytes
        }
    }
}

// Base58 implementation
object Base58 {
    private const val ALPHABET = "123456789ABCDEFGHJKLMNPQRSTUVWXYZabcdefghijkmnopqrstuvwxyz"
    private val BASE = BigInteger.valueOf(58)

    fun encode(input: ByteArray): String {
        if (input.isEmpty()) return ""
        var zeros = 0
        while (zeros < input.size && input[zeros] == 0.toByte()) zeros++

        var bi = BigInteger(1, input)
        val sb = StringBuilder()
        while (bi > BigInteger.ZERO) {
            val divRem = bi.divideAndRemainder(BASE)
            bi = divRem[0]
            val rem = divRem[1].toInt()
            sb.append(ALPHABET[rem])
        }
        repeat(zeros) { sb.append('1') }
        return sb.reverse().toString()
    }
}

// Bech32 implementation for Bitcoin SegWit
object Bech32 {
    private const val CHARSET = "qpzry9x8gf2tvdw0s3jn54khce6mua7l"

    fun encode(hrp: String, witnessVersion: Int, program: ByteArray): String {
        val values = mutableListOf<Byte>()
        values.add(witnessVersion.toByte())
        // convert 8-bit to 5-bit
        var acc = 0
        var bits = 0
        for (b in program) {
            acc = (acc shl 8) or (b.toInt() and 0xFF)
            bits += 8
            while (bits >= 5) {
                bits -= 5
                values.add(((acc ushr bits) and 31).toByte())
            }
        }
        if (bits > 0) {
            values.add(((acc shl (5 - bits)) and 31).toByte())
        }

        val checksum = createChecksum(hrp, values.toByteArray())
        val sb = StringBuilder(hrp).append('1')
        for (v in values) {
            sb.append(CHARSET[v.toInt()])
        }
        for (c in checksum) {
            sb.append(CHARSET[c.toInt()])
        }
        return sb.toString()
    }

    private fun createChecksum(hrp: String, values: ByteArray): ByteArray {
        val enc = hrpExpand(hrp) + values + ByteArray(6)
        val polymod = polymod(enc) xor 1
        val ret = ByteArray(6)
        for (i in 0 until 6) {
            ret[i] = ((polymod ushr (5 * (5 - i))) and 31).toByte()
        }
        return ret
    }

    private fun hrpExpand(hrp: String): ByteArray {
        val ret = ByteArray(hrp.length * 2 + 1)
        for (i in hrp.indices) {
            ret[i] = (hrp[i].code ushr 5).toByte()
            ret[i + hrp.length + 1] = (hrp[i].code and 31).toByte()
        }
        ret[hrp.length] = 0
        return ret
    }

    private fun polymod(values: ByteArray): Int {
        var chk = 1
        val gen = intArrayOf(0x3b6a57b2, 0x26508e6d, 0x1ea119fa, 0x3d4233dd, 0x2a1462b3)
        for (v in values) {
            val b = chk ushr 25
            chk = ((chk and 0x1ffffff) shl 5) xor (v.toInt() and 0xFF)
            for (i in 0 until 5) {
                if (((b ushr i) and 1) == 1) {
                    chk = chk xor gen[i]
                }
            }
        }
        return chk
    }
}
