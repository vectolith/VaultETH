import SwiftUI
import UIKit

struct RootView: View {
    @EnvironmentObject private var store: WalletStore
    @State private var selectedTab: VaultTab = ScreenshotMode.initialTab
    @AppStorage("vault_discreet_mode") private var isDiscreetMode = false

    enum VaultTab: Int, CaseIterable, Identifiable {
        case home = 0
        case activity = 1
        case settings = 2

        var id: Int { rawValue }
    }
    var body: some View {
        VStack(spacing: 0) {
            ZStack {
                NavigationStack { HomeView(selectedTab: $selectedTab, isDiscreetMode: $isDiscreetMode) }
                    .opacity(selectedTab == .home ? 1 : 0)
                    .allowsHitTesting(selectedTab == .home)
                NavigationStack { TransactionHistoryView() }
                    .opacity(selectedTab == .activity ? 1 : 0)
                    .allowsHitTesting(selectedTab == .activity)
                NavigationStack { SettingsView() }
                    .opacity(selectedTab == .settings ? 1 : 0)
                    .allowsHitTesting(selectedTab == .settings)
            }
            .animation(.easeInOut(duration: 0.18), value: selectedTab)

            vaultTabBar
        }
        .tint(.vaultMint)
        .overlay {
            if store.accounts.isEmpty {
                WelcomeView()
                    .background(VaultCarbonBackground().ignoresSafeArea())
            }
        }
    }

    private var vaultTabBar: some View {
        HStack(spacing: 0) {
            tabButton(.home, "Wallet", active: "wallet.pass.fill", inactive: "wallet.pass")
            tabButton(.activity, "Activity", active: "clock.arrow.circlepath", inactive: "clock")
            tabButton(.settings, "Settings", active: "gearshape.fill", inactive: "gearshape")
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 9)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 30, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 30, style: .continuous)
                .strokeBorder(Color.white.opacity(0.12), lineWidth: 1)
        )
        .shadow(color: Color.black.opacity(0.55), radius: 22, x: 0, y: 10)
        .padding(.horizontal, 14)
        .padding(.top, 8)
        .padding(.bottom, 8)
    }

    private func tabButton(_ tab: VaultTab, _ title: String, active: String, inactive: String) -> some View {
        Button {
            UISelectionFeedbackGenerator().selectionChanged()
            selectedTab = tab
        } label: {
            VStack(spacing: 4) {
                Circle()
                    .fill(Color.vaultMint)
                    .frame(width: 5, height: 5)
                    .shadow(color: Color.vaultMint.opacity(0.85), radius: 4)
                    .opacity(selectedTab == tab ? 1 : 0)
                Image(systemName: selectedTab == tab ? active : inactive)
                    .font(.system(size: 19))
                Text(title)
                    .font(.system(size: 10, weight: .semibold))
            }
            .foregroundStyle(selectedTab == tab ? Color.vaultMint : Color.vaultTextDim)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 5)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(title)
        .accessibilityAddTraits(selectedTab == tab ? .isSelected : [])
    }
}

// MARK: - Pulsing Alert Badge Component

struct PulsingAlertBadge: View {
    @State private var isPulsing = false

    var body: some View {
        ZStack {
            Circle()
                .fill(Color.vaultMint)
                .frame(width: 8, height: 8)
                .scaleEffect(isPulsing ? 1.6 : 1.0)
                .opacity(isPulsing ? 0.25 : 0.9)
                .animation(Animation.easeInOut(duration: 1.1).repeatForever(autoreverses: true), value: isPulsing)

            Circle()
                .fill(Color.vaultMint)
                .frame(width: 7, height: 7)
        }
        .onAppear {
            isPulsing = true
        }
    }
}

// MARK: - Home / Vault Cockpit

// MARK: - Home / Wallet Cockpit (Spec 01: Wallet Home)

struct HomeView: View {
    @EnvironmentObject private var store: WalletStore
    @Binding var selectedTab: RootView.VaultTab
    @Binding var isDiscreetMode: Bool

    @State private var showAddAsset = false
    @State private var showSendSheet = false
    @State private var sendInitialRecipient = ""
    @State private var sendInitialAmount = ""
    @State private var showReceiveSheet = false
    @State private var showBuySheet = false
    @State private var showSwapSheet = false
    @State private var showScanner = false
    @State private var showAlertsSheet = false
    @State private var showWalletsSheet = false
    @State private var showAssetsSheet = false
    @State private var selectedTokenForDetail: TokenAsset? = nil
    @State private var chartRange: ChartRange = .d1

    enum ChartRange: String, CaseIterable {
        case d1 = "1D", w1 = "1W", m1 = "1M", y1 = "1Y", all = "ALL"
    }

    private func refreshWalletData() async {
        await store.refreshBalance()
        await store.refreshHeroSparkline()
        if store.selectedNetwork.chainID == 1 {
            await store.refreshENS()
        }
        await store.refreshPendingTransactions()
    }

    /// Demo series for the selected range; 1D uses the live oracle sparkline.
    private static func synth(_ n: Int, _ amp: Double) -> [Double] {
        var out: [Double] = []
        out.reserveCapacity(n)
        for i in 0..<n {
            let t = Double(i)
            out.append(1.0 + sin(t / 4.5) * amp + t * 0.004)
        }
        return out
    }

    private var chartSeries: [Double] {
        switch chartRange {
        case .d1: return store.heroSparkline.isEmpty ? HomeView.synth(48, 0.06) : store.heroSparkline
        case .w1: return HomeView.synth(56, 0.10)
        case .m1: return HomeView.synth(64, 0.16)
        case .y1: return HomeView.synth(72, 0.38)
        case .all: return HomeView.synth(84, 0.85)
        }
    }

