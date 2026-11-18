package com.vaulteth.app

import android.os.Bundle
import androidx.fragment.app.FragmentActivity
import androidx.activity.compose.setContent
import androidx.compose.animation.Crossfade
import androidx.compose.animation.core.tween
import androidx.compose.foundation.layout.*
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.*
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Modifier
import androidx.compose.ui.hapticfeedback.HapticFeedbackType
import androidx.compose.ui.platform.LocalHapticFeedback
import androidx.compose.ui.graphics.Color
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.ui.Alignment
import androidx.compose.ui.draw.clip
import androidx.compose.ui.draw.shadow
import androidx.compose.ui.unit.dp
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.lifecycle.ViewModel
import androidx.lifecycle.viewModelScope
import androidx.lifecycle.viewmodel.compose.viewModel
import com.vaulteth.app.core.*
import com.vaulteth.app.ui.screens.*
import com.vaulteth.app.ui.theme.*
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext
import java.math.BigInteger

class VaultViewModel(private val secureVault: SecureVault) : ViewModel() {

    private val _wallets = MutableStateFlow<List<VaultWallet>>(emptyList())
    val wallets = _wallets.asStateFlow()

    private val _selectedWalletId = MutableStateFlow<String?>(null)
    val selectedWalletId = _selectedWalletId.asStateFlow()

    private val _selectedNetwork = MutableStateFlow<BlockchainNetwork>(BlockchainNetwork.Ethereum)
    val selectedNetwork = _selectedNetwork.asStateFlow()

    private val _balance = MutableStateFlow("0.0000")
    val balance = _balance.asStateFlow()

    private val _isLoadingBalance = MutableStateFlow(false)
    val isLoadingBalance = _isLoadingBalance.asStateFlow()

    private val _transactions = MutableStateFlow<List<SentTransaction>>(emptyList())
    val transactions = _transactions.asStateFlow()

    private val _priceHistory = MutableStateFlow<List<Double>>(emptyList())
    val priceHistory = _priceHistory.asStateFlow()

    init {
        loadData()
        fetchPriceHistory()
    }

    /// Live 24h USD price series for the home sparkline (CoinGecko public oracle).
    fun fetchPriceHistory() {
        viewModelScope.launch(Dispatchers.IO) {
            val series = try {
                val url = java.net.URL("https://api.coingecko.com/api/v3/coins/ethereum/market_chart?vs_currency=usd&days=1")
                val conn = url.openConnection() as java.net.HttpURLConnection
                conn.connectTimeout = 8000
                conn.readTimeout = 8000
                conn.setRequestProperty("Accept", "application/json")
                if (conn.responseCode == 200) {
                    val body = conn.inputStream.bufferedReader().use { it.readText() }
                    val json = org.json.JSONObject(body)
                    val prices = json.getJSONArray("prices")
                    (0 until prices.length()).map { prices.getJSONArray(it).getDouble(1) }
                } else emptyList()
            } catch (e: Exception) {
                emptyList()
            }
            withContext(Dispatchers.Main) { _priceHistory.value = series }
        }
    }

    private fun loadData() {
        val storedWallets = secureVault.loadWallets()
        val loadedWallets = storedWallets.map { wallet ->
            if (wallet.addressDerivationVersion >= 1) {
                wallet
            } else {
                // Never read a stored recovery phrase during startup. Legacy receive
                // addresses remain unavailable until the user explicitly authorizes
                // re-derivation with a fresh strong-biometric proof.
                wallet.copy(solanaAddress = "", bitcoinAddress = "")
            }
        }
        if (loadedWallets != storedWallets) {
            secureVault.saveWallets(loadedWallets)
        }

        val loadedNetworkId = secureVault.getSelectedNetworkId()
        val foundNetwork = BlockchainNetwork.AllBuiltIn.find { it.id == loadedNetworkId } ?: BlockchainNetwork.Ethereum
        _selectedNetwork.value = foundNetwork
        _transactions.value = secureVault.loadTransactions()

        if (loadedWallets.isEmpty()) {
            // Create default sovereign vault
            createWallet("Primary Vault")
        } else {
            _wallets.value = loadedWallets
            val savedSelectedId = secureVault.getSelectedWalletId()
            val initialId = if (loadedWallets.any { it.id == savedSelectedId }) savedSelectedId else loadedWallets.first().id
            _selectedWalletId.value = initialId
            refreshBalance()
        }
    }

