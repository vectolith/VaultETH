package com.vaulteth.app.core

import java.math.BigInteger

object ERC20ABI {
    private const val BALANCE_OF_SELECTOR = "70a08231"
    private val addressPattern = Regex("(?i)^0x[0-9a-f]{40}$")
    private val wordPattern = Regex("(?i)^0x[0-9a-f]{64}$")

    fun balanceOfCallData(ownerAddress: String): String {
        require(addressPattern.matches(ownerAddress)) { "Invalid EVM address" }
        val addressWord = ownerAddress.substring(2).lowercase().padStart(64, '0')
        return "0x$BALANCE_OF_SELECTOR$addressWord"
    }

    fun decodeBalance(result: String): BigInteger {
        require(wordPattern.matches(result)) { "Invalid ERC-20 balance result" }
        return BigInteger(result.substring(2), 16)
    }
}