    private var formattedTodayChange: String {
        if chartRange == .d1 && !store.heroSparkline.isEmpty {
            return "ETH price trend · not portfolio performance"
        }
        return "Illustrative trend · not live portfolio performance"
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 18) {
                walletHeader

                if let alert = store.activeBannerAlert {
                    priceAlertBanner(alert: alert)
                }

                Text("DEMO PORTFOLIO · sample holdings and USD values are not your wallet balance")
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 8)

                balanceCard
                quickActions
                assetsSection

                Text("DEMO DATA: sample prices and holdings shown for demonstration — not live market data or your wallet balance.")
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 8)
            }
            .padding(.horizontal, 18)
            .padding(.vertical, 14)
        }
        .background(VaultCarbonBackground().ignoresSafeArea())
        .refreshable { await refreshWalletData() }
        .task { await refreshWalletData() }
        .task {
            ScreenshotMode.presentSheet { screen in
                switch screen {
                case "send": showSendSheet = true
                case "receive": showReceiveSheet = true
                case "buy", "buy-payment", "buy-review": showBuySheet = true
                case "swap", "swap-review": showSwapSheet = true
                case "addasset": showAddAsset = true
                case "wallets": showWalletsSheet = true
                case "assets": showAssetsSheet = true
                default: break
                }
            }
        }
        .sheet(isPresented: $showAlertsSheet) {
            NavigationStack { PriceAlertsSheet() }
        }
        .sheet(isPresented: $showAddAsset) {
            NavigationStack { AddAssetView() }
        }
        .sheet(isPresented: $showSendSheet) {
            NavigationStack {
                SendView(initialRecipient: sendInitialRecipient, initialAmount: sendInitialAmount)
            }
        }
        .sheet(isPresented: $showReceiveSheet) {
            NavigationStack { ReceiveView() }
        }
        .sheet(isPresented: $showBuySheet) {
            NavigationStack { BuyFlowView(initialStage: ScreenshotMode.buyStage) }
        }
        .sheet(isPresented: $showSwapSheet) {
            NavigationStack { SwapFlowView(initialStage: ScreenshotMode.swapStage) }
        }
        .sheet(isPresented: $showWalletsSheet) {
            NavigationStack { WalletsView(onClose: { showWalletsSheet = false }) }
        }
        .sheet(isPresented: $showAssetsSheet) {
            NavigationStack { AssetsView() }
        }
        .sheet(item: $selectedTokenForDetail) { token in
            NavigationStack { TokenDetailSheet(token: token) }
        }
        .sheet(isPresented: $showScanner) {
            QRScannerView { scanned in
                let parsed = WalletEngine.parsePaymentURI(scanned)
                sendInitialRecipient = parsed.recipient
                sendInitialAmount = parsed.amountETH ?? ""
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
                    showSendSheet = true
                }
            }
        }
    }

    // MARK: Spec 01 header: "Wallet" + account subtext, tap to switch wallets

    private var walletHeader: some View {
        HStack(alignment: .center, spacing: 12) {
            Button {
                showWalletsSheet = true
            } label: {
                VStack(alignment: .leading, spacing: 4) {
                    (Text("Wallet").foregroundStyle(.primary) + Text(".").foregroundStyle(Color.vaultMint))
                        .font(.system(size: 32, weight: .heavy, design: .rounded))

                    HStack(spacing: 5) {
                        Image(systemName: store.selectedAccount?.backedUp == true ? "checkmark.shield.fill" : "shield")
                            .font(.caption2)
                            .foregroundStyle(store.selectedAccount?.backedUp == true ? Color.vaultMint : Color.vaultAmber)
                        Text(walletSubtext)
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(.secondary)
                    }
                }
            }
            .buttonStyle(PressableStyle())
            .accessibilityIdentifier("home-wallet-switcher")

            Spacer()

            Button {
                withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                    isDiscreetMode.toggle()
                }
            } label: {
                Image(systemName: isDiscreetMode ? "eye.slash.fill" : "eye.fill")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(isDiscreetMode ? Color.vaultAmber : Color.secondary)
            }
            .buttonStyle(PressableStyle())

            Button {
                showAlertsSheet = true
            } label: {
                ZStack(alignment: .topTrailing) {
                    Image(systemName: "bell.fill")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(store.activeBannerAlert != nil ? Color.vaultMint : Color.secondary)
                    if store.priceAlerts.contains(where: { $0.isEnabled }) {
                        PulsingAlertBadge()
                            .offset(x: 4, y: -4)
                    }
                }
            }
            .buttonStyle(PressableStyle())

            Button {
                showScanner = true
            } label: {
                Image(systemName: "qrcode.viewfinder")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(Color.vaultMint)
            }
            .buttonStyle(PressableStyle())
        }
        .padding(.top, 2)
    }

    private var walletSubtext: String {
        guard let account = store.selectedAccount else { return "No wallet" }
        return account.backedUp ? "\(account.name) - Backed up" : "\(account.name) - Not backed up"
    }

    // MARK: Spec 01 balance card: TOTAL BALANCE, % badge, today change, chart, range pills

    private var balanceCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("TOTAL BALANCE")
                .font(.caption2.weight(.bold))
                .tracking(1.2)
                .textCase(.uppercase)
                .foregroundStyle(.secondary)

            if isDiscreetMode {
                Text("••••••••")
                    .font(.system(size: 38, weight: .heavy, design: .monospaced))
                    .foregroundStyle(Color.vaultMint)
            } else {
                Text(store.formattedTotalPortfolioUSD)
                    .font(.system(size: 38, weight: .heavy, design: .monospaced))
                    .minimumScaleFactor(0.4)
                    .lineLimit(1)
                    .contentTransition(.numericText())
                    .animation(.easeInOut(duration: 0.45), value: store.formattedTotalPortfolioUSD)
            }

            HStack(spacing: 10) {
                HStack(spacing: 3) {
                    Image(systemName: portfolioChangePct >= 0 ? "arrow.up.right" : "arrow.down.right")
                    Text(String(format: "%+.2f%%", portfolioChangePct))
                }
                .font(.caption.bold().monospaced())
                .foregroundStyle(portfolioChangePct >= 0 ? Color.vaultMint : Color.vaultDanger)
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background((portfolioChangePct >= 0 ? Color.vaultMint : Color.vaultDanger).opacity(0.15), in: Capsule())
                .overlay(
                    Capsule().strokeBorder((portfolioChangePct >= 0 ? Color.vaultMint : Color.vaultDanger).opacity(0.35), lineWidth: 0.5)
                )

                Text(formattedTodayChange)
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(.secondary)
            }

            if !isDiscreetMode {
                SparklineView(points: chartSeries)
                    .frame(height: 64)
                    .padding(.vertical, 2)
            }

            HStack(spacing: 6) {
                ForEach(ChartRange.allCases, id: \.rawValue) { range in
                    rangePill(range)
                }
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .vaultGlass(cornerRadius: 22)
    }

    private func rangePill(_ range: ChartRange) -> some View {
        let selected = chartRange == range
        return Button {
            withAnimation(.easeInOut(duration: 0.2)) { chartRange = range }
        } label: {
            Text(range.rawValue)
                .font(.caption2.weight(.bold).monospaced())
                .foregroundStyle(selected ? Color.black : .secondary)
                .padding(.horizontal, 13)
                .padding(.vertical, 6)
                .background(Capsule().fill(selected ? Color.vaultMint : Color.white.opacity(0.06)))
                .overlay(Capsule().strokeBorder(Color.vaultBorder, lineWidth: 0.5))
        }
        .buttonStyle(.plain)
    }

    // MARK: Spec 01 actions: circular Send / Receive / Buy / Swap

    private var quickActions: some View {
        HStack(spacing: 0) {
            quickAction("Send", "arrow.up.right") {
                sendInitialRecipient = ""
                sendInitialAmount = ""
                showSendSheet = true
            }
            quickAction("Receive", "arrow.down.left") {
                showReceiveSheet = true
            }
            quickAction("Buy", "plus") {
                showBuySheet = true
            }
            quickAction("Swap", "arrow.triangle.2.circlepath") {
                showSwapSheet = true
            }
        }
    }

    private func quickAction(_ title: String, _ icon: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 8) {
                Image(systemName: icon)
                    .font(.system(size: 19, weight: .semibold))
                    .foregroundStyle(.primary)
                    .frame(width: 56, height: 56)
                    .background(Circle().fill(Color.white.opacity(0.07)))
                    .overlay(Circle().strokeBorder(Color.vaultBorder, lineWidth: 1))
                Text(title)
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(.primary)
            }
            .frame(maxWidth: .infinity)
        }
        .buttonStyle(PressableStyle())
    }

    // MARK: Spec 01 assets: logo, name, network, USD + coin balance, % change

    private var assetsSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Button {
                showAssetsSheet = true
            } label: {
                HStack(spacing: 6) {
                    Text("Assets")
                        .font(.headline.weight(.bold))
                    Image(systemName: "chevron.right")
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(.secondary)
                    Spacer()
                    Text("Add")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(Color.vaultMint)
                }
                .padding(.horizontal, 4)
            }
            .buttonStyle(PressableStyle())

            VStack(spacing: 0) {
                ForEach(Array(store.tokens.enumerated()), id: \.element.id) { index, token in
                    Button {
                        selectedTokenForDetail = token
                    } label: {
                        AssetRow(token: token, discreet: isDiscreetMode)
                    }
                    .buttonStyle(PressableStyle())

                    if index < store.tokens.count - 1 {
                        Rectangle()
                            .fill(Color.white.opacity(0.06))
                            .frame(height: 1)
                            .padding(.leading, 64)
                    }
                }
            }
            .vaultGlass(cornerRadius: 20, specularBorder: false)
        }
    }

    // MARK: Price alert banner (kept from previous design)

    private func priceAlertBanner(alert: PriceAlertItem) -> some View {
        HStack(spacing: 10) {
            Image(systemName: "bell.badge.fill")
                .font(.system(size: 12))
                .foregroundStyle(Color.vaultMint)

            TokenIconView(symbol: alert.symbol, accentHex: "#627EEA", size: 20)

            Text("\(alert.symbol) \(alert.condition == .above ? "rose above" : "dropped below") \(alert.formattedTarget)")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.primary)
                .lineLimit(1)

            Spacer(minLength: 4)

            Button {
                withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
                    store.dismissBannerAlert()
                }
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(.secondary)
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(Color.vaultSurfaceElevated))
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .strokeBorder(Color.vaultMint.opacity(0.35), lineWidth: 1)
        )
    }
}

