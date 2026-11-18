package com.vaulteth.app.ui.screens

import android.widget.Toast
import androidx.biometric.BiometricManager
import androidx.biometric.BiometricPrompt
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.*
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.LocalClipboardManager
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.core.content.ContextCompat
import androidx.fragment.app.FragmentActivity
import com.vaulteth.app.core.BiometricTransactionAuthorizer
import com.vaulteth.app.core.BlockchainNetwork
import com.vaulteth.app.core.NativeTransferPlan
import com.vaulteth.app.core.VaultWallet
import com.vaulteth.app.core.WalletEngine
import com.vaulteth.app.ui.components.VaultIdenticon
import com.vaulteth.app.ui.theme.*
import java.math.BigDecimal
import java.math.RoundingMode

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun SendScreen(
    wallet: VaultWallet?,
    network: BlockchainNetwork,
    balance: String,
    onBack: () -> Unit,
    onOpenScanner: () -> Unit,
    onPrepareTransaction: (
        recipient: String,
        amount: String,
        onPrepared: (Boolean, NativeTransferPlan?, String) -> Unit
    ) -> Unit,
    onCancelPreparedTransaction: () -> Unit,
    onSendTransaction: (
        biometricProof: ByteArray,
        onComplete: (Boolean, String) -> Unit
    ) -> Unit
) {
    val context = LocalContext.current
    val clipboardManager = LocalClipboardManager.current

    var recipient by remember { mutableStateOf("") }
    var amount by remember { mutableStateOf("") }
    var isPreparing by remember { mutableStateOf(false) }
    var isSubmitting by remember { mutableStateOf(false) }
    var showReviewDialog by remember { mutableStateOf(false) }
    var preparedPlan by remember { mutableStateOf<NativeTransferPlan?>(null) }

    val balanceDecimal = balance.toBigDecimalOrNull() ?: BigDecimal.ZERO
    val parsedAmount = amount.toBigDecimalOrNull()
    val isValidRecipient =
        WalletEngine.isValidAddress(recipient) || recipient.trim().endsWith(".eth", ignoreCase = true)
    val isValidAmount = parsedAmount != null &&
        parsedAmount > BigDecimal.ZERO &&
        parsedAmount <= balanceDecimal

    fun clearPreparedPlan() {
        preparedPlan = null
        showReviewDialog = false
        onCancelPreparedTransaction()
    }

    fun prepareTransfer() {
        if (!isValidRecipient || !isValidAmount || isPreparing || isSubmitting) return
        isPreparing = true
        preparedPlan = null
        onPrepareTransaction(recipient.trim(), amount.trim()) { success, plan, message ->
            isPreparing = false
            if (success && plan != null) {
                preparedPlan = plan
                showReviewDialog = true
            } else {
                Toast.makeText(
                    context,
                    message.ifBlank { "Transaction simulation failed" },
                    Toast.LENGTH_LONG
                ).show()
            }
        }
    }

    fun authorizeAndSend(plan: NativeTransferPlan) {
        val activity = context as? FragmentActivity
        if (activity == null) {
            Toast.makeText(context, "Secure biometric authorization is unavailable in this activity", Toast.LENGTH_LONG).show()
            return
        }

        val authenticators = BiometricManager.Authenticators.BIOMETRIC_STRONG
        val biometricStatus = BiometricManager.from(context).canAuthenticate(authenticators)
        if (biometricStatus != BiometricManager.BIOMETRIC_SUCCESS) {
            val message = when (biometricStatus) {
                BiometricManager.BIOMETRIC_ERROR_NO_HARDWARE ->
                    "This device has no strong biometric hardware; transaction sending is disabled"
                BiometricManager.BIOMETRIC_ERROR_HW_UNAVAILABLE ->
                    "Biometric hardware is temporarily unavailable"
                BiometricManager.BIOMETRIC_ERROR_NONE_ENROLLED ->
                    "Enroll a strong biometric in device settings before sending"
                else ->
                    "Strong biometric authentication is unavailable; transaction sending is disabled"
            }
            Toast.makeText(context, message, Toast.LENGTH_LONG).show()
            return
        }

        val signature = try {
            BiometricTransactionAuthorizer.prepareSignature()
        } catch (error: Exception) {
            Toast.makeText(
                context,
                error.message ?: "Unable to prepare the biometric transaction key",
                Toast.LENGTH_LONG
            ).show()
            return
        }

        val promptInfo = BiometricPrompt.PromptInfo.Builder()
            .setTitle("Authorize transaction")
            .setSubtitle("Confirm ${WalletEngine.weiToEth(plan.valueWei)} ${network.symbol} to ${plan.toAddress.take(8)}…")
            .setDescription("The biometric signature is bound to the reviewed wallet, network, recipient, amount, nonce and fee limits.")
            .setAllowedAuthenticators(authenticators)
            .setNegativeButtonText("Cancel")
            .build()

        val prompt = BiometricPrompt(
            activity,
            ContextCompat.getMainExecutor(context),
            object : BiometricPrompt.AuthenticationCallback() {
                override fun onAuthenticationError(errorCode: Int, errString: CharSequence) {
                    super.onAuthenticationError(errorCode, errString)
                    isSubmitting = false
                    Toast.makeText(context, errString, Toast.LENGTH_LONG).show()
                }

                override fun onAuthenticationFailed() {
                    super.onAuthenticationFailed()
                    Toast.makeText(context, "Biometric not recognized. Try again.", Toast.LENGTH_SHORT).show()
                }

                override fun onAuthenticationSucceeded(result: BiometricPrompt.AuthenticationResult) {
                    super.onAuthenticationSucceeded(result)
                    val authenticatedSignature = result.cryptoObject?.signature
                    if (authenticatedSignature == null) {
                        isSubmitting = false
                        Toast.makeText(context, "Biometric authorization did not return a signing operation", Toast.LENGTH_LONG).show()
                        return
                    }

                    try {
                        authenticatedSignature.update(plan.authorizationPayload())
                        val proof = authenticatedSignature.sign()
                        onSendTransaction(proof) { success, message ->
                            isSubmitting = false
                            clearPreparedPlan()
                            if (success) {
                                Toast.makeText(context, "Transaction submitted: $message", Toast.LENGTH_LONG).show()
                                onBack()
                            } else {
                                Toast.makeText(context, "Transaction failed: $message", Toast.LENGTH_LONG).show()
                            }
                        }
                    } catch (error: Exception) {
                        isSubmitting = false
                        Toast.makeText(
                            context,
                            error.message ?: "Biometric transaction signature failed",
                            Toast.LENGTH_LONG
                        ).show()
                    }
                }
            }
        )

        isSubmitting = true
        try {
            prompt.authenticate(promptInfo, BiometricPrompt.CryptoObject(signature))
        } catch (error: Exception) {
            isSubmitting = false
            Toast.makeText(
                context,
                error.message ?: "Unable to start biometric authorization",
                Toast.LENGTH_LONG
            ).show()
        }
    }

    Scaffold(
        containerColor = VaultBackground,
        topBar = {
            TopAppBar(
                colors = TopAppBarDefaults.topAppBarColors(
                    containerColor = VaultBackground,
                    titleContentColor = VaultTextPrimary
                ),
                navigationIcon = {
                    IconButton(onClick = onBack) {
                        Icon(imageVector = Icons.Default.ArrowBack, contentDescription = "Back", tint = VaultTextPrimary)
                    }
                },
                title = {
                    Text(
                        text = "Send ${network.symbol}",
                        style = MaterialTheme.typography.titleLarge.copy(fontWeight = FontWeight.Bold)
                    )
                }
            )
        }
    ) { padding ->
        Column(
            modifier = Modifier
                .fillMaxSize()
                .padding(padding)
                .padding(horizontal = 16.dp)
                .carbonAurora(),
            verticalArrangement = Arrangement.spacedBy(16.dp)
        ) {
            Card(
                modifier = Modifier
                    .fillMaxWidth()
                    .border(1.dp, VaultBorder, RoundedCornerShape(12.dp)),
                colors = CardDefaults.cardColors(containerColor = VaultSurface)
            ) {
                Row(
                    modifier = Modifier
                        .fillMaxWidth()
                        .padding(14.dp),
                    verticalAlignment = Alignment.CenterVertically,
                    horizontalArrangement = Arrangement.SpaceBetween
                ) {
                    Row(verticalAlignment = Alignment.CenterVertically) {
                        Box(
                            modifier = Modifier
                                .size(8.dp)
                                .clip(CircleShape)
                                .background(Color(network.accentHex))
                        )
                        Spacer(modifier = Modifier.width(8.dp))
                        Text(
                            text = network.name,
                            style = MaterialTheme.typography.bodyMedium.copy(fontWeight = FontWeight.SemiBold),
                            color = VaultTextPrimary
                        )
                    }
                    Text(
                        text = "Available: $balance ${network.symbol}",
                        style = MaterialTheme.typography.bodySmall,
                        color = VaultTextSecondary
                    )
                }
            }

            Column(verticalArrangement = Arrangement.spacedBy(6.dp)) {
                Text(
                    text = "Recipient Address or ENS",
                    style = MaterialTheme.typography.bodyMedium.copy(fontWeight = FontWeight.SemiBold),
                    color = VaultTextSecondary
                )
                OutlinedTextField(
                    value = recipient,
                    onValueChange = {
                        recipient = it.trim()
                        if (preparedPlan != null) clearPreparedPlan()
                    },
                    placeholder = { Text("0x... or name.eth", color = VaultTextMuted) },
                    modifier = Modifier.fillMaxWidth(),
                    shape = RoundedCornerShape(12.dp),
                    colors = OutlinedTextFieldDefaults.colors(
                        focusedBorderColor = VaultMint,
                        unfocusedBorderColor = VaultBorder,
                        focusedContainerColor = VaultSurface,
                        unfocusedContainerColor = VaultSurface
                    ),
                    leadingIcon = {
                        if (recipient.isNotBlank()) {
                            VaultIdenticon(address = recipient, size = 28.dp)
                        } else {
                            Icon(imageVector = Icons.Default.Person, contentDescription = null, tint = VaultTextMuted)
                        }
                    },
                    trailingIcon = {
                        Row(verticalAlignment = Alignment.CenterVertically) {
                            IconButton(onClick = {
                                val text = clipboardManager.getText()?.text
                                if (!text.isNullOrBlank()) {
                                    val uri = WalletEngine.parsePaymentURI(text)
                                    if (uri != null) {
                                        recipient = uri.recipient
                                        uri.amountEth?.let { amount = it }
                                    } else {
                                        recipient = text.trim()
                                    }
                                    if (preparedPlan != null) clearPreparedPlan()
                                }
                            }) {
                                Icon(imageVector = Icons.Default.ContentPaste, contentDescription = "Paste", tint = VaultMint)
                            }
                            IconButton(onClick = onOpenScanner) {
                                Icon(imageVector = Icons.Default.QrCodeScanner, contentDescription = "Scan", tint = VaultMint)
                            }
                        }
                    }
                )
            }

            Column(verticalArrangement = Arrangement.spacedBy(6.dp)) {
                Text(
                    text = "Amount",
                    style = MaterialTheme.typography.bodyMedium.copy(fontWeight = FontWeight.SemiBold),
                    color = VaultTextSecondary
                )
                OutlinedTextField(
                    value = amount,
                    onValueChange = {
                        amount = it.trim()
                        if (preparedPlan != null) clearPreparedPlan()
                    },
                    placeholder = { Text("0.0", color = VaultTextMuted) },
                    modifier = Modifier.fillMaxWidth(),
                    shape = RoundedCornerShape(12.dp),
                    colors = OutlinedTextFieldDefaults.colors(
                        focusedBorderColor = VaultMint,
                        unfocusedBorderColor = VaultBorder,
                        focusedContainerColor = VaultSurface,
                        unfocusedContainerColor = VaultSurface
                    ),
                    trailingIcon = {
                        Text(
                            text = network.symbol,
                            style = MaterialTheme.typography.bodyMedium.copy(fontWeight = FontWeight.Bold),
                            color = VaultTextSecondary,
                            modifier = Modifier.padding(end = 12.dp)
                        )
                    }
                )

                Row(
                    modifier = Modifier.fillMaxWidth(),
                    horizontalArrangement = Arrangement.spacedBy(8.dp)
                ) {
                    val presets = listOf(25, 50, 75, 100)
                    for (pct in presets) {
                        Box(
                            modifier = Modifier
                                .weight(1f)
                                .clip(RoundedCornerShape(8.dp))
                                .background(VaultSurfaceVariant)
                                .border(1.dp, VaultBorder, RoundedCornerShape(8.dp))
                                .clickable {
                                    if (balanceDecimal > BigDecimal.ZERO) {
                                        val percentage = BigDecimal.valueOf(pct.toLong())
                                            .divide(BigDecimal.valueOf(100))
                                        var calculated = balanceDecimal.multiply(percentage)
                                        if (pct == 100) {
                                            calculated = calculated.subtract(BigDecimal("0.002")).max(BigDecimal.ZERO)
                                        }
                                        amount = calculated.setScale(4, RoundingMode.DOWN)
                                            .stripTrailingZeros()
                                            .toPlainString()
                                        if (preparedPlan != null) clearPreparedPlan()
                                    }
                                }
                                .padding(vertical = 8.dp),
                            contentAlignment = Alignment.Center
                        ) {
                            Text(
                                text = if (pct == 100) "Max" else "$pct%",
                                style = MaterialTheme.typography.bodySmall.copy(fontWeight = FontWeight.SemiBold),
                                color = VaultMint
                            )
                        }
                    }
                }
            }

            Spacer(modifier = Modifier.weight(1f))

            Button(
                onClick = ::prepareTransfer,
                enabled = isValidRecipient && isValidAmount && !isPreparing && !isSubmitting,
                modifier = Modifier
                    .fillMaxWidth()
                    .height(54.dp),
                shape = RoundedCornerShape(14.dp),
                colors = ButtonDefaults.buttonColors(
                    containerColor = VaultMint,
                    disabledContainerColor = VaultBorder
                )
            ) {
                if (isPreparing || isSubmitting) {
                    CircularProgressIndicator(modifier = Modifier.size(24.dp), color = Color.Black)
                } else {
                    Text(
                        text = "Simulate & Review",
                        color = Color.Black,
                        style = MaterialTheme.typography.titleMedium.copy(fontWeight = FontWeight.Bold)
                    )
                }
            }
        }
    }

    if (showReviewDialog && preparedPlan != null) {
        val plan = preparedPlan!!
        AlertDialog(
            onDismissRequest = {
                if (!isSubmitting) clearPreparedPlan()
            },
            title = {
                Text(
                    text = "Review Transaction",
                    style = MaterialTheme.typography.titleLarge.copy(fontWeight = FontWeight.Bold),
                    color = VaultTextPrimary
                )
            },
            text = {
                Column(verticalArrangement = Arrangement.spacedBy(12.dp)) {
                    Text(
                        text = "Simulation succeeded. Verify the exact transaction before biometric authorization.",
                        style = MaterialTheme.typography.bodySmall,
                        color = VaultTextSecondary
                    )
                    Card(
                        colors = CardDefaults.cardColors(containerColor = VaultSurfaceVariant),
                        modifier = Modifier.fillMaxWidth()
                    ) {
                        Column(
                            modifier = Modifier.padding(14.dp),
                            verticalArrangement = Arrangement.spacedBy(8.dp)
                        ) {
                            ReviewRow("Amount", "${WalletEngine.weiToEth(plan.valueWei)} ${network.symbol}")
                            ReviewRow("Network", network.name)
                            Text("Recipient", color = VaultTextMuted)
                            Text(plan.toAddress, color = VaultMint, style = MaterialTheme.typography.bodySmall)
                            ReviewRow("Gas limit", plan.gasLimit.toString())
                            ReviewRow(
                                "Estimated maximum fee",
                                "${WalletEngine.weiToEth(plan.estimatedFeeWei())} ${network.symbol}"
                            )
                            ReviewRow(
                                "Maximum total debit",
                                "${WalletEngine.weiToEth(plan.totalDebitWei())} ${network.symbol}"
                            )
                        }
                    }
                    Text(
                        text = "The network can change before inclusion. The wallet rechecks the nonce, balance and simulation before signing.",
                        style = MaterialTheme.typography.bodySmall,
                        color = VaultTextSecondary
                    )
                }
            },
            confirmButton = {
                Button(
                    onClick = { authorizeAndSend(plan) },
                    enabled = !isSubmitting,
                    colors = ButtonDefaults.buttonColors(containerColor = VaultMint)
                ) {
                    Text("Authorize with biometrics", color = Color.Black, fontWeight = FontWeight.Bold)
                }
            },
            dismissButton = {
                TextButton(onClick = ::clearPreparedPlan, enabled = !isSubmitting) {
                    Text("Cancel", color = VaultTextSecondary)
                }
            },
            containerColor = VaultBackground
        )
    }
}

@Composable
private fun ReviewRow(label: String, value: String) {
    Row(
        modifier = Modifier.fillMaxWidth(),
        horizontalArrangement = Arrangement.SpaceBetween,
        verticalAlignment = Alignment.Top
    ) {
        Text(label, color = VaultTextMuted, style = MaterialTheme.typography.bodySmall)
        Spacer(modifier = Modifier.width(12.dp))
        Text(
            value,
            color = VaultTextPrimary,
            style = MaterialTheme.typography.bodySmall.copy(fontWeight = FontWeight.SemiBold)
        )
    }
}
