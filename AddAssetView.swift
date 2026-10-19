import SwiftUI

/// Full-screen "Add asset" catalogue: search, sectioned token list and a custom
/// ERC-20 entry. Added tokens append to the wallet's asset list.
struct AddAssetView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var store: WalletStore

    @State private var query = ""
    @State private var showCustom = false

    private var addedIDs: Set<String> { Set(store.tokens.map { $0.id }) }

    private var trimmedQuery: String {
        query.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
    }

    private func matches(_ e: AddAssetCatalog.Entry) -> Bool {
        guard !trimmedQuery.isEmpty else { return true }
        return e.symbol.lowercased().contains(trimmedQuery)
            || e.name.lowercased().contains(trimmedQuery)
            || e.networkName.lowercased().contains(trimmedQuery)
    }

    var body: some View {
        VStack(spacing: 0) {
            header

            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    searchField

                    ForEach(AddAssetCatalog.sections, id: \.self) { section in
                        let rows = AddAssetCatalog.entries.filter { $0.section == section && matches($0) }
                        if !rows.isEmpty {
                            sectionView(title: section, rows: rows)
                        }
                    }

                    customRow

                    Text("Demo catalogue. Prices are placeholders, not live market data. Added tokens appear in your asset list at a zero balance.")
                        .font(.caption2)
                        .foregroundStyle(Color.vaultTextDim)
                        .padding(.top, 2)
                }
                .padding(16)
                .padding(.bottom, 28)
            }
        }
        .background(VaultCarbonBackground().ignoresSafeArea())
        .sheet(isPresented: $showCustom) {
            NavigationStack { AddCustomTokenSheet() }
        }
    }

    private var header: some View {
        HStack(spacing: 12) {
            Button {
                dismiss()
            } label: {
                Image(systemName: "chevron.left")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(Color.vaultText)
                    .frame(width: 38, height: 38)
                    .background(Circle().fill(Color.white.opacity(0.06)))
                    .overlay(Circle().strokeBorder(Color.white.opacity(0.10), lineWidth: 1))
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Back")

            VStack(alignment: .leading, spacing: 1) {
                Text("Add asset")
                    .font(.system(size: 22, weight: .heavy, design: .rounded))
                    .foregroundStyle(Color.vaultText)
                Text("Any coin, any chain")
                    .font(.caption2)
                    .foregroundStyle(Color.vaultTextDim)
            }

            Spacer()

            Button {
                dismiss()
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(Color.vaultTextDim)
                    .frame(width: 32, height: 32)
                    .background(Circle().fill(Color.white.opacity(0.06)))
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Close")
        }
        .padding(.horizontal, 16)
        .padding(.top, 14)
        .padding(.bottom, 12)
    }

    private var searchField: some View {
        HStack(spacing: 9) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(Color.vaultTextDim)

            TextField("Search name, symbol or contract", text: $query)
                .font(.subheadline)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()

            if !query.isEmpty {
                Button {
                    query = ""
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 14))
                        .foregroundStyle(Color.vaultTextDim)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .vaultGlass(cornerRadius: 14)
    }

    private func sectionView(title: String, rows: [AddAssetCatalog.Entry]) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 8) {
                Text(title)
                    .font(.caption2.weight(.bold))
                    .tracking(1.1)
                    .foregroundStyle(Color.vaultMint.opacity(0.85))
                Text("\(rows.count)")
                    .font(.caption2.weight(.bold))
                    .foregroundStyle(Color.vaultTextDim)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 1)
                    .background(Capsule().fill(Color.white.opacity(0.06)))
                Spacer()
            }
            .padding(.horizontal, 16)
            .padding(.top, 14)
            .padding(.bottom, 4)

            ForEach(Array(rows.enumerated()), id: \.element.id) { idx, entry in
                row(entry)
                if idx < rows.count - 1 {
                    Rectangle()
                        .fill(Color.white.opacity(0.07))
                        .frame(height: 1)
                        .padding(.leading, 62)
                }
            }
        }
        .padding(.bottom, 8)
        .vaultGlass(cornerRadius: 18)
    }

    private func row(_ e: AddAssetCatalog.Entry) -> some View {
        let isAdded = addedIDs.contains(e.id)
        return HStack(spacing: 12) {
            TokenIconView(symbol: e.symbol, accentHex: e.accentHex, size: 34)

            VStack(alignment: .leading, spacing: 2) {
                Text(e.name)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.primary)
                Text("\(e.symbol) · \(e.networkName)")
                    .font(.caption)
                    .foregroundStyle(Color.vaultTextDim)
                    .lineLimit(1)
            }

            Spacer(minLength: 8)

            Button {
                if isAdded {
                    store.tokens.removeAll { $0.id == e.id }
                } else {
                    store.tokens.append(e.asset)
                }
                VaultHaptics.success()
            } label: {
                Text(isAdded ? "Added" : "Add")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(isAdded ? Color.vaultTextDim : Color.vaultMint)
                    .frame(minWidth: 46)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 7)
                    .background(Capsule().fill(isAdded ? Color.white.opacity(0.05) : Color.vaultMint.opacity(0.12)))
                    .overlay(Capsule().strokeBorder(isAdded ? Color.white.opacity(0.08) : Color.vaultMint.opacity(0.35), lineWidth: 1))
            }
            .buttonStyle(.plain)
            .accessibilityLabel(isAdded ? "Remove \(e.name)" : "Add \(e.name)")
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
    }

    private var customRow: some View {
        Button {
            showCustom = true
        } label: {
            HStack(spacing: 12) {
                ZStack {
                    Circle().fill(Color.white.opacity(0.06)).frame(width: 34, height: 34)
                    Image(systemName: "plus")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(Color.vaultMint)
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text("Add a custom token")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.primary)
                    Text("Any ERC-20 by contract address")
                        .font(.caption)
                        .foregroundStyle(Color.vaultTextDim)
                }
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.caption.bold())
                    .foregroundStyle(Color.vaultTextDim)
            }
            .padding(16)
            .vaultGlass(cornerRadius: 18)
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Custom ERC-20 entry