struct NetworkPickerSheet: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var store: WalletStore
    @State private var showAddCustom = false

    var body: some View {
        List {
            Section("Supported Blockchains") {
                ForEach(store.supportedNetworks) { net in
                    Button {
                        store.selectNetwork(net)
                        dismiss()
                    } label: {
                        HStack(spacing: 12) {
                            Circle()
                                .fill(Color(hex: net.accentColorHex))
                                .frame(width: 12, height: 12)

                            VStack(alignment: .leading, spacing: 2) {
                                HStack(spacing: 6) {
                                    Text(net.name)
                                        .font(.headline)
                                        .foregroundStyle(.primary)

                                    if net.isTestnet {
                                        Text("Testnet")
                                            .font(.caption2.bold())
                                            .foregroundStyle(.orange)
                                            .padding(.horizontal, 6)
                                            .padding(.vertical, 2)
                                            .background(Color.orange.opacity(0.12), in: Capsule())
                                    }
                                }

                                Text("Native Currency: \(net.symbol) • Chain ID: \(net.chainID)")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }

                            Spacer()

                            if net.id == store.selectedNetwork.id {
                                Image(systemName: "checkmark.circle.fill")
                                    .foregroundStyle(Color.vaultMint)
                            }
                        }
                    }
                }
            }

            Section {
                Button {
                    showAddCustom = true
                } label: {
                    Label("Add Custom EVM Chain", systemImage: "plus.circle.fill")
                        .foregroundStyle(Color.vaultMint)
                }
            }
        }
        .navigationTitle("Select Blockchain")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button("Done") { dismiss() }
            }
        }
        .sheet(isPresented: $showAddCustom) {
            NavigationStack { AddCustomNetworkSheet() }
        }
    }
}

