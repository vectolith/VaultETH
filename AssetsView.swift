import SwiftUI

/// Spec 02: Assets — filter pills, categorised lists, add-a-token footer.
struct AssetsView: View {
    @EnvironmentObject private var store: WalletStore
    @Environment(\.dismiss) private var dismiss
    @State private var filter: AssetFilter = .all
    @State private var showAddAsset = false
    @State private var selectedTokenForDetail: TokenAsset? = nil

    enum AssetFilter: String, CaseIterable {
        case all = "All", stable = "Stablecoins", bitcoin = "Bitcoin", ethereum = "Ethereum"
    }

    private let stableSymbols: Set<String> = ["USDC", "USDT", "DAI", "PYUSD"]

    private var stablecoins: [TokenAsset] { store.tokens.filter { stableSymbols.contains($0.symbol) } }
    private var crypto: [TokenAsset] { store.tokens.filter { !stableSymbols.contains($0.symbol) } }

    private var sections: [(title: String, items: [TokenAsset])] {
        switch filter {
        case .all:
            return [(title: "STABLECOINS", items: stablecoins), (title: "CRYPTO", items: crypto)]
        case .stable:
            return [(title: "STABLECOINS", items: stablecoins)]
        case .bitcoin:
            return [(title: "CRYPTO", items: crypto.filter { $0.symbol == "BTC" })]
        case .ethereum:
            return [(title: "CRYPTO", items: crypto.filter { $0.networkID == "ethereum" })]
        }
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                HStack(alignment: .firstTextBaseline) {
                    (Text("Assets").foregroundStyle(.primary) + Text(".").foregroundStyle(Color.vaultMint))
                        .font(.system(size: 32, weight: .heavy, design: .rounded))
                    Spacer()
                    Button {
                        dismiss()
                    } label: {
                        Text("Done")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(Color.vaultMint)
                    }
                    .buttonStyle(PressableStyle())
                }
                .padding(.horizontal, 18)
                .padding(.top, 2)

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(AssetFilter.allCases, id: \.rawValue) { category in
                            filterPill(category)
                        }
                    }
                    .padding(.horizontal, 18)
                }

                ForEach(sections, id: \.title) { section in
                    if !section.items.isEmpty {
                        VStack(alignment: .leading, spacing: 10) {
                            Text(section.title)
                                .font(.caption2.weight(.bold))
                                .tracking(1.4)
                                .foregroundStyle(.secondary)
                                .padding(.horizontal, 4)

                            VStack(spacing: 0) {
                                ForEach(Array(section.items.enumerated()), id: \.element.id) { index, token in
                                    Button {
                                        selectedTokenForDetail = token
                                    } label: {
                                        AssetRow(token: token)
                                    }
                                    .buttonStyle(PressableStyle())

                                    if index < section.items.count - 1 {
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
                }

                Button {
                    showAddAsset = true
                } label: {
                    HStack(spacing: 8) {
                        Image(systemName: "plus")
                            .font(.system(size: 14, weight: .bold))
                        Text("Add a token")
                            .font(.subheadline.weight(.semibold))
                    }
                    .foregroundStyle(Color.vaultMint)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(
                        RoundedRectangle(cornerRadius: 20, style: .continuous)
                            .strokeBorder(
                                LinearGradient(
                                    colors: [Color.vaultMint.opacity(0.45), Color.vaultMint.opacity(0.15)],
                                    startPoint: .topLeading, endPoint: .bottomTrailing
                                ),
                                style: StrokeStyle(lineWidth: 1, dash: [6, 5])
                            )
                    )
                }
                .buttonStyle(PressableStyle())
                .padding(.top, 4)

                Text("DEMO DATA: sample prices and holdings shown for demonstration — not live market data or your wallet balance.")
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
                    .multilineTextAlignment(.center)
            }
            .padding(.horizontal, 18)
            .padding(.vertical, 12)
        }
        .background(VaultCarbonBackground().ignoresSafeArea())
        .refreshable { await store.refreshBalance() }
        .toolbar(.hidden, for: .navigationBar)
        .sheet(isPresented: $showAddAsset) {
            NavigationStack { AddAssetView() }
        }
        .sheet(item: $selectedTokenForDetail) { token in
            NavigationStack { TokenDetailSheet(token: token) }
        }
    }

    private func filterPill(_ category: AssetFilter) -> some View {
        let selected = filter == category
        return Button {
            withAnimation(.easeInOut(duration: 0.2)) { filter = category }
        } label: {
            Text(category.rawValue)
                .font(.caption.weight(.semibold))
                .foregroundStyle(selected ? Color.black : .secondary)
                .padding(.horizontal, 14)
                .padding(.vertical, 7)
                .background(Capsule().fill(selected ? Color.vaultMint : Color.white.opacity(0.06)))
                .overlay(Capsule().strokeBorder(Color.vaultBorder, lineWidth: 0.5))
        }
        .buttonStyle(PressableStyle())
    }
}

/// Shared asset row: official token logo, name, network, USD + coin balance, % change.
struct AssetRow: View {
    let token: TokenAsset
    var discreet: Bool = false

    var body: some View {
        HStack(spacing: 12) {
            TokenIconView(symbol: token.symbol, accentHex: token.accentHex, size: 36)

            VStack(alignment: .leading, spacing: 2) {
                Text(token.name)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.primary)
                Text(token.networkName)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            VStack(alignment: .trailing, spacing: 2) {
                if discreet {
                    Text("••••")
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(.primary)
                } else {
                    Text(token.formattedFiat)
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(.primary)
                }
                Text(token.formattedHolding)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Text(token.formattedChange)
                .font(.caption2.bold().monospaced())
                .foregroundStyle(token.change24h >= 0 ? Color.vaultMint : Color.vaultDanger)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 11)
        .contentShape(Rectangle())
    }
}
