import SwiftUI

// MARK: - Buy Flow (Amount -> Payment -> Review)
//
// Matches the VaultETH premium sheet: liquid glass surfaces, real token marks,
// real payment brand chips, and an explicit review step before any charge.

struct BuyFlowModel {
    var token: TokenAsset
    var amountUSD: Double = 250
    var methodID: String = "applepay"
    var networkFeeUSD: Double = 1.14
    var processingFeePercent: Double = 0.0

    var tokenAmount: Double {
        guard token.priceUSD > 0 else { return 0 }
        return amountUSD / token.priceUSD
    }
    var processingFeeUSD: Double { amountUSD * processingFeePercent }
    var totalUSD: Double { amountUSD + processingFeeUSD + networkFeeUSD }
    var formattedTokenAmount: String { String(format: "%.4f %@", tokenAmount, token.symbol) }

    static func preset(_ amount: Double, token: TokenAsset) -> BuyFlowModel {
        BuyFlowModel(token: token, amountUSD: amount)
    }
}

struct PaymentMethodOption: Identifiable {
    let id: String
    let title: String
    let subtitle: String
    let feeLabel: String
    let brand: PaymentBrand
    let isInstant: Bool
    let accentHex: String

    enum PaymentBrand { case applePay, visa, mastercard, paypal, bank, stablecoin }

    static let all: [PaymentMethodOption] = [
        PaymentMethodOption(id: "applepay", title: "Apple Pay", subtitle: "Face ID - No fees", feeLabel: "Free", brand: .applePay, isInstant: true, accentHex: "#FFFFFF"),
        PaymentMethodOption(id: "visa", title: "Visa - 4821", subtitle: "Expires 06/28", feeLabel: "2.9%", brand: .visa, isInstant: true, accentHex: "#1A1F71"),
        PaymentMethodOption(id: "mastercard", title: "Mastercard - 7790", subtitle: "Expires 11/27", feeLabel: "2.9%", brand: .mastercard, isInstant: true, accentHex: "#EB001B"),
        PaymentMethodOption(id: "paypal", title: "PayPal", subtitle: "Linked - instant", feeLabel: "3.49%", brand: .paypal, isInstant: true, accentHex: "#0070BA"),
        PaymentMethodOption(id: "bank", title: "Link bank account", subtitle: "ACH - 3-5 days", feeLabel: "1.5%", brand: .bank, isInstant: false, accentHex: "#8A919C")
    ]
}

// MARK: - Buy Root

struct BuyFlowView: View {
    @EnvironmentObject private var store: WalletStore
    @Environment(\.dismiss) private var dismiss

    @State private var stage: Stage = .amount
    @State private var model: BuyFlowModel
    @State private var amountText: String = "250"

    enum Stage { case amount, payment, review }

    init(token: TokenAsset? = nil, initialStage: Stage? = nil) {
        let resolved = token ?? TokenAsset.defaultAssets.first(where: { $0.symbol == "ETH" }) ?? TokenAsset.defaultAssets[0]
        _model = State(initialValue: BuyFlowModel.preset(250, token: resolved))
        if let initialStage {
            _stage = State(initialValue: initialStage)
        }
    }

