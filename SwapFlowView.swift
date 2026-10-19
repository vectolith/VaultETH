import SwiftUI

// MARK: - Swap Flow (Pay -> Receive -> Review)
//
// Same liquid-glass language as BuyFlowView: two asset panels, a live rate
// readout, price-impact + slippage protection, and an explicit review step.

struct SwapQuote {
    var from: TokenAsset
    var to: TokenAsset
    var fromAmount: Double

    /// Cross rate from the two USD prices (demo oracle).
    var rate: Double {
        guard to.priceUSD > 0 else { return 0 }
        return from.priceUSD / to.priceUSD
    }
    var toAmount: Double { fromAmount * rate }
    var fromUSD: Double { fromAmount * from.priceUSD }
    var toUSD: Double { toAmount * to.priceUSD }
    var priceImpactPercent: Double { abs(from.change24h) * 0.045 }
    var networkFeeUSD: Double { 0.62 }
    var providerFeePercent: Double { 0.0035 }
    var providerFeeUSD: Double { fromUSD * providerFeePercent }

    var formattedToAmount: String { String(format: "%.6f", toAmount) }
    var formattedRate: String {
        String(format: "1 %@ = %@ %@", from.symbol, formatRate(rate), to.symbol)
    }
    private func formatRate(_ value: Double) -> String {
        value >= 1 ? String(format: "%.2f", value) : String(format: "%.6f", value)
    }
}

struct SwapFlowView: View {
    @EnvironmentObject private var store: WalletStore
    @Environment(\.dismiss) private var dismiss

    @State private var stage: Stage = .compose
    @State private var fromToken: TokenAsset
    @State private var toToken: TokenAsset
    @State private var fromAmountText: String = "1"
    @State private var pickerTarget: PickerTarget? = nil

    enum Stage { case compose, review }
    enum PickerTarget: String, Identifiable { case pay, receive; var id: String { rawValue } }

    init(from: TokenAsset? = nil, to: TokenAsset? = nil, initialStage: Stage? = nil) {
        let assets = TokenAsset.defaultAssets
        let fromResolved = from ?? assets.first(where: { $0.symbol == "ETH" }) ?? assets[0]
        let toResolved = to ?? assets.first(where: { $0.symbol == "USDC" }) ?? assets[0]
        _fromToken = State(initialValue: fromResolved)
        _toToken = State(initialValue: toResolved)
        if let initialStage {
            _stage = State(initialValue: initialStage)
        }
    }

    private var fromAmount: Double { Double(fromAmountText) ?? 0 }
    private var quote: SwapQuote { SwapQuote(from: fromToken, to: toToken, fromAmount: fromAmount) }

    var body: some View {
        ZStack {
            VaultCarbonBackground().ignoresSafeArea()

            VStack(spacing: 0) {
                ScrollView {
                    VStack(spacing: 14) {
                        if stage == .compose { composeStage } else { reviewStage }
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 18)
                    .padding(.bottom, 40)
                }
                ctaBar
            }
        }
        .navigationTitle(stage == .compose ? "Swap" : "Review swap")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(item: $pickerTarget) { target in
            NavigationStack {
                TokenPickerSheet(assets: TokenAsset.defaultAssets, selected: target == .pay ? fromToken : toToken) { picked in
                    if target == .pay { fromToken = picked } else { toToken = picked }
                    pickerTarget = nil
                    VaultHaptics.selection()
                }
            }
        }
    }

    // MARK: - Compose

