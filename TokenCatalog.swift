import Foundation

// MARK: - Verified token registry
//
// Keep this catalogue as Swift source. Do not paste generated-file paths or line
// numbers into this array: every element must be a TokenRecord expression.

struct TokenRecord: Identifiable, Codable, Hashable, Sendable {
    let id: String
    let symbol: String
    let name: String
    let networkID: String
    let networkName: String
    /// nil for the chain's native asset.
    let contractAddress: String?
    let decimals: Int
    /// CoinGecko coin id, used for live pricing.
    let coingeckoID: String
    let accentHex: String

    var isNative: Bool { contractAddress == nil }
}

enum TokenCatalog {
    static let all: [TokenRecord] = [
        TokenRecord(id: "ethereum:native", symbol: "ETH", name: "Ethereum", networkID: "ethereum", networkName: "Ethereum", contractAddress: nil, decimals: 18, coingeckoID: "ethereum", accentHex: "627EEA"),
        TokenRecord(id: "ethereum:0xa0b86991c6218b36c1d19d4a2e9eb0ce3606eb48", symbol: "USDC", name: "USD Coin", networkID: "ethereum", networkName: "Ethereum", contractAddress: "0xA0b86991c6218b36c1d19D4a2e9Eb0cE3606eB48", decimals: 6, coingeckoID: "usd-coin", accentHex: "2775CA"),
        TokenRecord(id: "ethereum:0xdac17f958d2ee523a2206206994597c13d831ec7", symbol: "USDT", name: "Tether USD", networkID: "ethereum", networkName: "Ethereum", contractAddress: "0xdAC17F958D2ee523a2206206994597C13D831ec7", decimals: 6, coingeckoID: "tether", accentHex: "26A17B"),
        TokenRecord(id: "ethereum:0x6b175474e89094c44da98b954eedeac495271d0f", symbol: "DAI", name: "Dai Stablecoin", networkID: "ethereum", networkName: "Ethereum", contractAddress: "0x6B175474E89094C44Da98b954EedeAC495271d0F", decimals: 18, coingeckoID: "dai", accentHex: "F5AC37"),
        TokenRecord(id: "ethereum:0xc02aaa39b223fe8d0a0e5c4f27ead9083c756cc2", symbol: "WETH", name: "Wrapped Ether", networkID: "ethereum", networkName: "Ethereum", contractAddress: "0xC02aaA39b223FE8D0A0e5C4F27eAD9083C756Cc2", decimals: 18, coingeckoID: "weth", accentHex: "627EEA"),
        TokenRecord(id: "arbitrum:native", symbol: "ETH", name: "Ethereum", networkID: "arbitrum", networkName: "Arbitrum One", contractAddress: nil, decimals: 18, coingeckoID: "ethereum", accentHex: "627EEA"),
        TokenRecord(id: "arbitrum:0xaf88d065e77c8cc2239327c5edb3a432268e5831", symbol: "USDC", name: "USD Coin", networkID: "arbitrum", networkName: "Arbitrum One", contractAddress: "0xaf88d065e77c8cC2239327C5EDb3A432268e5831", decimals: 6, coingeckoID: "usd-coin", accentHex: "2775CA"),
        TokenRecord(id: "arbitrum:0x82af49447d8a07e3bd95bd0d56f35241523fbab1", symbol: "WETH", name: "Wrapped Ether", networkID: "arbitrum", networkName: "Arbitrum One", contractAddress: "0x82aF49447D8a07e3bd95BD0d56f35241523fBab1", decimals: 18, coingeckoID: "weth", accentHex: "627EEA"),
        TokenRecord(id: "base:native", symbol: "ETH", name: "Ethereum", networkID: "base", networkName: "Base", contractAddress: nil, decimals: 18, coingeckoID: "ethereum", accentHex: "627EEA"),
        TokenRecord(id: "base:0x833589fcd6edb6e08f4c7c32d4f71b54bda02913", symbol: "USDC", name: "USD Coin", networkID: "base", networkName: "Base", contractAddress: "0x833589fCD6eDb6E08f4c7C32D4f71b54bdA02913", decimals: 6, coingeckoID: "usd-coin", accentHex: "2775CA"),
        TokenRecord(id: "base:0x4200000000000000000000000000000000000006", symbol: "WETH", name: "Wrapped Ether", networkID: "base", networkName: "Base", contractAddress: "0x4200000000000000000000000000000000000006", decimals: 18, coingeckoID: "weth", accentHex: "627EEA"),
        TokenRecord(id: "optimism:native", symbol: "ETH", name: "Ethereum", networkID: "optimism", networkName: "Optimism", contractAddress: nil, decimals: 18, coingeckoID: "ethereum", accentHex: "627EEA"),
        TokenRecord(id: "optimism:0x0b2c639c533813f4aa9d7837caf62653d097ff85", symbol: "USDC", name: "USD Coin", networkID: "optimism", networkName: "Optimism", contractAddress: "0x0b2C639c533813f4Aa9D7837CAf62653d097Ff85", decimals: 6, coingeckoID: "usd-coin", accentHex: "2775CA"),
        TokenRecord(id: "polygon:native", symbol: "POL", name: "Polygon", networkID: "polygon", networkName: "Polygon PoS", contractAddress: nil, decimals: 18, coingeckoID: "polygon-ecosystem-token", accentHex: "8247E5"),
        TokenRecord(id: "polygon:0x3c499c542cef5e3811e1192ce70d8cc03d5c3359", symbol: "USDC", name: "USD Coin", networkID: "polygon", networkName: "Polygon PoS", contractAddress: "0x3c499c542cEF5E3811e1192ce70d8cC03d5c3359", decimals: 6, coingeckoID: "usd-coin", accentHex: "2775CA"),
        TokenRecord(id: "bsc:native", symbol: "BNB", name: "BNB", networkID: "bsc", networkName: "BNB Smart Chain", contractAddress: nil, decimals: 18, coingeckoID: "binancecoin", accentHex: "F3BA2F"),
        TokenRecord(id: "avalanche:native", symbol: "AVAX", name: "Avalanche", networkID: "avalanche", networkName: "Avalanche C-Chain", contractAddress: nil, decimals: 18, coingeckoID: "avalanche-2", accentHex: "E84142"),
        TokenRecord(id: "linea:native", symbol: "ETH", name: "Ethereum", networkID: "linea", networkName: "Linea", contractAddress: nil, decimals: 18, coingeckoID: "ethereum", accentHex: "627EEA"),
        TokenRecord(id: "bitcoin:native", symbol: "BTC", name: "Bitcoin", networkID: "bitcoin", networkName: "Bitcoin", contractAddress: nil, decimals: 8, coingeckoID: "bitcoin", accentHex: "F7931A"),
        TokenRecord(id: "solana:native", symbol: "SOL", name: "Solana", networkID: "solana", networkName: "Solana", contractAddress: nil, decimals: 9, coingeckoID: "solana", accentHex: "14F195")
    ]