struct AddCustomNetworkSheet: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var store: WalletStore

    @State private var name = ""
    @State private var chainID = ""
    @State private var symbol = ""
    @State private var rpcURL = ""
    @State private var explorerURL = ""
    @State private var errorMessage: String?

    var body: some View {
        Form {
            Section("Network Details") {
                TextField("Network Name (e.g. Scroll, Blast)", text: $name)
                TextField("Chain ID (e.g. 534352, 81457)", text: $chainID)
                    .keyboardType(.numberPad)
                TextField("Currency Symbol (e.g. ETH, BLAST)", text: $symbol)
                TextField("RPC URL (https://...)", text: $rpcURL)
                    .keyboardType(.URL)
                    .autocorrectionDisabled()
                    .textInputAutocapitalization(.never)
                TextField("Block Explorer URL (Optional)", text: $explorerURL)
                    .keyboardType(.URL)
                    .autocorrectionDisabled()
                    .textInputAutocapitalization(.never)
            }

            if let errorMessage {
                Text(errorMessage).foregroundStyle(.red).font(.caption)
            }

            Button("Add & Switch Network") {
                guard let id = UInt64(chainID), !name.isEmpty, !symbol.isEmpty, !rpcURL.isEmpty else {
                    errorMessage = "Please enter valid network information."
                    return
                }
                store.addCustomNetwork(name: name, chainID: id, symbol: symbol, rpcURL: rpcURL, explorerURL: explorerURL)
                dismiss()
            }
            .disabled(name.isEmpty || chainID.isEmpty || symbol.isEmpty || rpcURL.isEmpty)
        }
        .navigationTitle("Add EVM Network")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button("Cancel") { dismiss() }
            }
        }
    }
}

// MARK: - Settings View

// MARK: - Settings (Spec 09)

struct SettingsView: View {
    @EnvironmentObject private var store: WalletStore
    @State private var showNetworkPicker = false
    @State private var showENSManager = false
    @State private var showPrivacyPolicy = false
    @State private var showSupportFAQ = false
    @State private var viewingRecoveryPhraseFor: WalletAccount?

    private var version: String {
        let v = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0.0"
        let b = Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "1"
        return "\(v) (\(b))"
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                VaultHeader(title: "Settings")

                groupLabel("WALLET")
                VStack(spacing: 0) {
                    Button {
                        showNetworkPicker = true
                    } label: {
                        settingsRow(
                            icon: "globe",
                            tint: Color(hex: store.selectedNetwork.accentColorHex),
                            title: "Network",
                            subtitle: store.selectedNetwork.name,
                            badge: nil
                        )
                    }
                    .buttonStyle(PressableStyle())

                    settingsDivider

                    Button {
                        if let account = store.selectedAccount {
                            viewingRecoveryPhraseFor = account
                        }
                    } label: {
                        settingsRow(
                            icon: "checkmark.shield",
                            tint: .vaultMint,
                            title: "Backup & recovery",
                            subtitle: "Your recovery phrase",
                            badge: store.selectedAccount?.backedUp == true ? "Done" : nil
                        )
                    }
                    .buttonStyle(PressableStyle())

                    settingsDivider

                    settingsRow(
                        icon: "faceid",
                        tint: .vaultMint,
                        title: "Security",
                        subtitle: "Keys sealed behind Face ID",
                        badge: "Face ID",
                        chevron: false
                    )
                }
                .vaultGlass(cornerRadius: 20, specularBorder: false)

                groupLabel("ABOUT")
                VStack(spacing: 0) {
                    Button {
                        showPrivacyPolicy = true
                    } label: {
                        settingsRow(icon: "hand.raised", tint: .secondary, title: "Privacy policy", subtitle: "", badge: nil)
                    }
                    .buttonStyle(PressableStyle())

                    settingsDivider

                    Button {
                        showSupportFAQ = true
                    } label: {
                        settingsRow(icon: "questionmark.circle", tint: .secondary, title: "Help & support", subtitle: "", badge: nil)
                    }
                    .buttonStyle(PressableStyle())
                }
                .vaultGlass(cornerRadius: 20, specularBorder: false)

                groupLabel("FOR ADVANCED USERS")
                VStack(spacing: 0) {
                    Button {
                        showENSManager = true
                    } label: {
                        settingsRow(
                            icon: "at",
                            tint: .vaultMint,
                            title: "Buy or Import ENS (.eth)",
                            subtitle: store.selectedENSName ?? "Register a .eth name or bind existing ENS",
                            badge: nil
                        )
                    }
                    .buttonStyle(PressableStyle())

                    settingsDivider

                    Button {
                        Task { await store.refreshBalance() }
                    } label: {
                        settingsRow(icon: "bolt.horizontal", tint: .vaultAmber, title: "Test RPC Latency & Sync", subtitle: "", badge: nil)
                    }
                    .buttonStyle(PressableStyle())
                }
                .vaultGlass(cornerRadius: 20, specularBorder: false)

                Text("VaultETH v\(version)")
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
                    .padding(.top, 6)
            }
            .padding(.horizontal, 18)
            .padding(.vertical, 12)
        }
        .background(VaultCarbonBackground().ignoresSafeArea())
        .toolbar(.hidden, for: .navigationBar)
        .sheet(isPresented: $showNetworkPicker) {
            NavigationStack { NetworkPickerSheet() }
        }
        .sheet(isPresented: $showENSManager) {
            if let account = store.selectedAccount {
                ENSManagerView(account: account)
            }
        }
        .sheet(isPresented: $showPrivacyPolicy) {
            NavigationStack { InAppPrivacyPolicySheet() }
        }
        .sheet(isPresented: $showSupportFAQ) {
            NavigationStack { InAppSupportFAQSheet() }
        }
        .sheet(item: $viewingRecoveryPhraseFor) { account in
            NavigationStack { RecoveryPhraseView(account: account) }
        }
    }

    private func groupLabel(_ text: String) -> some View {
        Text(text)
            .font(.caption2.weight(.bold))
            .tracking(1.4)
            .foregroundStyle(.secondary)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 4)
    }

    private var settingsDivider: some View {
        Rectangle()
            .fill(Color.white.opacity(0.06))
            .frame(height: 1)
            .padding(.leading, 62)
    }

    private func settingsRow(icon: String,
                             tint: Color,
                             title: String,
                             subtitle: String,
                             badge: String?,
                             chevron: Bool = true) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(tint)
                .frame(width: 34, height: 34)
                .background(Circle().fill(tint.opacity(0.12)))
                .overlay(Circle().strokeBorder(tint.opacity(0.35), lineWidth: 1))

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.primary)
                if !subtitle.isEmpty {
                    Text(subtitle)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }

            Spacer()

            if let badge {
                Text(badge)
                    .font(.caption2.weight(.bold))
                    .foregroundStyle(tint)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(tint.opacity(0.12), in: Capsule())
                    .overlay(Capsule().strokeBorder(tint.opacity(0.35), lineWidth: 0.5))
            }

            if chevron {
                Image(systemName: "chevron.right")
                    .font(.caption2.weight(.bold))
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .contentShape(Rectangle())
    }
}