    private var composeStage: some View {
        VStack(spacing: 12) {
            assetPanel(
                caption: "YOU PAY",
                token: fromToken,
                valueText: fromAmountText.isEmpty ? "0" : fromAmountText,
                valueUnit: fromToken.symbol,
                subText: String(format: "~$%.2f", quote.fromUSD),
                target: .pay,
                editable: true
            )

            swapDirectionButton

            assetPanel(
                caption: "YOU RECEIVE",
                token: toToken,
                valueText: quote.formattedToAmount,
                valueUnit: toToken.symbol,
                subText: String(format: "~$%.2f", quote.toUSD),
                target: .receive,
                editable: false
            )

            detailPanel

            Text("Quotes refresh every 15s - you approve the final rate before anything moves.")
                .font(.caption2)
                .foregroundStyle(Color.vaultTextDim)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private func assetPanel(caption: String, token: TokenAsset, valueText: String, valueUnit: String, subText: String, target: PickerTarget, editable: Bool) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(caption)
                .font(.system(size: 10, weight: .heavy))
                .tracking(1.4)
                .foregroundStyle(Color.vaultTextDim)

            HStack(alignment: .center, spacing: 10) {
                if editable {
                    TextField("0", text: $fromAmountText)
                        .keyboardType(.decimalPad)
                        .font(.system(size: 34, weight: .heavy, design: .rounded))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity, alignment: .leading)
                } else {
                    Text(valueText)
                        .font(.system(size: 34, weight: .heavy, design: .rounded))
                        .foregroundStyle(.white)
                        .minimumScaleFactor(0.5)
                        .lineLimit(1)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }

                Button {
                    pickerTarget = target
                } label: {
                    HStack(spacing: 7) {
                        TokenIconView(symbol: token.symbol, accentHex: token.accentHex, size: 24)
                        Text(token.symbol)
                            .font(.subheadline.weight(.bold))
                            .foregroundStyle(Color.vaultText)
                        Image(systemName: "chevron.down")
                            .font(.system(size: 9, weight: .bold))
                            .foregroundStyle(Color.vaultTextMuted)
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 7)
                    .background(Capsule().fill(Color.white.opacity(0.07)))
                    .overlay(Capsule().strokeBorder(Color.vaultBorder, lineWidth: 1))
                }
                .buttonStyle(.plain)
            }

            HStack {
                Text(subText)
                    .font(.caption)
                    .foregroundStyle(Color.vaultTextMuted)
                Spacer()
                if editable {
                    Text("Balance \(token.formattedHolding)")
                        .font(.caption.monospaced())
                        .foregroundStyle(Color.vaultTextDim)
                }
            }
        }
        .padding(16)
        .vaultGlass(cornerRadius: 20)
    }

    private var swapDirectionButton: some View {
        Button {
            let previous = fromToken
            fromToken = toToken
            toToken = previous
            VaultHaptics.impact(.light)
        } label: {
            Image(systemName: "arrow.up.arrow.down")
                .font(.system(size: 14, weight: .bold))
                .foregroundStyle(Color.black)
                .frame(width: 36, height: 36)
                .background(Circle().fill(Color.vaultMint))
                .shadow(color: Color.vaultMint.opacity(0.3), radius: 12, x: 0, y: 6)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Flip swap direction")
        .offset(y: -4)
    }

    private var detailPanel: some View {
        VStack(spacing: 0) {
            detailRow("Rate", quote.formattedRate, valueColor: Color.vaultText)
            detailRow("Price impact", String(format: "%.2f%%", quote.priceImpactPercent), valueColor: quote.priceImpactPercent > 1 ? Color.vaultAmber : Color.vaultMint)
            detailRow("Provider fee", String(format: "$%.2f", quote.providerFeeUSD), valueColor: Color.vaultText)
            detailRow("Network fee (est.)", String(format: "$%.2f", quote.networkFeeUSD), valueColor: Color.vaultText)
            Divider().overlay(Color.vaultBorder).padding(.vertical, 10)
            detailRow("Slippage protection", "1.0%", valueColor: Color.vaultText)
        }
        .padding(16)
        .vaultGlass(cornerRadius: 18)
    }

    private func detailRow(_ label: String, _ value: String, valueColor: Color) -> some View {
        HStack {
            Text(label)
                .font(.caption)
                .foregroundStyle(Color.vaultTextMuted)
            Spacer()
            Text(value)
                .font(.caption.weight(.semibold))
                .foregroundStyle(valueColor)
                .monospacedDigit()
        }
        .padding(.vertical, 4)
    }

    // MARK: - Review

    private var reviewStage: some View {
        VStack(spacing: 14) {
            VStack(spacing: 12) {
                HStack(spacing: 12) {
                    TokenIconView(symbol: fromToken.symbol, accentHex: fromToken.accentHex, size: 30)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("You pay")
                            .font(.caption2)
                            .foregroundStyle(Color.vaultTextMuted)
                        Text(String(format: "%.6f %@", fromAmount, fromToken.symbol))
                            .font(.subheadline.weight(.bold))
                    }
                    Spacer()
                }

                Image(systemName: "arrow.down")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(Color.vaultMint)

                HStack(spacing: 12) {
                    TokenIconView(symbol: toToken.symbol, accentHex: toToken.accentHex, size: 30)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("You receive")
                            .font(.caption2)
                            .foregroundStyle(Color.vaultTextMuted)
                        Text(String(format: "%@ %@", quote.formattedToAmount, toToken.symbol))
                            .font(.subheadline.weight(.bold))
                    }
                    Spacer()
                }
            }
            .padding(16)
            .vaultCard(cornerRadius: 20, highlight: LinearGradient(colors: [Color.vaultMint.opacity(0.32), Color.clear], startPoint: .top, endPoint: .bottom))

            detailPanel

            VStack(alignment: .leading, spacing: 10) {
                Text("WHAT HAPPENS NEXT")
                    .font(.system(size: 10, weight: .heavy))
                    .tracking(1.2)
                    .foregroundStyle(Color.vaultTextDim)
                nextStep("You confirm the swap", "Nothing moves yet")
                nextStep("We route for the best rate", "Across venues, slippage protected")
                nextStep("\(toToken.symbol) lands in Main Wallet", "Spendable right away")
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(16)
            .vaultGlass(cornerRadius: 18)
        }
    }

    private func nextStep(_ title: String, _ detail: String) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: "checkmark")
                .font(.system(size: 10, weight: .bold))
                .foregroundStyle(Color.black)
                .frame(width: 18, height: 18)
                .background(Circle().fill(Color.vaultMint))
            VStack(alignment: .leading, spacing: 1) {
                Text(title).font(.caption.weight(.semibold))
                Text(detail).font(.caption2).foregroundStyle(Color.vaultTextMuted)
            }
        }
    }

    // MARK: - CTA

    private var ctaBar: some View {
        VStack(spacing: 8) {
            Button {
                advance()
            } label: {
                Text(stage == .compose ? "Review swap" : "Confirm swap")
                    .frame(maxWidth: .infinity)
            }
            .vaultButton(.prominent, cornerRadius: 18)
            .disabled(fromAmount <= 0)

            Text(stage == .compose ? "You approve the rate before anything moves" : "Free to cancel - nothing moves until you confirm")
                .font(.caption2)
                .foregroundStyle(Color.vaultTextDim)
        }
        .padding(.horizontal, 20)
        .padding(.top, 12)
        .padding(.bottom, 18)
        .background(.ultraThinMaterial)
        .overlay(alignment: .top) { Rectangle().fill(Color.vaultBorder).frame(height: 0.5) }
    }

    private func advance() {
        VaultHaptics.impact(.medium)
        if stage == .compose {
            withAnimation(.snappy) { stage = .review }
        } else {
            dismiss()
        }
    }
}

