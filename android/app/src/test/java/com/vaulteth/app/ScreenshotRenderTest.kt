package com.vaulteth.app

import androidx.compose.ui.test.junit4.createComposeRule
import androidx.compose.ui.test.onRoot
import com.github.takahirom.roborazzi.captureRoboImage
import com.vaulteth.app.core.BlockchainNetwork
import com.vaulteth.app.core.SentTransaction
import com.vaulteth.app.core.TransactionStatus
import com.vaulteth.app.core.VaultWallet
import com.vaulteth.app.ui.screens.ActivityScreen
import com.vaulteth.app.ui.screens.ReceiveScreen
import com.vaulteth.app.ui.screens.SendScreen
import com.vaulteth.app.ui.screens.SettingsScreen
import com.vaulteth.app.ui.screens.VaultHomeScreen
import com.vaulteth.app.ui.screens.WalletsScreen
import com.vaulteth.app.ui.theme.VaultETHTheme
import org.junit.Rule
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.annotation.Config
import org.robolectric.annotation.GraphicsMode

/**
 * Renders the real Jetpack Compose screens headlessly (Robolectric native graphics +
 * Roborazzi) so the README/Store artwork comes from the shipping UI code rather than
 * a hand-drawn mockup. Output: PNGs under app/screenshots
 */
@RunWith(RobolectricTestRunner::class)
@GraphicsMode(GraphicsMode.Mode.NATIVE)
@Config(sdk = [34], qualifiers = "w390dp-h844dp-xxhdpi")
class ScreenshotRenderTest {

    @get:Rule
    val compose = createComposeRule()

    private val wallet = VaultWallet(
        id = "demo-wallet",
        name = "Main Vault",
        address = "0x9858EfFD232B4033E47d90003D41Da465A2B6c94",
        solanaAddress = "7xKXtg2CW87d97TXJSDpbD5jBkheTqA83TZRuJosgAsU",
        bitcoinAddress = "bc1qar0srrr7xfkvy5l643lydnw9re59gtzzwf5mdq",
        isBackedUp = true,
        importedEnsName = "ganiyu.eth"
    )

    private val transactions = listOf(
        SentTransaction(hash = "0x9f2c41d0e6a5f0b1c2d3e4f50617283940a1b2c3d4e5f60718293a4b5c6d7e8f", recipient = "0x1F98431c8aD98523631AE4a59f267346ea31F984", amount = "0.4821", networkName = "Ethereum Mainnet", status = TransactionStatus.CONFIRMED, timestamp = 1_760_500_000_000),
        SentTransaction(hash = "0x4b8a2f0c9d1e3a5b7c9d0e1f2a3b4c5d6e7f8091a2b3c4d5e6f708192a3b4c5d", recipient = "0xA0b86991c6218b36c1d19D4a2e9Eb0cE3606eB48", amount = "140.00", networkName = "Ethereum Mainnet", status = TransactionStatus.CONFIRMED, timestamp = 1_760_400_000_000),
        SentTransaction(hash = "0x7c3d5e7f9a1b3c5d7e9f1a3b5c7d9e1f3a5b7c9d1e3f5a7b9c1d3e5f7a9b1c3d", recipient = "0x2260FAC5E5542a773Aa44fBCfeDf7C193bc2C599", amount = "0.0125", networkName = "Base", status = TransactionStatus.PENDING, timestamp = 1_760_300_000_000),
        SentTransaction(hash = "0x1a2b3c4d5e6f708192a3b4c5d6e7f8091a2b3c4d5e6f708192a3b4c5d6e7f809", recipient = "0x6B175474E89094C44Da98b954EedeAC495271d0F", amount = "25.00", networkName = "Arbitrum One", status = TransactionStatus.CONFIRMED, timestamp = 1_760_200_000_000)
    )

    private val sparkline: List<Double> = List(48) { index ->
        1.0 + kotlin.math.sin(index / 4.0) * 0.22 + index * 0.006
    }

    private fun capture(name: String, content: @androidx.compose.runtime.Composable () -> Unit) {
        compose.setContent { VaultETHTheme { content() } }
        compose.onRoot().captureRoboImage("screenshots/$name.png")
    }

    @Test
    fun vaultHome() = capture("01-vault-home") {
        VaultHomeScreen(
            wallet = wallet,
            selectedNetwork = BlockchainNetwork.Companion.Ethereum,
            balance = "4.8214",
            isLoadingBalance = false,
            priceHistory = sparkline,
            recentTransactions = transactions,
            onSelectNetwork = {},
            onRefresh = {},
            onNavigateToSend = {},
            onNavigateToReceive = {},
            onNavigateToScan = {},
            onNavigateToWallets = {}
        )
    }

    @Test
    fun wallets() = capture("02-wallets") {
        WalletsScreen(
            wallets = listOf(wallet, wallet.copy(id = "second", name = "Trading Vault", address = "0x8Ba1f109551bD432803012645Ac136ddd64DBA72", isBackedUp = false, importedEnsName = null)),
            selectedNetwork = BlockchainNetwork.Companion.Ethereum,
            selectedWalletId = wallet.id,
            onSelectWallet = {},
            onCreateWallet = {},
            onImportWallet = { _, _ -> },
            onDeleteWallet = {},
            onViewMnemonic = { _, _, _ -> null },
            onReDeriveAddresses = { _, _, _ -> false }
        )
    }

    @Test
    fun activity() = capture("03-activity") {
        ActivityScreen(
            transactions = transactions,
            selectedNetwork = BlockchainNetwork.Companion.Ethereum,
            onClearHistory = {}
        )
    }

    @Test
    fun settings() = capture("04-settings") {
        SettingsScreen(selectedNetwork = BlockchainNetwork.Companion.Ethereum)
    }

    @Test
    fun send() = capture("05-send") {
        SendScreen(
            wallet = wallet,
            network = BlockchainNetwork.Companion.Ethereum,
            balance = "4.8214",
            onBack = {},
            onOpenScanner = {},
            onPrepareTransaction = { _, _, _ -> },
            onCancelPreparedTransaction = {},
            onSendTransaction = { _, _ -> }
        )
    }

    @Test
    fun receive() = capture("06-receive") {
        ReceiveScreen(wallet = wallet, onBack = {})
    }
}