    fun selectWallet(wallet: VaultWallet) {
        _selectedWalletId.value = wallet.id
        secureVault.setSelectedWalletId(wallet.id)
        refreshBalance()
    }

    fun selectNetwork(network: BlockchainNetwork) {
        _selectedNetwork.value = network
        secureVault.setSelectedNetworkId(network.id)
        refreshBalance()
    }

    fun createWallet(name: String) {
        viewModelScope.launch {
            val words = WalletEngine.generateMnemonic()
            val seed = WalletEngine.mnemonicToSeed(words)
            val evm = WalletEngine.deriveEVMAddress(seed)
            val evmAddress = evm.second
            val solana: String
            val btc: String
            try {
                solana = WalletEngine.deriveSolanaAddress(seed)
                btc = WalletEngine.deriveBitcoinAddress(seed)
            } finally {
                evm.first.fill(0)
                seed.fill(0)
            }

            val newWallet = VaultWallet(
                name = name,
                address = evmAddress,
                solanaAddress = solana,
                bitcoinAddress = btc
            )
            secureVault.saveMnemonic(newWallet.id, words)

            val updated = _wallets.value + newWallet
            _wallets.value = updated
            secureVault.saveWallets(updated)
            selectWallet(newWallet)
        }
    }

    fun importWallet(name: String, words: List<String>) {
        viewModelScope.launch {
            if (!WalletEngine.isValidMnemonic(words)) return@launch
            val seed = WalletEngine.mnemonicToSeed(words)
            val evm = WalletEngine.deriveEVMAddress(seed)
            val evmAddress = evm.second
            val solana: String
            val btc: String
            try {
                solana = WalletEngine.deriveSolanaAddress(seed)
                btc = WalletEngine.deriveBitcoinAddress(seed)
            } finally {
                evm.first.fill(0)
                seed.fill(0)
            }

            val newWallet = VaultWallet(
                name = name,
                address = evmAddress,
                solanaAddress = solana,
                bitcoinAddress = btc,
                isBackedUp = true
            )
            secureVault.saveMnemonic(newWallet.id, words)

            val updated = _wallets.value + newWallet
            _wallets.value = updated
            secureVault.saveWallets(updated)
            selectWallet(newWallet)
        }
    }

    fun getMnemonic(wallet: VaultWallet, nonce: String, biometricProof: ByteArray): List<String>? {
        val challenge = BiometricTransactionAuthorizer.mnemonicViewChallenge(wallet.id, nonce)
        if (!BiometricTransactionAuthorizer.verify(challenge, biometricProof)) return null
        return secureVault.getMnemonic(wallet.id)
    }

    fun rederiveCrossChainAddresses(wallet: VaultWallet, nonce: String, biometricProof: ByteArray): Boolean {
        val challenge = BiometricTransactionAuthorizer.crossChainAddressDerivationChallenge(wallet.id, nonce)
        if (!BiometricTransactionAuthorizer.verify(challenge, biometricProof)) return false

        val currentWallet = _wallets.value.find { it.id == wallet.id } ?: return false
        val words = secureVault.getMnemonic(wallet.id) ?: return false
        if (words.isEmpty()) return false

        val seed = WalletEngine.mnemonicToSeed(words)
        return try {
            val updatedWallet = currentWallet.copy(
                solanaAddress = WalletEngine.deriveSolanaAddress(seed),
                bitcoinAddress = WalletEngine.deriveBitcoinAddress(seed),
                addressDerivationVersion = 1
            )
            val updatedWallets = _wallets.value.map { if (it.id == wallet.id) updatedWallet else it }
            _wallets.value = updatedWallets
            secureVault.saveWallets(updatedWallets)
            true
        } catch (_: Exception) {
            false
        } finally {
            seed.fill(0)
        }
    }

    fun setImportedEns(walletId: String, ensName: String?) {
        val normalized = ensName?.trim()?.lowercase()?.ifBlank { null }
        val updated = _wallets.value.map { w ->
            if (w.id == walletId) {
                w.copy(importedEnsName = normalized)
            } else {
                w
            }
        }
        _wallets.value = updated
        secureVault.saveWallets(updated)
    }

    fun refreshBalance() {
        val currentWallet = _wallets.value.find { it.id == _selectedWalletId.value } ?: return
        val currentNet = _selectedNetwork.value

        viewModelScope.launch {
            _isLoadingBalance.value = true
            try {
                val rpc = EthereumRPC(currentNet)
                val wei = rpc.getBalance(currentWallet.address)
                _balance.value = WalletEngine.weiToEth(wei)
            } catch (_: Exception) {
                // Keep last known balance if network glitch
            } finally {
                _isLoadingBalance.value = false
            }
        }
    }