struct InAppPrivacyPolicySheet: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text("Privacy Policy for VaultETH")
                    .font(.title2.bold())
                Text("Developer: Vectolith • Updated November 2026")
                    .font(.caption)
                    .foregroundStyle(.secondary)

                Divider()

                Group {
                    Text("1. Local Wallet Data")
                        .font(.headline)
                    Text("Wallet metadata, public addresses, preferences, and transaction history are stored locally. Recovery phrases and private keys are protected by iOS Keychain controls and are not sent to Vectolith servers or RPC providers.")
                        .font(.body)
                        .foregroundStyle(.secondary)

                    Text("2. Blockchain RPC Providers")
                        .font(.headline)
                    Text("VaultETH sends HTTPS JSON-RPC requests to read balances, resolve names, estimate fees, and broadcast signed transactions. The selected provider can receive your IP address, public wallet and contract addresses, RPC methods and parameters, request timestamps, and signed transaction data. Providers do not receive your recovery phrase or private key.")
                        .font(.body)
                        .foregroundStyle(.secondary)

                    Text("3. Analytics and Third Parties")
                        .font(.headline)
                    Text("The current app codebase does not include analytics or advertising SDKs. RPC providers and external blockchain services operate independently and apply their own privacy and retention policies.")
                        .font(.body)
                        .foregroundStyle(.secondary)

                    Text("4. Public Ledger Notice")
                        .font(.headline)
                    Text("Transactions broadcast to public blockchains may permanently expose sender and recipient addresses, assets, amounts, fees, and contract interactions. Vectolith cannot remove confirmed blockchain records.")
                        .font(.body)
                        .foregroundStyle(.secondary)
                }
            }
            .padding()
        }
        .navigationTitle("Privacy Policy")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button("Done") { dismiss() }
            }
        }
    }
}

// MARK: - In-App Support & FAQ Sheet

struct InAppSupportFAQSheet: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                Text("VaultETH Support & Assistance")
                    .font(.title2.bold())
                Text("Developed by vault.")
                    .font(.caption)
                    .foregroundStyle(.secondary)

                Divider()

                FAQItemView(
                    question: "What does 'non-custodial' mean?",
                    answer: "Non-custodial means you, and only you, own and control the cryptographic keys to your wallet. VaultETH never has access to your funds, private keys, or recovery phrase."
                )

                FAQItemView(
                    question: "Can anyone recover my wallet if I lose my 12-word phrase?",
                    answer: "No. Your recovery phrase is generated directly on your device in the iOS Secure Enclave. It is never sent to any server. If you lose your phrase and delete the app, no one (including the developer) can restore your wallet. Always store your phrase safely offline."
                )

                FAQItemView(
                    question: "Does VaultETH charge transaction fees?",
                    answer: "Zero fees. 100% of the network gas fee is paid directly to decentralized validators on-chain."
                )

                FAQItemView(
                    question: "Why is Face ID or Passcode required?",
                    answer: "iOS Keychain uses your biometric presence to protect your recovery phrase from unauthorized access. Every time you reveal keys or sign a transfer, iOS prompts for your authentication."
                )
            }
            .padding()
        }
        .navigationTitle("Support & FAQ")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button("Done") { dismiss() }
            }
        }
    }
}

struct FAQItemView: View {
    let question: String
    let answer: String

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(question)
                .font(.headline)
            Text(answer)
                .font(.body)
                .foregroundStyle(.secondary)
        }
    }
}

// MARK: - Welcome View (First Launch Experience)

// MARK: - First Run (Spec 10)

struct WelcomeView: View {
    @State private var showAdd = false