// MARK: - Token Picker

struct TokenPickerSheet: View {
    let assets: [TokenAsset]
    let selected: TokenAsset
    let onPick: (TokenAsset) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var query = ""

    private var filtered: [TokenAsset] {
        guard !query.isEmpty else { return assets }
        let needle = query.lowercased()
        return assets.filter { $0.symbol.lowercased().contains(needle) || $0.name.lowercased().contains(needle) }
    }

    var body: some View {
        ZStack {
            VaultCarbonBackground().ignoresSafeArea()
            ScrollView {
                VStack(spacing: 8) {
                    ForEach(filtered) { asset in
                        Button {
                            onPick(asset)
                            dismiss()
                        } label: {
                            HStack(spacing: 12) {
                                TokenIconView(symbol: asset.symbol, accentHex: asset.accentHex, size: 32)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(asset.symbol).font(.subheadline.weight(.semibold))
                                    Text(asset.name).font(.caption2).foregroundStyle(Color.vaultTextMuted)
                                }
                                Spacer()
                                Text(asset.formattedPrice).font(.caption.monospaced()).foregroundStyle(Color.vaultTextMuted)
                                if asset.id == selected.id {
                                    Image(systemName: "checkmark.circle.fill")
                                        .font(.system(size: 16))
                                        .foregroundStyle(Color.vaultMint)
                                }
                            }
                            .padding(12)
                            .vaultGlass(cornerRadius: 16, specularBorder: false)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(16)
            }
        }
        .searchable(text: $query, prompt: "Search name or symbol")
        .navigationTitle("Choose token")
        .navigationBarTitleDisplayMode(.inline)
    }
}