    private var pendingTransactionPlan: NativeTransferPlan? = null

    fun prepareTransaction(
        recipient: String,
        amountEth: String,
        onResult: (Boolean, NativeTransferPlan?, String) -> Unit
    ) {
        val currentWallet = _wallets.value.find { it.id == _selectedWalletId.value }
        if (currentWallet == null) {
            onResult(false, null, "No active vault selected")
            return
        }
        val currentNetwork = _selectedNetwork.value

        viewModelScope.launch {
            try {
                require(WalletEngine.isValidAddress(currentWallet.address)) {
                    "The selected wallet address is invalid"
                }
                val rpc = EthereumRPC(currentNetwork)
                require(rpc.getChainId() == currentNetwork.chainId) {
                    "RPC endpoint chain ID does not match the selected network"
                }
                val resolvedTo = if (recipient.trim().endsWith(".eth", ignoreCase = true)) {
                    rpc.resolveENS(recipient.trim())
                        ?: throw IllegalStateException("Could not resolve ENS name")
                } else {
                    recipient.trim()
                }
                require(WalletEngine.isValidAddress(resolvedTo)) {
                    "Enter a valid recipient address or resolvable ENS name"
                }
                require(resolvedTo.lowercase() != "0x0000000000000000000000000000000000000000") {
                    "The zero address cannot receive a transfer"
                }

                val valueWei = WalletEngine.ethToWei(amountEth)
                    ?: throw IllegalArgumentException("Invalid transfer amount")
                require(valueWei > BigInteger.ZERO) { "Transfer amount must be greater than zero" }

                val transactionNonce = rpc.getTransactionCount(currentWallet.address)
                val isLegacyNetwork = currentNetwork.id == "bsc"
                val gasPriceWei = if (isLegacyNetwork) rpc.getGasPrice() else null
                val maxPriorityFeePerGasWei = if (isLegacyNetwork) {
                    null
                } else {
                    rpc.getMaxPriorityFeePerGas()
                }
                val maxFeePerGasWei = if (isLegacyNetwork) {
                    null
                } else {
                    val baseFee = rpc.getLatestBaseFee()
                        ?: throw IllegalStateException("Unable to read the current network base fee")
                    baseFee.multiply(BigInteger.valueOf(2)).add(
                        maxPriorityFeePerGasWei
                            ?: throw IllegalStateException("Unable to read the current priority fee")
                    )
                }
                val feeCapWei = gasPriceWei ?: maxFeePerGasWei
                    ?: throw IllegalStateException("Network fee parameters are unavailable")
                require(feeCapWei > BigInteger.ZERO) { "Network fee parameters are invalid" }

                val estimatedGas = rpc.estimateNativeTransferGas(
                    from = currentWallet.address,
                    to = resolvedTo,
                    valueWei = valueWei,
                    gasPriceWei = gasPriceWei,
                    maxPriorityFeePerGasWei = maxPriorityFeePerGasWei,
                    maxFeePerGasWei = maxFeePerGasWei
                )
                require(estimatedGas > BigInteger.ZERO) { "The network returned an invalid gas estimate" }
                require(estimatedGas <= BigInteger.valueOf(1_000_000L)) {
                    "The estimated gas exceeds the supported native-transfer limit"
                }
                val gasLimit = estimatedGas.multiply(BigInteger.valueOf(120))
                    .divide(BigInteger.valueOf(100))
                    .max(estimatedGas)

                rpc.simulateNativeTransfer(
                    from = currentWallet.address,
                    to = resolvedTo,
                    valueWei = valueWei,
                    gasLimit = gasLimit,
                    gasPriceWei = gasPriceWei,
                    maxPriorityFeePerGasWei = maxPriorityFeePerGasWei,
                    maxFeePerGasWei = maxFeePerGasWei
                )

                val balanceWei = rpc.getBalance(currentWallet.address)
                val estimatedFeeWei = gasLimit.multiply(feeCapWei)
                val totalDebitWei = valueWei.add(estimatedFeeWei)
                require(balanceWei >= totalDebitWei) {
                    "Insufficient balance for the transfer plus estimated network fee"
                }

                val createdAt = System.currentTimeMillis()
                val authorizationNonceBytes = ByteArray(32).also {
                    java.security.SecureRandom().nextBytes(it)
                }
                val authorizationNonce = authorizationNonceBytes.joinToString("") {
                    "%02x".format(it)
                }
                authorizationNonceBytes.fill(0)

                val plan = NativeTransferPlan(
                    walletId = currentWallet.id,
                    networkId = currentNetwork.id,
                    chainId = currentNetwork.chainId,
                    fromAddress = currentWallet.address,
                    toAddress = WalletEngine.toChecksumAddress(
                        WalletEngine.hexToBytes(resolvedTo.removePrefix("0x").removePrefix("0X"))
                    ),
                    valueWei = valueWei,
                    transactionNonce = transactionNonce,
                    gasLimit = gasLimit,
                    gasPriceWei = gasPriceWei,
                    maxPriorityFeePerGasWei = maxPriorityFeePerGasWei,
                    maxFeePerGasWei = maxFeePerGasWei,
                    authorizationNonce = authorizationNonce,
                    createdAtEpochMillis = createdAt,
                    expiresAtEpochMillis = createdAt + 120_000L
                )
                pendingTransactionPlan = plan
                onResult(true, plan, "")
            } catch (error: Exception) {
                pendingTransactionPlan = null
                onResult(false, null, error.message ?: "Transaction simulation failed")
            }
        }
    }