    var body: some View {
        ZStack {
            VaultCarbonBackground().ignoresSafeArea()

            VStack(spacing: 0) {
                stepIndicator
                    .padding(.horizontal, 20)
                    .padding(.top, 8)

                ScrollView {
                    VStack(spacing: 16) {
                        switch stage {
                        case .amount: amountStage
                        case .payment: paymentStage
                        case .review: reviewStage
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 18)
                    .padding(.bottom, 40)
                }

                ctaBar
            }
        }
        .navigationTitle(navigationTitle)
        .navigationBarTitleDisplayMode(.inline)
    }

    private var navigationTitle: String {
        switch stage {
        case .amount: return "Buy"
        case .payment: return "Payment"
        case .review: return "Review"
        }
    }

    // Dismiss target for the glass back button
    private func goBack() {
        switch stage {
        case .amount: dismiss()
        case .payment: withAnimation(.snappy) { stage = .amount }
        case .review: withAnimation(.snappy) { stage = .payment }
        }
    }

    private var stepIndicator: some View {
        HStack(spacing: 6) {
            ForEach(0..<3, id: \.self) { index in
                Capsule()
                    .fill(isStepDone(index) ? Color.vaultMint : Color.white.opacity(0.14))
                    .frame(height: 3)
            }
        }
    }

    private func isStepDone(_ index: Int) -> Bool {
        switch stage {
        case .amount: return index == 0
        case .payment: return index <= 1
        case .review: return true
        }
    }

    // MARK: - Amount Stage

    private var amountStage: some View {
        VStack(spacing: 16) {
            HStack(spacing: 10) {
                TokenIconView(symbol: model.token.symbol, accentHex: model.token.accentHex, size: 34)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Buy \(model.token.name)")
                        .font(.subheadline.weight(.semibold))
                    Text(model.token.networkName)
                        .font(.caption2)
                        .foregroundStyle(Color.vaultTextMuted)
                }
                Spacer()
                Text(model.token.formattedPrice)
                    .font(.caption.monospaced().weight(.medium))
                    .foregroundStyle(Color.vaultTextMuted)
            }
            .padding(14)
            .vaultGlass(cornerRadius: 18)

            VStack(spacing: 6) {
                Text("$\(amountText.isEmpty ? "0" : amountText)")
                    .font(.system(size: 54, weight: .heavy, design: .rounded))
                    .foregroundStyle(.white)
                    .minimumScaleFactor(0.4)
                    .lineLimit(1)
                Text("You get \(model.formattedTokenAmount)")
                    .font(.footnote)
                    .foregroundStyle(Color.vaultTextMuted)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 12)

            HStack(spacing: 8) {
                ForEach([100.0, 250.0, 500.0], id: \.self) { preset in
                    presetChip(preset)
                }
                Button {
                    amountText = String(format: "%.0f", max(0, store.totalPortfolioUSD - 10))
                } label: {
                    Text("Max")
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(Color.vaultText)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 9)
                        .vaultGlass(cornerRadius: 12, specularBorder: false)
                }
                .buttonStyle(.plain)
            }

            keypad
        }
    }

    private func presetChip(_ value: Double) -> some View {
        let selected = amountText == String(format: "%.0f", value)
        return Button {
            amountText = String(format: "%.0f", value)
            model.amountUSD = value
            VaultHaptics.impact(.light)
        } label: {
            Text("$\(Int(value))")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(selected ? Color.black : Color.vaultText)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 9)
                .background(
                    Capsule().fill(selected ? Color.vaultMint : Color.white.opacity(0.06))
                )
                .overlay(Capsule().strokeBorder(selected ? Color.clear : Color.vaultBorder, lineWidth: 1))
        }
        .buttonStyle(.plain)
    }

    private var keypad: some View {
        let keys: [[String]] = [["1","2","3"],["4","5","6"],["7","8","9"],["","0","del"]]
        return VStack(spacing: 10) {
            ForEach(keys, id: \.self) { row in
                HStack(spacing: 10) {
                    ForEach(row, id: \.self) { key in
                        keypadKey(key)
                    }
                }
            }
        }
    }

    private func keypadKey(_ key: String) -> some View {
        Button {
            tapKey(key)
        } label: {
            Group {
                if key == "del" {
                    Image(systemName: "delete.left")
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundStyle(Color.vaultText)
                } else {
                    Text(key)
                        .font(.system(size: 24, weight: .semibold, design: .rounded))
                        .foregroundStyle(Color.vaultText)
                }
            }
            .frame(maxWidth: .infinity)
            .frame(height: 52)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .opacity(key.isEmpty ? 0 : 1)
        .disabled(key.isEmpty)
    }

    private func tapKey(_ key: String) {
        VaultHaptics.impact(.light)
        if key == "del" {
            if !amountText.isEmpty { amountText.removeLast() }
        } else if key == "0" && amountText.isEmpty {
            return
        } else if amountText.count < 7 {
            amountText += key
        }
        model.amountUSD = Double(amountText) ?? 0
    }

    // MARK: - Payment Stage

    private var paymentStage: some View {
        VStack(spacing: 16) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Payment")
                        .font(.headline)
                    Text("Paying $\(Int(model.amountUSD)) - best price first")
                        .font(.caption)
                        .foregroundStyle(Color.vaultTextMuted)
                }
                Spacer()
            }

            instantSection
            bankSection
            balanceSection

            Text("Prices update every 30s - nothing charged yet.")
                .font(.caption2)
                .foregroundStyle(Color.vaultTextDim)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private var instantSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            sectionHeader("INSTANT - ARRIVES IN ~ 2 MIN")
            ForEach(PaymentMethodOption.all.filter { $0.isInstant }) { option in
                methodRow(option)
            }
        }
    }

    private var bankSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            sectionHeader("BANK - 3-5 BUSINESS DAYS - LOWEST FEE")
            ForEach(PaymentMethodOption.all.filter { !$0.isInstant }) { option in
                methodRow(option)
            }
        }
    }

    private var balanceSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            sectionHeader("USE YOUR BALANCE")
            Button {
                model.methodID = "usdc"
                VaultHaptics.selection()
            } label: {
                HStack(spacing: 12) {
                    TokenIconView(symbol: "USDC", accentHex: "#2775CA", size: 30)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("USDC balance")
                            .font(.subheadline.weight(.semibold))
                        Text("$9,400.00 available")
                            .font(.caption2)
                            .foregroundStyle(Color.vaultTextMuted)
                    }
                    Spacer()
                    Text("$0.00")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(Color.vaultMint)
                }
                .padding(12)
                .vaultGlass(cornerRadius: 16)
                .overlay(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .strokeBorder(model.methodID == "usdc" ? Color.vaultMint.opacity(0.6) : Color.clear, lineWidth: 1.2)
                )
            }
            .buttonStyle(.plain)
        }
    }

    private func sectionHeader(_ text: String) -> some View {
        Text(text)
            .font(.system(size: 10, weight: .heavy))
            .tracking(1.2)
            .foregroundStyle(Color.vaultTextDim)
    }

    private func methodRow(_ option: PaymentMethodOption) -> some View {
        let selected = model.methodID == option.id
        return Button {
            model.methodID = option.id
            model.processingFeePercent = option.id == "applepay" ? 0 : feePercent(from: option.feeLabel)
            VaultHaptics.selection()
        } label: {
            HStack(spacing: 12) {
                PaymentBrandChip(brand: option.brand)
                VStack(alignment: .leading, spacing: 2) {
                    Text(option.title)
                        .font(.subheadline.weight(.semibold))
                    Text(option.subtitle)
                        .font(.caption2)
                        .foregroundStyle(Color.vaultTextMuted)
                }
                Spacer(minLength: 8)
                Text(option.feeLabel)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(option.id == "applepay" ? Color.vaultMint : Color.vaultTextMuted)
                Image(systemName: selected ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 16))
                    .foregroundStyle(selected ? Color.vaultMint : Color.white.opacity(0.18))
            }
            .padding(12)
            .vaultGlass(cornerRadius: 16)
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .strokeBorder(selected ? Color.vaultMint.opacity(0.55) : Color.clear, lineWidth: 1.2)
            )
        }
        .buttonStyle(.plain)
    }

    private func feePercent(from label: String) -> Double {
        guard label.hasSuffix("%"), let value = Double(label.dropLast()) else { return 0 }
        return value / 100
    }

    // MARK: - Review Stage

    private var reviewStage: some View {
        VStack(spacing: 16) {
            VStack(spacing: 10) {
                Text("YOU'LL RECEIVE")
                    .font(.system(size: 10, weight: .heavy))
                    .tracking(1.4)
                    .foregroundStyle(Color.vaultTextDim)
                HStack(spacing: 8) {
                    TokenIconView(symbol: model.token.symbol, accentHex: model.token.accentHex, size: 26)
                    Text(model.formattedTokenAmount)
                        .font(.system(size: 26, weight: .heavy, design: .rounded))
                        .foregroundStyle(.white)
                }
                Text("\(model.token.name) - on-chain in ~2 minutes")
                    .font(.caption2)
                    .foregroundStyle(Color.vaultTextMuted)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 20)
            .vaultCard(cornerRadius: 22, highlight: LinearGradient(colors: [Color.vaultMint.opacity(0.35), Color.clear], startPoint: .top, endPoint: .bottom))

            VStack(spacing: 0) {
                sectionHeader("ORDER SUMMARY")
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.bottom, 10)
                summaryRow("You pay", "$\(formatTwo(model.amountUSD))", bold: false)
                summaryRow("Payment method", methodTitle, bold: false, icon: methodIcon)
                summaryRow("Processing fee (\(feeLabel))", "$\(formatTwo(model.processingFeeUSD))", bold: false)
                summaryRow("Network fee (est.)", "$\(formatTwo(model.networkFeeUSD))", bold: false)
                Divider().overlay(Color.vaultBorder).padding(.vertical, 10)
                summaryRow("Total charged", "$\(formatTwo(model.totalUSD))", bold: true)
            }
            .padding(14)
            .vaultGlass(cornerRadius: 18)

            VStack(spacing: 8) {
                HStack {
                    Text("Rate locked for")
                        .font(.caption)
                        .foregroundStyle(Color.vaultTextMuted)
                    Spacer()
                    Text(rateLockText)
                        .font(.caption.monospaced().weight(.semibold))
                        .foregroundStyle(Color.vaultAmber)
                }
                HStack {
                    Text("1 \(model.token.symbol) =")
                        .font(.caption)
                        .foregroundStyle(Color.vaultTextMuted)
                    Spacer()
                    Text(model.token.formattedPrice)
                        .font(.caption.monospaced().weight(.semibold))
                }
                HStack {
                    Text("Slippage protection")
                        .font(.caption)
                        .foregroundStyle(Color.vaultTextMuted)
                    Spacer()
                    Text("1.0%")
                        .font(.caption.monospaced().weight(.semibold))
                }
            }
            .padding(14)
            .vaultGlass(cornerRadius: 18)

            VStack(alignment: .leading, spacing: 10) {
                sectionHeader("WHAT HAPPENS NEXT")
                nextStep("You confirm the purchase", "Nothing is charged yet")
                nextStep("We buy \(model.token.symbol) at the locked rate", "Best price across venues")
                nextStep("Lands in Main Wallet", "You can send, swap or withdraw anytime")
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(14)
            .vaultGlass(cornerRadius: 18)
        }
    }

    private var rateLockText: String { "0:28" }

    private var methodTitle: String {
        PaymentMethodOption.all.first(where: { $0.id == model.methodID })?.title ?? "USDC balance"
    }
    private var methodIcon: String? {
        model.methodID == "applepay" ? "apple.logo" : nil
    }
    private var feeLabel: String {
        model.processingFeePercent == 0 ? "0%" : String(format: "%.2f%%", model.processingFeePercent * 100)
    }

    private func summaryRow(_ label: String, _ value: String, bold: Bool, icon: String? = nil) -> some View {
        HStack(spacing: 6) {
            Text(label)
                .font(.caption)
                .foregroundStyle(bold ? Color.vaultText : Color.vaultTextMuted)
            Spacer()
            if let icon {
                Image(systemName: icon).font(.caption2)
            }
            Text(value)
                .font(bold ? .subheadline.weight(.heavy) : .caption.weight(.medium))
                .foregroundStyle(bold ? Color.vaultMint : Color.vaultText)
                .monospacedDigit()
        }
        .padding(.vertical, 4)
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
                Text(ctaTitle)
                    .frame(maxWidth: .infinity)
            }
            .vaultButton(.prominent, cornerRadius: 18)
            .disabled(model.amountUSD <= 0)

            Text(ctaCaption)
                .font(.caption2)
                .foregroundStyle(Color.vaultTextDim)
        }
        .padding(.horizontal, 20)
        .padding(.top, 12)
        .padding(.bottom, 18)
        .background(.ultraThinMaterial)
        .overlay(alignment: .top) { Rectangle().fill(Color.vaultBorder).frame(height: 0.5) }
    }

    private var ctaTitle: String {
        switch stage {
        case .amount: return "Continue"
        case .payment: return "Continue - $\(Int(model.amountUSD))"
        case .review: return "Confirm purchase - $\(formatTwo(model.totalUSD))"
        }
    }

    private var ctaCaption: String {
        switch stage {
        case .amount: return "You'll set the funding source next"
        case .payment: return "Final review before anything is charged"
        case .review: return "Free to cancel - nothing is charged until you confirm"
        }
    }

    private func advance() {
        VaultHaptics.impact(.medium)
        switch stage {
        case .amount: withAnimation(.snappy) { stage = .payment }
        case .payment: withAnimation(.snappy) { stage = .review }
        case .review: complete()
        }
    }

    private func complete() {
        dismiss()
    }

    private func formatTwo(_ value: Double) -> String {
        let f = NumberFormatter()
        f.numberStyle = .decimal
        f.minimumFractionDigits = 2
        f.maximumFractionDigits = 2
        return f.string(from: NSNumber(value: value)) ?? String(format: "%.2f", value)
    }
}