struct AddCustomTokenSheet: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var store: WalletStore

    @State private var symbol = ""
    @State private var name = ""
    @State private var address = ""
    @State private var decimals = "18"
    @State private var errorMessage: String?

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text("Custom token")
                    .font(.system(size: 20, weight: .heavy, design: .rounded))
                Spacer()
                Button("Cancel") { dismiss() }
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Color.vaultMint)
            }
            .padding(16)

            ScrollView {
                VStack(spacing: 12) {
                    field("Token symbol", text: $symbol, placeholder: "e.g. LINK")
                    field("Token name", text: $name, placeholder: "e.g. Chainlink")
                    field("Contract address", text: $address, placeholder: "0x…", mono: true)
                    field("Decimals", text: $decimals, placeholder: "18", number: true)

                    if let errorMessage {
                        Text(errorMessage)
                            .font(.caption)
                            .foregroundStyle(Color.vaultDanger)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }

                    Button {
                        add()
                    } label: {
                        Text("Add token")
                            .frame(maxWidth: .infinity)
                    }
                    .vaultButton(.prominent, cornerRadius: 16)
                    .disabled(symbol.isEmpty || name.isEmpty || address.isEmpty)

                    Text("Only add tokens you trust. Anyone can create an ERC-20 token with any name.")
                        .font(.caption2)
                        .foregroundStyle(Color.vaultTextDim)
                }
                .padding(16)
            }
        }
        .background(VaultCarbonBackground().ignoresSafeArea())
    }

    private func field(_ label: String, text: Binding<String>, placeholder: String, mono: Bool = false, number: Bool = false) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(label)
                .font(.caption)
                .foregroundStyle(Color.vaultTextDim)
            TextField(placeholder, text: text)
                .font(mono ? .subheadline.monospaced() : .subheadline)
                .keyboardType(number ? .numberPad : .default)
                .textInputAutocapitalization(mono ? .never : .words)
                .autocorrectionDisabled()
                .padding(.horizontal, 14)
                .padding(.vertical, 12)
                .vaultGlass(cornerRadius: 14)
        }
    }

    private func add() {
        let trimmedAddress = address.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmedAddress.hasPrefix("0x"), trimmedAddress.count == 42 else {
            errorMessage = "Enter a valid ERC-20 contract address."
            return
        }
        let id = symbol.lowercased()
        guard !store.tokens.contains(where: { $0.id == id }) else {
            errorMessage = "\(symbol.uppercased()) is already in your assets."
            return
        }
        store.tokens.append(
            TokenAsset(
                id: id,
                symbol: symbol.uppercased(),
                name: name,
                networkID: store.selectedNetwork.id,
                networkName: store.selectedNetwork.name,
                priceUSD: 0,
                change24h: 0,
                balance: 0,
                accentHex: "#6B7280"
            )
        )
        VaultHaptics.success()
        dismiss()
    }
}

// MARK: - Catalogue

enum AddAssetCatalog {
    struct Entry: Identifiable {
        let id: String
        let symbol: String
        let name: String
        let networkID: String
        let networkName: String
        let accentHex: String
        let priceUSD: Double
        let change24h: Double
        let section: String