    var body: some View {
        VStack(spacing: 24) {
            Spacer()

            ZStack {
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [Color.vaultMint.opacity(0.28), Color.vaultMint.opacity(0.06), .clear],
                            center: .center,
                            startRadius: 0,
                            endRadius: 130
                        )
                    )
                    .frame(width: 240, height: 240)

                Image(systemName: "checkmark.shield.fill")
                    .font(.system(size: 84))
                    .foregroundStyle(
                        LinearGradient(
                            colors: [Color.vaultMint, Color.vaultMint.opacity(0.75)],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
            }

            VStack(spacing: 10) {
                Text("Your coins. Your keys.")
                    .font(.system(size: 32, weight: .bold, design: .rounded))
                    .multilineTextAlignment(.center)

                Text("No account. No email. Nothing leaves your phone.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 32)
            }

            Spacer()

            VStack(spacing: 14) {
                Button {
                    showAdd = true
                } label: {
                    Text("Create a wallet")
                        .font(.headline)
                        .foregroundStyle(Color.black)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                        .background(
                            RoundedRectangle(cornerRadius: 22, style: .continuous)
                                .fill(
                                    LinearGradient(
                                        colors: [Color.vaultMint, Color(red: 0, green: 0.78, blue: 0.40)],
                                        startPoint: .top, endPoint: .bottom
                                    )
                                )
                        )
                        .shadow(color: Color.vaultMint.opacity(0.30), radius: 16, x: 0, y: 6)
                }
                .buttonStyle(PressableStyle())

                Button {
                    showAdd = true
                } label: {
                    Text("Import an existing wallet")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.secondary)
                }
                .buttonStyle(PressableStyle())
            }
            .padding(.horizontal, 24)
            .padding(.bottom, 28)
        }
        .background(VaultCarbonBackground().ignoresSafeArea())
        .sheet(isPresented: $showAdd) {
            AddWalletView()
        }
    }
}

struct TokenDetailSheet: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var store: WalletStore
    let token: TokenAsset

    @State private var selectedTimeframe = "1D"
    @State private var chartPoints: [Double] = []
    @State private var chartLoading = false

    private var timeframeDays: Int {
        switch selectedTimeframe {
        case "1D": return 1
        case "1W": return 7
        case "1M": return 30
        case "1Y": return 365
        default: return 365
        }
    }

    private func loadChart() async {
        chartLoading = true
        defer { chartLoading = false }
        if let points = await PriceHistory.fetch(coinID: PriceHistory.coinID(for: token.symbol), days: timeframeDays) {
            chartPoints = points
        } else {
            chartPoints = []
        }
    }
    @State private var showSend = false
    @State private var showReceive = false

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                // Token Hero Header
                VStack(spacing: 6) {
                    TokenIconView(symbol: token.symbol, accentHex: token.accentHex, size: 48)

                    Text("\(token.name) • Demo data")
                        .font(.headline)
                        .foregroundStyle(.secondary)

                    Text(token.formattedPrice)
                        .font(.system(size: 38, weight: .bold, design: .rounded))

                    HStack(spacing: 4) {
                        Image(systemName: token.change24h >= 0 ? "arrow.up.right" : "arrow.down.right")
                        Text(token.formattedChange)
                    }
                    .font(.subheadline.bold())
                    .foregroundStyle(token.change24h >= 0 ? Color.vaultEmerald : Color.red)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background((token.change24h >= 0 ? Color.vaultEmerald : Color.red).opacity(0.12), in: Capsule())
                }
                .padding(.top, 10)

                // Live price chart (CoinGecko oracle)
                VStack(spacing: 12) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .fill(Color.white.opacity(0.04))
                            .frame(height: 140)
                        if chartPoints.count > 1 {
                            SparklineView(points: chartPoints, stroke: Color(hex: token.accentHex))
                                .frame(height: 140)
                                .padding(.horizontal, 8)
                        } else {
                            Text(chartLoading ? "Connecting to price oracle…" : "Chart unavailable offline")
                                .font(.caption)
                                .foregroundStyle(.tertiary)
                        }
                    }

                    HStack {
                        ForEach(["1D", "1W", "1M", "1Y", "ALL"], id: \.self) { tf in
                            Button {
                                selectedTimeframe = tf
                            } label: {
                                Text(tf)
                                    .font(.caption.bold())
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 6)
                                    .background(selectedTimeframe == tf ? Color.white.opacity(0.15) : Color.clear, in: Capsule())
                                    .foregroundStyle(selectedTimeframe == tf ? .white : .secondary)
                            }
                            .buttonStyle(PressableStyle())
                        }
                    }
                }
                .padding(16)
                .vaultGlass(cornerRadius: 20)

                // Your Holdings Card
                VStack(alignment: .leading, spacing: 10) {
                    Text("Demo Balance")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)

                    HStack(alignment: .firstTextBaseline) {
                        Text(token.formattedHolding)
                            .font(.title2.bold())
                        Spacer()
                        Text(token.formattedFiat)
                            .font(.title3.weight(.semibold))
                            .foregroundStyle(Color.vaultMint)
                    }

                    HStack {
                        Text("Network")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        Spacer()
                        Text(token.networkName)
                            .font(.caption.weight(.semibold))
                    }
                }
                .padding(18)
                .vaultGlass(cornerRadius: 18)

                // Quick Action Buttons
                HStack(spacing: 12) {
                    Button {
                    } label: {
                        VStack(spacing: 6) {
                            Image(systemName: "plus")
                                .font(.title3.bold())
                            Text("Buy Soon")
                                .font(.caption.bold())
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(Color.vaultMint.opacity(0.18), in: RoundedRectangle(cornerRadius: 14))
                        .overlay(RoundedRectangle(cornerRadius: 14).strokeBorder(Color.vaultMint.opacity(0.4), lineWidth: 1))
                        .foregroundStyle(Color.vaultMint)
                    }
                    .disabled(true)

                    Button {
                        showSend = true
                    } label: {
                        VStack(spacing: 6) {
                            Image(systemName: "arrow.up.right")
                                .font(.title3.bold())
                            Text("Send")
                                .font(.caption.bold())
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .vaultGlass(cornerRadius: 14)
                        .foregroundStyle(.white)
                    }

                    Button {
                        showReceive = true
                    } label: {
                        VStack(spacing: 6) {
                            Image(systemName: "arrow.down.left")
                                .font(.title3.bold())
                            Text("Receive")
                                .font(.caption.bold())
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .vaultGlass(cornerRadius: 14)
                        .foregroundStyle(.white)
                    }
                }

                // Market Stats Grid
                VStack(alignment: .leading, spacing: 12) {
                    Text("Demo Market Stats")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)

                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                        statCell(title: "24h High", value: token.priceUSD >= 1 ? String(format: "$%.2f", token.priceUSD * 1.03) : String(format: "$%.4f", token.priceUSD * 1.03))
                        statCell(title: "24h Low", value: token.priceUSD >= 1 ? String(format: "$%.2f", token.priceUSD * 0.97) : String(format: "$%.4f", token.priceUSD * 0.97))
                        statCell(title: "Market Cap", value: token.symbol == "ETH" ? "$418.2B" : (token.symbol == "BTC" ? "$1.26T" : "$12.4B"))
                        statCell(title: "24h Volume", value: token.symbol == "ETH" ? "$14.8B" : (token.symbol == "BTC" ? "$28.4B" : "$1.2B"))
                    }
                }
                .padding(18)
                .vaultGlass(cornerRadius: 18)
            }
            .padding(18)
        }
        .task(id: selectedTimeframe) { await loadChart() }
        .background(VaultCarbonBackground().ignoresSafeArea())
        .navigationTitle(token.name)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button("Done") { dismiss() }
            }
        }
        .sheet(isPresented: $showSend) { NavigationStack { SendView() } }
        .sheet(isPresented: $showReceive) { NavigationStack { ReceiveView() } }
    }

    private func statCell(title: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(title)
                .font(.caption2)
                .foregroundStyle(.secondary)
            Text(value)
                .font(.subheadline.bold())
                .foregroundStyle(.primary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(Color.white.opacity(0.03), in: RoundedRectangle(cornerRadius: 12))
    }
}

