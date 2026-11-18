package com.vaulteth.app

import android.os.Bundle
import androidx.activity.ComponentActivity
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
                val words = secureVault.getMnemonic(wallet.id)
                if (words.isNullOrEmpty()) {
                    wallet.copy(
                        solanaAddress = "",
                        bitcoinAddress = "",
                        addressDerivationVersion = 1
                    )
                } else {
                    val seed = WalletEngine.mnemonicToSeed(words)
                    try {
                        wallet.copy(
                            solanaAddress = WalletEngine.deriveSolanaAddress(seed),
                            bitcoinAddress = WalletEngine.deriveBitcoinAddress(seed),
                            addressDerivationVersion = 1
                        )
                    } finally {
                        seed.fill(0)
                    }
                }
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

    fun getMnemonic(wallet: VaultWallet): List<String>? {
        return secureVault.getMnemonic(wallet.id)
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

    fun sendTransaction(recipient: String, amountEth: String, onResult: (Boolean, String) -> Unit) {
        val currentWallet = _wallets.value.find { it.id == _selectedWalletId.value }
        if (currentWallet == null) {
            onResult(false, "No active vault selected")
            return
        }
        val words = secureVault.getMnemonic(currentWallet.id)
        if (words == null) {
            onResult(false, "Vault private keys not accessible")
            return
        }

        viewModelScope.launch {
            var seedBytes: ByteArray? = null
            var signingKey: ByteArray? = null
            try {
                val rpc = EthereumRPC(_selectedNetwork.value)
                var resolvedTo = recipient
                if (recipient.endsWith(".eth", ignoreCase = true)) {
                    val resolved = rpc.resolveENS(recipient) ?: throw RuntimeException("Could not resolve ENS name")
                    resolvedTo = resolved
                }

                val seed = WalletEngine.mnemonicToSeed(words)
                seedBytes = seed
                val evm = WalletEngine.deriveEVMAddress(seed)
                val privKey = evm.first
                signingKey = privKey

                val nonce = rpc.getTransactionCount(currentWallet.address)
                val valueWei = WalletEngine.ethToWei(amountEth) ?: throw RuntimeException("Invalid amount")
                val gasLimit = BigInteger.valueOf(21000L)

                val signedTx = if (_selectedNetwork.value.id == "bsc") {
                    // BSC uses legacy EIP-155
                    val gasPrice = rpc.getGasPrice()
                    WalletEngine.signLegacy(
                        chainId = _selectedNetwork.value.chainId,
                        nonce = nonce,
                        gasPrice = gasPrice,
                        gasLimit = gasLimit,
                        to = resolvedTo,
                        value = valueWei,
                        data = ByteArray(0),
                        privateKey = privKey
                    )
                } else {
                    // Standard EVM EIP-1559
                    val baseFee = rpc.getLatestBaseFee() ?: BigInteger.valueOf(20_000_000_000L)
                    val priorityFee = rpc.getMaxPriorityFeePerGas()
                    val maxFee = baseFee.multiply(BigInteger.valueOf(2)).add(priorityFee)
                    WalletEngine.signEIP1559(
                        chainId = _selectedNetwork.value.chainId,
                        nonce = nonce,
                        maxPriorityFeePerGas = priorityFee,
                        maxFeePerGas = maxFee,
                        gasLimit = gasLimit,
                        to = resolvedTo,
                        value = valueWei,
                        data = ByteArray(0),
                        privateKey = privKey
                    )
                }

                val txHash = rpc.sendRawTransaction(signedTx)
                val newTx = SentTransaction(
                    hash = txHash,
                    recipient = resolvedTo,
                    amount = amountEth,
                    networkName = _selectedNetwork.value.name,
                    status = TransactionStatus.PENDING
                )
                val updatedTxs = listOf(newTx) + _transactions.value
                _transactions.value = updatedTxs
                secureVault.saveTransactions(updatedTxs)

                refreshBalance()
                onResult(true, txHash)
            } catch (e: Exception) {
                onResult(false, e.message ?: "Transaction broadcast failed")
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

class MainActivity : ComponentActivity() {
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
                        onSendTransaction = { recipient, amount, onComplete ->
                            viewModel.sendTransaction(recipient, amount, onComplete)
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
                                onViewMnemonic = { viewModel.getMnemonic(it) },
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