    fun cancelPreparedTransaction() {
        pendingTransactionPlan = null
    }

    fun sendTransaction(
        biometricProof: ByteArray,
        onResult: (Boolean, String) -> Unit
    ) {
        val plan = pendingTransactionPlan
        if (plan == null) {
            onResult(false, "Prepare and review the transaction before authorizing it")
            return
        }
        if (System.currentTimeMillis() > plan.expiresAtEpochMillis) {
            pendingTransactionPlan = null
            onResult(false, "Transaction review expired; prepare it again")
            return
        }

        val currentWallet = _wallets.value.find { it.id == _selectedWalletId.value }
        val currentNetwork = _selectedNetwork.value
        if (currentWallet == null || currentWallet.id != plan.walletId || currentWallet.address != plan.fromAddress ||
            currentNetwork.id != plan.networkId || currentNetwork.chainId != plan.chainId
        ) {
            pendingTransactionPlan = null
            onResult(false, "Wallet or network changed; review the transaction again")
            return
        }

        if (!BiometricTransactionAuthorizer.verify(plan.authorizationPayload(), biometricProof)) {
            pendingTransactionPlan = null
            onResult(false, "Biometric transaction authorization could not be verified")
            return
        }

        pendingTransactionPlan = null
        val words = secureVault.getMnemonic(currentWallet.id)
        if (words.isNullOrEmpty()) {
            onResult(false, "Vault private keys not accessible")
            return
        }

        viewModelScope.launch {
            var seedBytes: ByteArray? = null
            var signingKey: ByteArray? = null
            try {
                val rpc = EthereumRPC(currentNetwork)
                require(rpc.getChainId() == plan.chainId) {
                    "RPC endpoint chain ID changed; transaction cancelled"
                }
                val latestNonce = rpc.getTransactionCount(currentWallet.address)
                require(latestNonce == plan.transactionNonce) {
                    "The wallet nonce changed; prepare and authorize the transaction again"
                }
                val currentBalance = rpc.getBalance(currentWallet.address)
                require(currentBalance >= plan.totalDebitWei()) {
                    "The wallet balance changed and no longer covers the transfer plus fee"
                }
                rpc.simulateNativeTransfer(
                    from = plan.fromAddress,
                    to = plan.toAddress,
                    valueWei = plan.valueWei,
                    gasLimit = plan.gasLimit,
                    gasPriceWei = plan.gasPriceWei,
                    maxPriorityFeePerGasWei = plan.maxPriorityFeePerGasWei,
                    maxFeePerGasWei = plan.maxFeePerGasWei
                )

                val seed = WalletEngine.mnemonicToSeed(words)
                seedBytes = seed
                val evm = WalletEngine.deriveEVMAddress(seed)
                val privateKey = evm.first
                signingKey = privateKey
                require(evm.second.equals(currentWallet.address, ignoreCase = true)) {
                    "The derived signing address does not match the selected wallet"
                }

                val signedTx = if (plan.gasPriceWei != null) {
                    WalletEngine.signLegacy(
                        chainId = plan.chainId,
                        nonce = plan.transactionNonce,
                        gasPrice = plan.gasPriceWei,
                        gasLimit = plan.gasLimit,
                        to = plan.toAddress,
                        value = plan.valueWei,
                        data = ByteArray(0),
                        privateKey = privateKey
                    )
                } else {
                    WalletEngine.signEIP1559(
                        chainId = plan.chainId,
                        nonce = plan.transactionNonce,
                        maxPriorityFeePerGas = plan.maxPriorityFeePerGasWei
                            ?: throw IllegalStateException("Priority fee is missing"),
                        maxFeePerGas = plan.maxFeePerGasWei
                            ?: throw IllegalStateException("Maximum fee is missing"),
                        gasLimit = plan.gasLimit,
                        to = plan.toAddress,
                        value = plan.valueWei,
                        data = ByteArray(0),
                        privateKey = privateKey
                    )
                }

                val txHash = rpc.sendRawTransaction(signedTx)
                val newTx = SentTransaction(
                    hash = txHash,
                    recipient = plan.toAddress,
                    amount = WalletEngine.weiToEth(plan.valueWei),
                    networkName = currentNetwork.name,
                    status = TransactionStatus.PENDING
                )
                val updatedTxs = listOf(newTx) + _transactions.value
                _transactions.value = updatedTxs
                secureVault.saveTransactions(updatedTxs)

                refreshBalance()
                onResult(true, txHash)
            } catch (error: Exception) {
                onResult(false, error.message ?: "Transaction broadcast failed")
            } finally {
                seedBytes?.fill(0)
                signingKey?.fill(0)
            }
        }
    }