// MARK: - Dedicated Price Alerts Sheet

struct PriceAlertsSheet: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var store: WalletStore

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                // Header badge
                VStack(spacing: 8) {
                    ZStack {
                        Circle()
                            .fill(Color.vaultMint.opacity(0.18))
                            .frame(width: 58, height: 58)
                            .overlay(Circle().strokeBorder(Color.vaultMint.opacity(0.4), lineWidth: 1))
                        Image(systemName: "bell.badge.fill")
                            .font(.system(size: 26))
                            .foregroundStyle(Color.vaultMint)
                    }

                    Text("Obsidian Price Alerts")
                        .font(.title2.bold())

                    Text("Smart autonomous volatility alerts trigger directly on-device with zero tracking or external notification servers.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 16)
                }
                .padding(.top, 12)

                // Active alerts list
                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        Text("Configured Alerts")
                            .font(.headline)
                        Spacer()
                        Text("\(store.priceAlerts.filter { $0.isEnabled }.count) Active")
                            .font(.caption.bold())
                            .foregroundStyle(Color.vaultMint)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 3)
                            .background(Color.vaultMint.opacity(0.15), in: Capsule())
                            .overlay(Capsule().strokeBorder(Color.vaultMint.opacity(0.35), lineWidth: 0.5))
                    }

                    VStack(spacing: 12) {
                        ForEach(store.priceAlerts) { alert in
                            VStack(alignment: .leading, spacing: 10) {
                                HStack(spacing: 12) {
                                    TokenIconView(symbol: alert.symbol, accentHex: alert.accentHex, size: 30)

                                    VStack(alignment: .leading, spacing: 2) {
                                        HStack(spacing: 6) {
                                            Text(alert.name)
                                                .font(.subheadline.bold())
                                            Text(alert.symbol)
                                                .font(.caption.monospaced())
                                                .foregroundStyle(.secondary)
                                        }
                                        Text(alert.note)
                                            .font(.caption2)
                                            .foregroundStyle(.secondary)
                                    }

                                    Spacer()

                                    Toggle("", isOn: Binding(
                                        get: { alert.isEnabled },
                                        set: { _ in store.toggleAlert(id: alert.id) }
                                    ))
                                    .labelsHidden()
                                    .tint(Color.vaultMint)
                                }

                                Divider()
                                    .background(Color.white.opacity(0.06))

                                HStack {
                                    HStack(spacing: 4) {
                                        Text("Target:")
                                            .font(.caption2)
                                            .foregroundStyle(.secondary)
                                        Text(alert.formattedTarget)
                                            .font(.caption.bold().monospacedDigit())
                                            .foregroundStyle(.primary)
                                    }

                                    Spacer()

                                    Text(alert.condition == .above ? "▲ ABOVE TARGET" : "▼ BELOW TARGET")
                                        .font(.system(size: 10, weight: .heavy))
                                        .foregroundStyle(alert.condition == .above ? Color.vaultMint : Color.vaultDanger)
                                        .padding(.horizontal, 8)
                                        .padding(.vertical, 3)
                                        .background((alert.condition == .above ? Color.vaultMint : Color.vaultDanger).opacity(0.15), in: Capsule())
                                }
                            }
                            .padding(14)
                            .vaultGlass(cornerRadius: 18)
                        }
                    }
                }

                // Info Box
                HStack(spacing: 10) {
                    Image(systemName: "info.circle.fill")
                        .foregroundStyle(Color.vaultMint)
                    Text("Alerts evaluate on every RPC sync and portfolio refresh against decentralized oracle data.")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                    Spacer()
                }
                .padding(14)
                .background(Color.white.opacity(0.03), in: RoundedRectangle(cornerRadius: 14))
            }
            .padding(18)
        }
        .background(VaultCarbonBackground().ignoresSafeArea())
        .navigationTitle("Price Alerts")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button("Done") { dismiss() }
                    .font(.body.bold())
                    .foregroundStyle(Color.vaultMint)
            }
        }
    }
}