        var asset: TokenAsset {
            TokenAsset(
                id: id,
                symbol: symbol,
                name: name,
                networkID: networkID,
                networkName: networkName,
                priceUSD: priceUSD,
                change24h: change24h,
                balance: 0,
                accentHex: accentHex
            )
        }
    }

    static let sections = ["POPULAR", "STABLECOINS", "WRAPPED & BRIDGED"]

    private static func e(_ symbol: String, _ name: String, _ networkID: String, _ networkName: String, _ accentHex: String, _ price: Double, _ change: Double, _ section: String) -> Entry {
        Entry(id: symbol.lowercased(), symbol: symbol, name: name, networkID: networkID, networkName: networkName, accentHex: accentHex, priceUSD: price, change24h: change, section: section)
    }

    static let entries: [Entry] = [
        e("BTC", "Bitcoin", "bitcoin", "Native SegWit", "#F7931A", 83222.52, 1.17, "POPULAR"),
        e("ETH", "Ethereum", "ethereum", "Ethereum", "#627EEA", 2501.10, 1.81, "POPULAR"),
        e("SOL", "Solana", "solana", "Solana", "#14F195", 107.03, 2.03, "POPULAR"),
        e("BNB", "BNB", "bsc", "BNB Smart Chain", "#F3BA2F", 742.43, 1.04, "POPULAR"),
        e("ARB", "Arbitrum", "arbitrum", "Arbitrum One", "#28A0F0", 0.1907, 5.59, "POPULAR"),
        e("OP", "Optimism", "optimism", "Optimism", "#FF0420", 0.1574, 20.34, "POPULAR"),
        e("AVAX", "Avalanche", "avalanche", "C-Chain", "#E84142", 18.42, -1.28, "POPULAR"),
        e("LINK", "Chainlink", "ethereum", "Ethereum", "#2A5ADA", 14.86, 2.41, "POPULAR"),
        e("UNI", "Uniswap", "ethereum", "Ethereum", "#FF007A", 7.13, -0.62, "POPULAR"),
        e("AAVE", "Aave", "ethereum", "Ethereum", "#B6509E", 132.55, 3.02, "POPULAR"),

        e("USDT", "Tether USD", "ethereum", "Ethereum", "#26A17B", 1.00, 0.01, "STABLECOINS"),
        e("USDC", "USD Coin", "ethereum", "Ethereum", "#2775CA", 1.00, 0.00, "STABLECOINS"),
        e("DAI", "Dai Stablecoin", "ethereum", "Ethereum", "#F5AC37", 1.00, 0.00, "STABLECOINS"),
        e("PYUSD", "PayPal USD", "ethereum", "Ethereum", "#0079C1", 1.00, 0.00, "STABLECOINS"),
        e("USDE", "Ethena USDe", "ethereum", "Ethereum", "#A855F7", 1.00, 0.02, "STABLECOINS"),
        e("EURC", "Euro Coin", "ethereum", "Ethereum", "#1E40AF", 1.08, -0.15, "STABLECOINS"),
        e("FDUSD", "First Digital USD", "bsc", "BNB Smart Chain", "#F0B90B", 1.00, 0.00, "STABLECOINS"),
        e("TUSD", "TrueUSD", "ethereum", "Ethereum", "#1A47B8", 1.00, -0.01, "STABLECOINS"),

        e("WBTC", "Wrapped Bitcoin", "ethereum", "Ethereum", "#F7931A", 83210.00, 1.15, "WRAPPED & BRIDGED"),
        e("WETH", "Wrapped Ether", "ethereum", "Ethereum", "#627EEA", 2500.80, 1.80, "WRAPPED & BRIDGED"),
        e("STETH", "Lido stETH", "ethereum", "Ethereum", "#00A3FF", 2498.40, 1.78, "WRAPPED & BRIDGED"),
        e("WSTETH", "Wrapped stETH", "ethereum", "Ethereum", "#00A3FF", 2976.20, 1.79, "WRAPPED & BRIDGED"),
        e("CBETH", "Coinbase Wrapped Staked ETH", "ethereum", "Ethereum", "#0052FF", 2658.30, 1.74, "WRAPPED & BRIDGED"),
        e("POL", "Polygon Ecosystem Token", "polygon", "Polygon PoS", "#8247E5", 0.1009, 1.11, "WRAPPED & BRIDGED"),
        e("MATIC", "Polygon (bridged)", "polygon", "Polygon PoS", "#8247E5", 0.1002, 0.94, "WRAPPED & BRIDGED")
    ]
}