    fun clearHistory() {
        _transactions.value = emptyList()
        secureVault.saveTransactions(emptyList())
    }
}

class MainActivity : FragmentActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)

        val secureVault = SecureVault(applicationContext)

        setContent {
            VaultETHTheme {
                val viewModel: VaultViewModel = remember { VaultViewModel(secureVault) }
                VaultApp(viewModel = viewModel)
            }
        }
    }
}

enum class NavigationTab(val title: String, val icon: ImageVector) {
    VAULT("Vault", Icons.Default.Shield),
    WALLETS("Wallets", Icons.Default.AccountBalanceWallet),
    ACTIVITY("Activity", Icons.Default.History),
    SETTINGS("Settings", Icons.Default.Settings)
}

enum class ActiveScreen {
    HOME,
    SEND,
    RECEIVE
}

@Composable
fun VaultApp(viewModel: VaultViewModel) {
    var currentTab by remember { mutableStateOf(NavigationTab.VAULT) }
    var activeScreen by remember { mutableStateOf(ActiveScreen.HOME) }
    val hapticFeedback = LocalHapticFeedback.current

    val wallets by viewModel.wallets.collectAsState()
    val selectedWalletId by viewModel.selectedWalletId.collectAsState()
    val selectedNetwork by viewModel.selectedNetwork.collectAsState()
    val balance by viewModel.balance.collectAsState()
    val isLoadingBalance by viewModel.isLoadingBalance.collectAsState()
    val transactions by viewModel.transactions.collectAsState()
    val priceHistory by viewModel.priceHistory.collectAsState()

    val currentWallet = wallets.find { it.id == selectedWalletId }

    Scaffold(
        containerColor = VaultBackground,
        bottomBar = {
            if (activeScreen == ActiveScreen.HOME) {
                Box(
                    modifier = Modifier
                        .fillMaxWidth()
                        .padding(horizontal = 14.dp, vertical = 10.dp)
                        .navigationBarsPadding()
                ) {
                    Row(
                        modifier = Modifier
                            .fillMaxWidth()
                            .shadow(elevation = 18.dp, spotColor = Color.Black.copy(alpha = 0.55f), ambientColor = Color.Black.copy(alpha = 0.40f))
                            .clip(RoundedCornerShape(30.dp))
                            .background(Color(0xE61A1A1A))
                            .border(1.dp, VaultBorder, RoundedCornerShape(30.dp))
                            .padding(vertical = 8.dp),
                        horizontalArrangement = Arrangement.SpaceEvenly,
                        verticalAlignment = Alignment.CenterVertically
                    ) {
                        NavigationTab.values().forEach { tab ->
                            val isSelected = currentTab == tab
                            Column(
                                horizontalAlignment = Alignment.CenterHorizontally,
                                modifier = Modifier
                                    .clip(RoundedCornerShape(14.dp))
                                    .clickable {
                                        hapticFeedback.performHapticFeedback(HapticFeedbackType.LongPress)
                                        currentTab = tab
                                    }
                                    .padding(horizontal = 18.dp)
                            ) {
                                Box(Modifier.height(9.dp)) {
                                    if (isSelected) {
                                        Box(
                                            Modifier
                                                .size(6.dp)
                                                .align(Alignment.Center)
                                                .background(VaultMint, CircleShape)
                                        )
                                    }
                                }
                                Icon(
                                    imageVector = tab.icon,
                                    contentDescription = tab.title,
                                    tint = if (isSelected) VaultMint else VaultTextMuted,
                                    modifier = Modifier.size(24.dp)
                                )
                                Spacer(Modifier.height(2.dp))
                                Text(
                                    text = tab.title,
                                    style = MaterialTheme.typography.labelSmall,
                                    color = if (isSelected) VaultMint else VaultTextMuted
                                )
                            }
                        }
                    }
                }
            }
        }
    ) { padding ->
        Box(
            modifier = Modifier
                .fillMaxSize()
                .padding(padding)
        ) {
            when (activeScreen) {
                ActiveScreen.SEND -> {
                    SendScreen(
                        wallet = currentWallet,
                        network = selectedNetwork,
                        balance = balance,
                        onBack = { activeScreen = ActiveScreen.HOME },
                        onOpenScanner = { /* Scanner activity launch */ },
                        onPrepareTransaction = { recipient, amount, onPrepared ->
                            viewModel.prepareTransaction(recipient, amount, onPrepared)
                        },
                        onCancelPreparedTransaction = {
                            viewModel.cancelPreparedTransaction()
                        },
                        onSendTransaction = { biometricProof, onComplete ->
                            viewModel.sendTransaction(biometricProof, onComplete)
                        }
                    )
                }
                ActiveScreen.RECEIVE -> {
                    ReceiveScreen(
                        wallet = currentWallet,
                        onBack = { activeScreen = ActiveScreen.HOME }
                    )
                }
                ActiveScreen.HOME -> {
                    Crossfade(
                        targetState = currentTab,
                        animationSpec = tween(durationMillis = 180),
                        label = "tabTransition"
                    ) { tab ->
                    when (tab) {
                        NavigationTab.VAULT -> {
                            VaultHomeScreen(
                                wallet = currentWallet,
                                selectedNetwork = selectedNetwork,
                                balance = balance,
                                isLoadingBalance = isLoadingBalance,
                                priceHistory = priceHistory,
                                recentTransactions = transactions,
                                onSelectNetwork = { viewModel.selectNetwork(it) },
                                onRefresh = { viewModel.refreshBalance(); viewModel.fetchPriceHistory() },
                                onNavigateToSend = { activeScreen = ActiveScreen.SEND },
                                onNavigateToReceive = { activeScreen = ActiveScreen.RECEIVE },
                                onNavigateToScan = { activeScreen = ActiveScreen.SEND },
                                onNavigateToWallets = { currentTab = NavigationTab.WALLETS }
                            )
                        }
                        NavigationTab.WALLETS -> {
                            WalletsScreen(
                                wallets = wallets,
                                selectedNetwork = selectedNetwork,
                                selectedWalletId = selectedWalletId,
                                onSelectWallet = { viewModel.selectWallet(it) },
                                onCreateWallet = { viewModel.createWallet("Vault #${wallets.size + 1}") },
                                onImportWallet = { name, words -> viewModel.importWallet(name, words) },
                                onDeleteWallet = { /* Delete handler */ },
                                onViewMnemonic = { wallet, nonce, proof -> viewModel.getMnemonic(wallet, nonce, proof) },
                                onReDeriveAddresses = { wallet, nonce, proof ->
                                    viewModel.rederiveCrossChainAddresses(wallet, nonce, proof)
                                },
                                onSetImportedEns = { walletId, ensName -> viewModel.setImportedEns(walletId, ensName) }
                            )
                        }
                        NavigationTab.ACTIVITY -> {
                            ActivityScreen(
                                transactions = transactions,
                                selectedNetwork = selectedNetwork,
                                onClearHistory = { viewModel.clearHistory() }
                            )
                        }
                        NavigationTab.SETTINGS -> {
                            SettingsScreen(selectedNetwork = selectedNetwork)
                        }
                    }
                    }
                }
            }
        }
    }
}