// MARK: - Color Hex Helper

extension Color {
    init(hex: String) {
        let clean = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: clean).scanHexInt64(&int)
        let r, g, b: UInt64
        switch clean.count {
        case 6:
            (r, g, b) = (int >> 16 & 0xFF, int >> 8 & 0xFF, int & 0xFF)
        default:
            (r, g, b) = (0, 214, 50)
        }
        self.init(
            red: Double(r) / 255.0,
            green: Double(g) / 255.0,
            blue: Double(b) / 255.0
        )
    }
}

// MARK: - Design System Components

/// Path-based sparkline rendered from a real price series.
struct SparklineView: View {
    let points: [Double]
    var stroke: Color = .vaultMint

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let h = geo.size.height
            let minV = points.min() ?? 0
            let maxV = points.max() ?? 1
            let span = max(maxV - minV, 0.0000001)
            let step = w / max(Double(points.count - 1), 1)

            let line = Path { path in
                for (idx, value) in points.enumerated() {
                    let x = CGFloat(Double(idx) * step)
                    let y = h - CGFloat((value - minV) / span) * (h - 8) - 4
                    if idx == 0 { path.move(to: CGPoint(x: x, y: y)) }
                    else { path.addLine(to: CGPoint(x: x, y: y)) }
                }
            }

            ZStack(alignment: .trailing) {
                // subtle area fill under the line
                Path { path in
                    guard points.count > 1 else { return }
                    path.addPath(line)
                    path.addLine(to: CGPoint(x: w, y: h))
                    path.addLine(to: CGPoint(x: 0, y: h))
                    path.closeSubpath()
                }
                .fill(LinearGradient(colors: [stroke.opacity(0.18), stroke.opacity(0.0)],
                                     startPoint: .top, endPoint: .bottom))

                line.stroke(stroke, style: StrokeStyle(lineWidth: 1.8, lineCap: .round, lineJoin: .round))

                // live head dot
                if let last = points.last, points.count > 1 {
                    let y = h - CGFloat((last - minV) / span) * (h - 8) - 4
                    Circle()
                        .fill(stroke)
                        .frame(width: 5, height: 5)
                        .offset(x: -3, y: y - 2.5)
                        .shadow(color: stroke.opacity(0.6), radius: 3)
                }
            }
        }
        .allowsHitTesting(false)
    }
}

/// Oversized editorial tab masthead. The mint period is the VaultETH wordmark signature.
struct VaultHeader: View {
    let title: String

    var body: some View {
        HStack(alignment: .firstTextBaseline) {
            (Text(title).foregroundStyle(.primary) + Text(".").foregroundStyle(Color.vaultMint))
                .font(.system(size: 32, weight: .heavy, design: .rounded))
            Spacer()
        }
        .padding(.horizontal, 18)
        .padding(.top, 2)
    }
}

/// Press-scale micro-interaction for tappable surfaces.
struct PressableStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.96 : 1)
            .opacity(configuration.isPressed ? 0.85 : 1)
            .animation(.spring(duration: 0.22), value: configuration.isPressed)
    }
}

/// Branded empty state for lists with no content yet.
struct VaultEmptyState: View {
    let icon: String
    let title: String
    let message: String
    var actionTitle: String? = nil
    var action: (() -> Void)? = nil

    var body: some View {
        VStack(spacing: 14) {
            ZStack {
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .fill(Color.vaultMint.opacity(0.08))
                    .frame(width: 72, height: 72)
                    .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .strokeBorder(Color.vaultMint.opacity(0.4), lineWidth: 1))
                Image(systemName: icon)
                    .font(.system(size: 30, weight: .semibold))
                    .foregroundStyle(Color.vaultMint)
            }
            Text(title)
                .font(.title3.bold())
                .foregroundStyle(.primary)
            Text(message)
                .font(.footnote)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 32)
            if let actionTitle, let action {
                Button(action: action) {
                    Text(actionTitle)
                        .font(.subheadline.bold())
                        .foregroundStyle(Color.vaultMint)
                        .padding(.horizontal, 18)
                        .padding(.vertical, 9)
                        .background(Color.vaultMint.opacity(0.12), in: Capsule())
                        .overlay(Capsule().strokeBorder(Color.vaultMint.opacity(0.4), lineWidth: 1))
                }
                .buttonStyle(PressableStyle())
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(.vertical, 40)
    }
}

// MARK: - Real Token Icons

/// Renders a bundled real token logo when one exists for the symbol, falling
/// back to the accent monogram for anything else.
struct TokenIconView: View {
    let symbol: String
    let accentHex: String
    var size: CGFloat = 28

    private var assetName: String? {
        let candidates = ["token-\(symbol.lowercased())", "token-usd\(symbol.lowercased())"]
        for name in candidates where UIImage(named: name) != nil {
            return name
        }
        return nil
    }

    var body: some View {
        if let name = assetName {
            Image(name)
                .resizable()
                .interpolation(.high)
                .frame(width: size, height: size)
                .clipShape(Circle())
        } else {
            Circle()
                .fill(Color(hex: accentHex))
                .frame(width: size, height: size)
                .overlay(
                    Text(symbol.prefix(2))
                        .font(.system(size: size * 0.36, weight: .black, design: .rounded))
                        .foregroundStyle(.white)
                )
        }
    }
}
