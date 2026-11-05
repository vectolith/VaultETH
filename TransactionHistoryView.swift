import SwiftUI

/// Shows all transactions sent from the currently selected wallet across all blockchains.
struct TransactionHistoryView: View {
    @EnvironmentObject private var store: WalletStore

    enum Filter: String, CaseIterable, Identifiable {
        case all = "All"
        case confirmed = "Confirmed"
        case pending = "Pending"
        var id: String { rawValue }
    }

    @State private var selectedFilter: Filter = .all
    @State private var showClearConfirmation = false
    @State private var selectedTx: SentTransaction?

    private var allTransactions: [SentTransaction] {
        guard let addr = store.selectedAccount?.address else { return [] }
        return store.sentTransactions.filter {
            $0.walletAddress.lowercased() == addr.lowercased()
        }
    }

    private var filteredTransactions: [SentTransaction] {
        switch selectedFilter {
        case .all:
            return allTransactions
        case .confirmed:
            return allTransactions.filter { $0.status == .confirmed }
        case .pending:
            return allTransactions.filter { $0.status == .pending }
        }
    }

    private var activityHeader: some View {
        HStack(alignment: .firstTextBaseline) {
            (Text("Activity").foregroundStyle(.primary) + Text(".").foregroundStyle(Color.vaultMint))
                .font(.system(size: 32, weight: .heavy, design: .rounded))
            Spacer()
            Menu {
                Button {
                    Task { await store.refreshPendingTransactions() }
                } label: {
                    Label("Refresh On-Chain Receipts", systemImage: "arrow.clockwise")
                }
                if !allTransactions.isEmpty {
                    Divider()
                    Button(role: .destructive) {
                        showClearConfirmation = true
                    } label: {
                        Label("Clear Local History", systemImage: "trash")
                    }
                }
            } label: {
                Image(systemName: "ellipsis.circle")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(Color.vaultMint)
            }
            .buttonStyle(PressableStyle())
        }
        .padding(.horizontal, 18)
        .padding(.top, 2)
    }

    private struct ActivityDay: Identifiable {
        let id: String
        let title: String
        let transactions: [SentTransaction]
    }

    private var groupedTransactions: [ActivityDay] {
        let cal = Calendar.current
        let formatter = DateFormatter()
        formatter.dateFormat = "EEEE, MMM d"

        var order: [String] = []
        var bucket: [String: [SentTransaction]] = [:]

        for tx in filteredTransactions.sorted(by: { $0.date > $1.date }) {
            let label: String
            if cal.isDateInToday(tx.date) {
                label = "TODAY"
            } else if cal.isDateInYesterday(tx.date) {
                label = "YESTERDAY"
            } else {
                label = formatter.string(from: tx.date).uppercased()
            }
            if bucket[label] == nil {
                order.append(label)
                bucket[label] = []
            }
            bucket[label]?.append(tx)
        }

        return order.map { ActivityDay(id: $0, title: $0, transactions: bucket[$0] ?? []) }
    }

    private func rowButton(_ tx: SentTransaction) -> some View {
        Button {
            selectedTx = tx
        } label: {
            TimelineRow(tx: tx)
        }
        .buttonStyle(.plain)
        .contextMenu {
            Button("Copy Hash", systemImage: "doc.on.doc") {
                UIPasteboard.general.string = tx.hash
                VaultHaptics.success()
            }
            Button("Copy Recipient", systemImage: "wallet.pass") {
                UIPasteboard.general.string = tx.toAddress
                VaultHaptics.success()
            }
            let explorerBase = tx.blockExplorerURL ?? "https://etherscan.io"
            if let url = URL(string: "\(explorerBase)/tx/\(tx.hash)") {
                ShareLink("Share on Explorer", item: url)
            }
            Divider()
            Button(role: .destructive) {
                store.deleteTransaction(id: tx.id)
            } label: {
                Label("Remove from History", systemImage: "trash")
            }
        }
    }