    static func records(for networkID: String) -> [TokenRecord] {
        all.filter { $0.networkID == networkID }
    }

    static func native(for networkID: String) -> TokenRecord? {
        all.first { $0.networkID == networkID && $0.isNative }
    }

    static func record(id: String) -> TokenRecord? {
        all.first { $0.id == id }
    }

    static func record(networkID: String, symbol: String) -> TokenRecord? {
        all.first { $0.networkID == networkID && $0.symbol.caseInsensitiveCompare(symbol) == .orderedSame }
    }

    static func record(networkID: String, contract: String) -> TokenRecord? {
        all.first { $0.networkID == networkID && $0.contractAddress?.caseInsensitiveCompare(contract) == .orderedSame }
    }

    /// Collapses case-insensitive duplicate symbols so the UI never shows two "USDC" rows.
    static func deduplicated(_ tokens: [TokenAsset]) -> [TokenAsset] {
        var seen = Set<String>()
        return tokens.filter { seen.insert($0.symbol.uppercased()).inserted }
    }

    static func asset(for record: TokenRecord,
                      balance: Double = 0,
                      priceUSD: Double = 0,
                      change24h: Double = 0) -> TokenAsset {
        TokenAsset(id: record.id,
                   symbol: record.symbol,
                   name: record.name,
                   networkID: record.networkID,
                   networkName: record.networkName,
                   priceUSD: priceUSD,
                   change24h: change24h,
                   balance: balance,
                   accentHex: record.accentHex,
                   contractAddress: record.contractAddress,
                   decimals: record.decimals,
                   coingeckoID: record.coingeckoID)
    }

    /// Full catalogue for one chain: native asset first, then verified tokens.
    static func assets(for network: BlockchainNetwork,
                       prices: [String: MarketQuote] = [:]) -> [TokenAsset] {
        records(for: network.id).map { record in
            let quote = prices[record.coingeckoID]
            return asset(for: record, priceUSD: quote?.priceUSD ?? 0, change24h: quote?.change24h ?? 0)
        }
    }

    static var coingeckoIDs: [String] {
        Array(Set(all.map(\.coingeckoID))).sorted()
    }
}

// MARK: - Unit conversion

extension TokenRecord {
    /// Converts raw token units (as returned by balanceOf) to a human decimal value
    /// without going through Double for the integer part.
    func amount(from units: Data) -> Double {
        let normalised = Wei.normalize(units)
        guard !normalised.isEmpty else { return 0 }
        var value = Decimal(0)
        for byte in normalised { value = value * 256 + Decimal(byte) }
        var scale = Decimal(1)
        for _ in 0..<decimals { scale *= 10 }
        let human = value / scale
        return NSDecimalNumber(decimal: human).doubleValue
    }
}