// MARK: - Payment Brand Chip

struct PaymentBrandChip: View {
    let brand: PaymentMethodOption.PaymentBrand

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .fill(Color.white.opacity(0.06))
                .overlay(
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .strokeBorder(Color.vaultBorder, lineWidth: 1)
                )
            content
        }
        .frame(width: 42, height: 28)
    }

    @ViewBuilder
    private var content: some View {
        switch brand {
        case .applePay:
            Image(systemName: "apple.logo")
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(.white)
        case .visa:
            Text("VISA")
                .font(.system(size: 10, weight: .heavy, design: .serif))
                .italic()
                .foregroundStyle(Color(red: 0.10, green: 0.12, blue: 0.45))
                .colorMultiply(.white)
        case .mastercard:
            HStack(spacing: -5) {
                Circle().fill(Color(red: 0.92, green: 0.0, blue: 0.10)).frame(width: 13, height: 13)
                Circle().fill(Color(red: 0.98, green: 0.60, blue: 0.0)).frame(width: 13, height: 13).opacity(0.85)
            }
        case .paypal:
            Text("PayPal")
                .font(.system(size: 8, weight: .bold))
                .foregroundStyle(Color(red: 0.0, green: 0.44, blue: 0.73))
                .colorMultiply(.white)
        case .bank:
            Image(systemName: "building.columns")
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(Color.vaultTextMuted)
        case .stablecoin:
            TokenIconView(symbol: "USDC", accentHex: "#2775CA", size: 18)
        }
    }
}