    var body: some View {
        Group {
            if allTransactions.isEmpty {
                VaultEmptyState(
                    icon: "clock.arrow.circlepath",
                    title: "No Activity Yet",
                    message: "Broadcasted multi-chain transfers will appear here in real-time."
                )
            } else {
                ScrollView {
                    VStack(spacing: 14) {
                        activityHeader

                        // Filter chips
                        HStack(spacing: 8) {
                            ForEach(Filter.allCases) { filter in
                                Button {
                                    UISelectionFeedbackGenerator().selectionChanged()
                                    withAnimation(.easeInOut(duration: 0.15)) { selectedFilter = filter }
                                } label: {
                                    Text(filter.rawValue)
                                        .font(.footnote.weight(.semibold))
                                        .foregroundStyle(selectedFilter == filter ? Color.black.opacity(0.85) : Color.vaultTextDim)
                                        .padding(.horizontal, 14)
                                        .padding(.vertical, 8)
                                        .background(Capsule().fill(selectedFilter == filter ? Color.vaultMint : Color.white.opacity(0.06)))
                                        .overlay(Capsule().strokeBorder(Color.white.opacity(selectedFilter == filter ? 0 : 0.10), lineWidth: 1))
                                }
                                .buttonStyle(.plain)
                            }
                            Spacer()
                        }
                        .padding(.horizontal, 2)
                        .padding(.bottom, 6)

                        // Day-grouped timeline
                        ForEach(groupedTransactions) { day in
                            VStack(alignment: .leading, spacing: 0) {
                                Text(day.title)
                                    .font(.caption2.weight(.bold))
                                    .tracking(1.1)
                                    .foregroundStyle(Color.vaultMint.opacity(0.85))
                                    .padding(.horizontal, 16)
                                    .padding(.top, 14)
                                    .padding(.bottom, 4)

                                ForEach(Array(day.transactions.enumerated()), id: \.element.id) { idx, tx in
                                    rowButton(tx)
                                    if idx < day.transactions.count - 1 {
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
                    }
                        .padding(.horizontal, 18)
                        .padding(.vertical, 12)
                }
            }
        }
        .background(VaultCarbonBackground().ignoresSafeArea())
        .refreshable {
            await store.refreshPendingTransactions()
        }
        .task {
            await store.refreshPendingTransactions()
        }
        .toolbar(.hidden, for: .navigationBar)
        .sheet(item: $selectedTx) { tx in
            NavigationStack {
                TransactionDetailSheet(tx: tx)
            }
        }
        .confirmationDialog(
            "Clear activity record for this vault?",
            isPresented: $showClearConfirmation,
            titleVisibility: .visible
        ) {
            Button("Clear Local History", role: .destructive) {
                if let addr = store.selectedAccount?.address {
                    store.clearHistory(for: addr)
                }
            }
        } message: {
            Text("This deletes cached records on this device only. Public blockchain records are permanent.")
        }
    }
}

// MARK: - Timeline Row

private struct TimelineRow: View {
    let tx: SentTransaction

    var body: some View {
        HStack(spacing: 12) {
            TokenIconView(symbol: tx.symbol ?? "ETH", accentHex: "00D632", size: 34)

            VStack(alignment: .leading, spacing: 3) {
                Text("Sent")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.primary)
                Text(subtitle)
                    .font(.caption)
                    .foregroundStyle(Color.vaultTextDim)
                    .lineLimit(1)
            }

            Spacer(minLength: 8)

            VStack(alignment: .trailing, spacing: 3) {
                Text("-\(tx.amountETH) \(tx.symbol ?? "ETH")")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.primary)
                HStack(spacing: 5) {
                    Circle().fill(statusColor).frame(width: 5, height: 5)
                    Text(tx.date, style: .time)
                        .font(.caption2)
                        .foregroundStyle(Color.vaultTextDim)
                }
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .contentShape(Rectangle())
    }

    private var subtitle: String {
        let addr = tx.toENSName ?? shortAddress(tx.toAddress)
        if let net = tx.networkName { return "\(net) · \(addr)" }
        return addr
    }

    private var statusColor: Color {
        switch tx.status {
        case .pending: return Color.vaultAmber
        case .confirmed: return Color.vaultEmerald
        case .failed: return Color.red
        }
    }

    private func shortAddress(_ addr: String) -> String {
        guard addr.count >= 12 else { return addr }
        return "\(addr.prefix(6))…\(addr.suffix(4))"
    }
}

// MARK: - Transaction Detail Sheet

private struct TransactionDetailSheet: View {
    @Environment(\.dismiss) private var dismiss
    let tx: SentTransaction

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                VaultIdenticon(address: tx.toAddress, size: 54, showGlow: true)
                    .padding(.top, 10)

                VStack(spacing: 4) {
                    Text("-\(tx.amountETH) \(tx.symbol ?? "ETH")")
                        .font(.system(size: 34, weight: .bold, design: .rounded))
                    Text(tx.status.rawValue.capitalized)
                        .font(.caption.bold())
                        .foregroundStyle(statusColor)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 4)
                        .background(statusColor.opacity(0.12), in: Capsule())
                }

                VStack(spacing: 12) {
                    detailItem(title: "Blockchain Network", value: tx.networkName ?? "Ethereum", monospaced: false)
                    detailItem(title: "Recipient Address", value: tx.toAddress, monospaced: true)
                    if let ens = tx.toENSName {
                        detailItem(title: "ENS Domain", value: ens, monospaced: false)
                    }
                    detailItem(title: "Timestamp", value: tx.date.formatted(date: .long, time: .standard), monospaced: false)
                    detailItem(title: "Transaction Hash", value: tx.hash, monospaced: true)
                }
                .padding(18)
                .vaultGlass(cornerRadius: 18)

                let explorerBase = tx.blockExplorerURL ?? "https://etherscan.io"
                if let url = URL(string: "\(explorerBase)/tx/\(tx.hash)") {
                    Link(destination: url) {
                        Label("Inspect on \(tx.networkName ?? "Block") Explorer ↗", systemImage: "safari")
                            .frame(maxWidth: .infinity)
                    }
                    .vaultButton(.glass, cornerRadius: 14)
                }
            }
            .padding(16)
        }
        .background(VaultCarbonBackground().ignoresSafeArea())
        .navigationTitle("Transaction Details")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button("Done") { dismiss() }
            }
        }
    }

    private var statusColor: Color {
        switch tx.status {
        case .pending: return Color.vaultAmber
        case .confirmed: return Color.vaultEmerald
        case .failed: return Color.red
        }
    }

    private func detailItem(title: String, value: String, monospaced: Bool) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title).font(.caption).foregroundStyle(.secondary)
            Text(value)
                .font(monospaced ? .caption.monospaced() : .caption)
                .foregroundStyle(.primary)
                .textSelection(.enabled)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
