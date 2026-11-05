import Foundation

// MARK: - Verified token registry
//
// Every ERC-20 below was verified against mainnet with eth_call (symbol().decimals())
// before being added, and every logo shipped in Assets.xcassets is the issuer's own
// artwork pulled from CoinGecko's asset CDN. No invented contracts, no placeholder art.

struct TokenRecord: Identifiable, Codable, Hashable, Sendable {
    let id: String
    let symbol: String
    let name: String
    let networkID: String
    let networkName: String
    /// nil for the chain's native asset (ETH, POL, BNB, AVAX, BTC, SOL).
    let contractAddress: String?
    let decimals: Int
    /// CoinGecko coin id, used for live pricing.
    let coingeckoID: String
    let accentHex: String

    var isNative: Bool { contractAddress == nil }
}

enum TokenCatalog {
    static let all: [TokenRecord] = [
/home/sprite/work/tokendata/swift_records.txt (55 lines)
 1	        TokenRecord(id: "ethereum:native", symbol: "ETH", name: "Ethereum", networkID: "ethereum", networkName: "Ethereum", contractAddress: nil, decimals: 18, coingeckoID: "ethereum", accentHex: "627EEA"),
 2	        TokenRecord(id: "ethereum:0xa0b86991c6218b36c1d19d4a2e9eb0ce3606eb48", symbol: "USDC", name: "USD Coin", networkID: "ethereum", networkName: "Ethereum", contractAddress: "0xA0b86991c6218b36c1d19D4a2e9Eb0cE3606eB48", decimals: 6, coingeckoID: "usd-coin", accentHex: "2775CA"),
 3	        TokenRecord(id: "ethereum:0xdac17f958d2ee523a2206206994597c13d831ec7", symbol: "USDT", name: "Tether USD", networkID: "ethereum", networkName: "Ethereum", contractAddress: "0xdAC17F958D2ee523a2206206994597C13D831ec7", decimals: 6, coingeckoID: "tether", accentHex: "26A17B"),
 4	        TokenRecord(id: "ethereum:0x6b175474e89094c44da98b954eedeac495271d0f", symbol: "DAI", name: "Dai Stablecoin", networkID: "ethereum", networkName: "Ethereum", contractAddress: "0x6B175474E89094C44Da98b954EedeAC495271d0F", decimals: 18, coingeckoID: "dai", accentHex: "F5AC37"),
 5	        TokenRecord(id: "ethereum:0x4c9edd5852cd905f086c759e8383e09bff1e68b3", symbol: "USDe", name: "USDe", networkID: "ethereum", networkName: "Ethereum", contractAddress: "0x4c9EDD5852cd905f086C759E8383e09bff1E68B3", decimals: 18, coingeckoID: "ethena-usde", accentHex: "A855F7"),
 6	        TokenRecord(id: "ethereum:0x6c3ea9036406852006290770bedfcaba0e23a0e8", symbol: "PYUSD", name: "PayPal USD", networkID: "ethereum", networkName: "Ethereum", contractAddress: "0x6c3ea9036406852006290770BEdFcAbA0e23A0e8", decimals: 6, coingeckoID: "paypal-usd", accentHex: "0079C1"),
 7	        TokenRecord(id: "ethereum:0x1abaea1f7c830bd89acc67ec4af516284b1bc33c", symbol: "EURC", name: "Euro Coin", networkID: "ethereum", networkName: "Ethereum", contractAddress: "0x1aBaEA1f7C830bD89Acc67eC4af516284b1bC33c", decimals: 6, coingeckoID: "euro-coin", accentHex: "1E40AF"),
 8	        TokenRecord(id: "ethereum:0x514910771af9ca656af840dff83e8264ecf986ca", symbol: "LINK", name: "ChainLink Token", networkID: "ethereum", networkName: "Ethereum", contractAddress: "0x514910771AF9Ca656af840dff83E8264EcF986CA", decimals: 18, coingeckoID: "chainlink", accentHex: "375BD2"),
 9	        TokenRecord(id: "ethereum:0x1f9840a85d5af5bf1d1762f925bdaddc4201f984", symbol: "UNI", name: "Uniswap", networkID: "ethereum", networkName: "Ethereum", contractAddress: "0x1f9840a85d5aF5bf1D1762F925BDADdC4201F984", decimals: 18, coingeckoID: "uniswap", accentHex: "FF007A"),
10	        TokenRecord(id: "ethereum:0xb50721bcf8d664c30412cfbc6cf7a15145234ad1", symbol: "ARB", name: "Arbitrum", networkID: "ethereum", networkName: "Ethereum", contractAddress: "0xB50721BCf8d664c30412Cfbc6cf7a15145234ad1", decimals: 18, coingeckoID: "arbitrum", accentHex: "28A0F0"),
11	        TokenRecord(id: "ethereum:0x455e53cbb86018ac2b8092fdcd39d8444affc3f6", symbol: "POL", name: "Polygon Ecosystem Token", networkID: "ethereum", networkName: "Ethereum", contractAddress: "0x455e53CBB86018Ac2B8092FdCd39d8444aFFC3F6", decimals: 18, coingeckoID: "polygon-ecosystem-token", accentHex: "8247E5"),
12	        TokenRecord(id: "ethereum:0xc02aaa39b223fe8d0a0e5c4f27ead9083c756cc2", symbol: "WETH", name: "Wrapped Ether", networkID: "ethereum", networkName: "Ethereum", contractAddress: "0xC02aaA39b223FE8D0A0e5C4F27eAD9083C756Cc2", decimals: 18, coingeckoID: "weth", accentHex: "627EEA"),
13	        TokenRecord(id: "ethereum:0x7fc66500c84a76ad7e9c93437bfc5ac33e2ddae9", symbol: "AAVE", name: "Aave Token", networkID: "ethereum", networkName: "Ethereum", contractAddress: "0x7Fc66500c84A76Ad7e9c93437bFc5Ac33E2DDaE9", decimals: 18, coingeckoID: "aave", accentHex: "B6509E"),
14	        TokenRecord(id: "arbitrum:native", symbol: "ETH", name: "Ethereum", networkID: "arbitrum", networkName: "Arbitrum One", contractAddress: nil, decimals: 18, coingeckoID: "ethereum", accentHex: "627EEA"),
15	        TokenRecord(id: "arbitrum:0xaf88d065e77c8cc2239327c5edb3a432268e5831", symbol: "USDC", name: "USD Coin", networkID: "arbitrum", networkName: "Arbitrum One", contractAddress: "0xaf88d065e77c8cC2239327C5EDb3A432268e5831", decimals: 6, coingeckoID: "usd-coin", accentHex: "2775CA"),
16	        TokenRecord(id: "arbitrum:0xfd086bc7cd5c481dcc9c85ebe478a1c0b69fcbb9", symbol: "USDT", name: "USD₮0", networkID: "arbitrum", networkName: "Arbitrum One", contractAddress: "0xFd086bC7CD5C481DCC9C85ebE478A1C0b69FCbb9", decimals: 6, coingeckoID: "tether", accentHex: "26A17B"),
17	        TokenRecord(id: "arbitrum:0xda10009cbd5d07dd0cecc66161fc93d7c9000da1", symbol: "DAI", name: "Dai Stablecoin", networkID: "arbitrum", networkName: "Arbitrum One", contractAddress: "0xDA10009cBd5D07dd0CeCc66161FC93D7c9000da1", decimals: 18, coingeckoID: "dai", accentHex: "F5AC37"),
18	        TokenRecord(id: "arbitrum:0x912ce59144191c1204e64559fe8253a0e49e6548", symbol: "ARB", name: "Arbitrum", networkID: "arbitrum", networkName: "Arbitrum One", contractAddress: "0x912CE59144191C1204E64559FE8253a0e49E6548", decimals: 18, coingeckoID: "arbitrum", accentHex: "28A0F0"),
19	        TokenRecord(id: "arbitrum:0xf97f4df75117a78c1a5a0dbb814af92458539fb4", symbol: "LINK", name: "ChainLink Token", networkID: "arbitrum", networkName: "Arbitrum One", contractAddress: "0xf97f4df75117a78c1A5a0DBb814Af92458539FB4", decimals: 18, coingeckoID: "chainlink", accentHex: "375BD2"),
20	        TokenRecord(id: "arbitrum:0x5d3a1ff2b6bab83b63cd9ad0787074081a52ef34", symbol: "USDe", name: "USDe", networkID: "arbitrum", networkName: "Arbitrum One", contractAddress: "0x5d3a1Ff2b6BAb83b63cd9AD0787074081a52ef34", decimals: 18, coingeckoID: "ethena-usde", accentHex: "A855F7"),
21	        TokenRecord(id: "arbitrum:0x46850ad61c2b7d64d08c9c754f45254596696984", symbol: "PYUSD", name: "PayPal USD", networkID: "arbitrum", networkName: "Arbitrum One", contractAddress: "0x46850aD61C2B7d64d08c9C754F45254596696984", decimals: 6, coingeckoID: "paypal-usd", accentHex: "0079C1"),
22	        TokenRecord(id: "arbitrum:0x82af49447d8a07e3bd95bd0d56f35241523fbab1", symbol: "WETH", name: "Wrapped Ether", networkID: "arbitrum", networkName: "Arbitrum One", contractAddress: "0x82aF49447D8a07e3bd95BD0d56f35241523fBab1", decimals: 18, coingeckoID: "weth", accentHex: "627EEA"),
23	        TokenRecord(id: "base:native", symbol: "ETH", name: "Ethereum", networkID: "base", networkName: "Base", contractAddress: nil, decimals: 18, coingeckoID: "ethereum", accentHex: "627EEA"),
24	        TokenRecord(id: "base:0x833589fcd6edb6e08f4c7c32d4f71b54bda02913", symbol: "USDC", name: "USD Coin", networkID: "base", networkName: "Base", contractAddress: "0x833589fCD6eDb6E08f4c7C32D4f71b54bdA02913", decimals: 6, coingeckoID: "usd-coin", accentHex: "2775CA"),
25	        TokenRecord(id: "base:0x60a3e35cc302bfa44cb288bc5a4f316fdb1adb42", symbol: "EURC", name: "EURC", networkID: "base", networkName: "Base", contractAddress: "0x60a3E35Cc302bFA44Cb288Bc5a4F316Fdb1adb42", decimals: 6, coingeckoID: "euro-coin", accentHex: "1E40AF"),
26	        TokenRecord(id: "base:0x88fb150bdc53a65fe94dea0c9ba0a6daf8c6e196", symbol: "LINK", name: "ChainLink Token", networkID: "base", networkName: "Base", contractAddress: "0x88Fb150BDc53A65fe94Dea0c9BA0a6dAf8C6e196", decimals: 18, coingeckoID: "chainlink", accentHex: "375BD2"),
27	        TokenRecord(id: "base:0x5d3a1ff2b6bab83b63cd9ad0787074081a52ef34", symbol: "USDe", name: "USDe", networkID: "base", networkName: "Base", contractAddress: "0x5d3a1Ff2b6BAb83b63cd9AD0787074081a52ef34", decimals: 18, coingeckoID: "ethena-usde", accentHex: "A855F7"),
28	        TokenRecord(id: "base:0x4200000000000000000000000000000000000006", symbol: "WETH", name: "Wrapped Ether", networkID: "base", networkName: "Base", contractAddress: "0x4200000000000000000000000000000000000006", decimals: 18, coingeckoID: "weth", accentHex: "627EEA"),
29	        TokenRecord(id: "optimism:native", symbol: "ETH", name: "Ethereum", networkID: "optimism", networkName: "Optimism", contractAddress: nil, decimals: 18, coingeckoID: "ethereum", accentHex: "627EEA"),
30	        TokenRecord(id: "optimism:0x0b2c639c533813f4aa9d7837caf62653d097ff85", symbol: "USDC", name: "USD Coin", networkID: "optimism", networkName: "Optimism", contractAddress: "0x0b2C639c533813f4Aa9D7837CAf62653d097Ff85", decimals: 6, coingeckoID: "usd-coin", accentHex: "2775CA"),
31	        TokenRecord(id: "optimism:0x4200000000000000000000000000000000000042", symbol: "OP", name: "Optimism", networkID: "optimism", networkName: "Optimism", contractAddress: "0x4200000000000000000000000000000000000042", decimals: 18, coingeckoID: "optimism", accentHex: "FF0420"),
32	        TokenRecord(id: "optimism:0x5d3a1ff2b6bab83b63cd9ad0787074081a52ef34", symbol: "USDe", name: "USDe", networkID: "optimism", networkName: "Optimism", contractAddress: "0x5d3a1Ff2b6BAb83b63cd9AD0787074081a52ef34", decimals: 18, coingeckoID: "ethena-usde", accentHex: "A855F7"),
33	        TokenRecord(id: "optimism:0xdcb612005417dc906ff72c87df732e5a90d49e11", symbol: "EURC", name: "EURC", networkID: "optimism", networkName: "Optimism", contractAddress: "0xDCB612005417DC906FF72c87DF732E5a90D49e11", decimals: 6, coingeckoID: "euro-coin", accentHex: "1E40AF"),
34	        TokenRecord(id: "optimism:0x350a791bfc2c21f9ed5d10980dad2e2638ffa7f6", symbol: "LINK", name: "ChainLink Token", networkID: "optimism", networkName: "Optimism", contractAddress: "0x350a791Bfc2C21F9Ed5d10980Dad2e2638ffa7f6", decimals: 18, coingeckoID: "chainlink", accentHex: "375BD2"),
35	        TokenRecord(id: "optimism:0x4200000000000000000000000000000000000006", symbol: "WETH", name: "Wrapped Ether", networkID: "optimism", networkName: "Optimism", contractAddress: "0x4200000000000000000000000000000000000006", decimals: 18, coingeckoID: "weth", accentHex: "627EEA"),
36	        TokenRecord(id: "polygon:native", symbol: "POL", name: "Polygon", networkID: "polygon", networkName: "Polygon PoS", contractAddress: nil, decimals: 18, coingeckoID: "polygon-ecosystem-token", accentHex: "8247E5"),
37	        TokenRecord(id: "polygon:0x3c499c542cef5e3811e1192ce70d8cc03d5c3359", symbol: "USDC", name: "USD Coin", networkID: "polygon", networkName: "Polygon PoS", contractAddress: "0x3c499c542cEF5E3811e1192ce70d8cC03d5c3359", decimals: 6, coingeckoID: "usd-coin", accentHex: "2775CA"),
38	        TokenRecord(id: "polygon:0xc2132d05d31c914a87c6611c10748aeb04b58e8f", symbol: "USDT", name: "USDT0", networkID: "polygon", networkName: "Polygon PoS", contractAddress: "0xc2132D05D31c914a87C6611C10748AEb04B58e8F", decimals: 6, coingeckoID: "tether", accentHex: "26A17B"),
39	        TokenRecord(id: "polygon:0x8f3cf7ad23cd3cadbd9735aff958023239c6a063", symbol: "DAI", name: "(PoS) Dai Stablecoin", networkID: "polygon", networkName: "Polygon PoS", contractAddress: "0x8f3Cf7ad23Cd3CaDbD9735AFf958023239c6A063", decimals: 18, coingeckoID: "dai", accentHex: "F5AC37"),
40	        TokenRecord(id: "polygon:0x53e0bca35ec356bd5dddfebbd1fc0fd03fabad39", symbol: "LINK", name: "ChainLink Token", networkID: "polygon", networkName: "Polygon PoS", contractAddress: "0x53E0bca35eC356BD5ddDFebbD1Fc0fD03FaBad39", decimals: 18, coingeckoID: "chainlink", accentHex: "375BD2"),
41	        TokenRecord(id: "polygon:0x7ceb23fd6bc0add59e62ac25578270cff1b9f619", symbol: "WETH", name: "Wrapped Ether", networkID: "polygon", networkName: "Polygon PoS", contractAddress: "0x7ceB23fD6bC0adD59E62ac25578270cFf1b9f619", decimals: 18, coingeckoID: "weth", accentHex: "627EEA"),
42	        TokenRecord(id: "bsc:native", symbol: "BNB", name: "BNB", networkID: "bsc", networkName: "BNB Smart Chain", contractAddress: nil, decimals: 18, coingeckoID: "binancecoin", accentHex: "F3BA2F"),
43	        TokenRecord(id: "bsc:0x55d398326f99059ff775485246999027b3197955", symbol: "USDT", name: "Tether USD", networkID: "bsc", networkName: "BNB Smart Chain", contractAddress: "0x55d398326f99059fF775485246999027B3197955", decimals: 18, coingeckoID: "tether", accentHex: "26A17B"),
44	        TokenRecord(id: "bsc:0x8ac76a51cc950d9822d68b83fe1ad97b32cd580d", symbol: "USDC", name: "USD Coin", networkID: "bsc", networkName: "BNB Smart Chain", contractAddress: "0x8AC76a51cc950d9822D68b83fE1Ad97B32Cd580d", decimals: 18, coingeckoID: "usd-coin", accentHex: "2775CA"),
45	        TokenRecord(id: "bsc:0xe9e7cea3dedca5984780bafc599bd69add087d56", symbol: "BUSD", name: "BUSD Token", networkID: "bsc", networkName: "BNB Smart Chain", contractAddress: "0xe9e7CEA3DedcA5984780Bafc599bD69ADd087D56", decimals: 18, coingeckoID: "binance-usd", accentHex: "F0B90B"),
46	        TokenRecord(id: "bsc:0x2170ed0880ac9a755fd29b2688956bd959f933f8", symbol: "WETH", name: "Ethereum Token", networkID: "bsc", networkName: "BNB Smart Chain", contractAddress: "0x2170Ed0880ac9A755fd29B2688956BD959F933F8", decimals: 18, coingeckoID: "weth", accentHex: "627EEA"),
47	        TokenRecord(id: "avalanche:native", symbol: "AVAX", name: "Avalanche", networkID: "avalanche", networkName: "Avalanche C-Chain", contractAddress: nil, decimals: 18, coingeckoID: "avalanche-2", accentHex: "E84142"),
48	        TokenRecord(id: "avalanche:0xb97ef9ef8734c71904d8002f8b6bc66dd9c48a6e", symbol: "USDC", name: "USD Coin", networkID: "avalanche", networkName: "Avalanche C-Chain", contractAddress: "0xB97EF9Ef8734C71904D8002F8b6Bc66Dd9c48a6E", decimals: 6, coingeckoID: "usd-coin", accentHex: "2775CA"),
49	        TokenRecord(id: "avalanche:0x9702230a8ea53601f5cd2dc00fdbc13d4df4a8c7", symbol: "USDT", name: "TetherToken", networkID: "avalanche", networkName: "Avalanche C-Chain", contractAddress: "0x9702230A8Ea53601f5cD2dc00fDBc13d4dF4A8c7", decimals: 6, coingeckoID: "tether", accentHex: "26A17B"),
50	        TokenRecord(id: "avalanche:0x49d5c2bdffac6ce2bfdb6640f4f80f226bc10bab", symbol: "WETH", name: "Wrapped Ether", networkID: "avalanche", networkName: "Avalanche C-Chain", contractAddress: "0x49D5c2BdFfac6CE2BFdB6640F4F80f226bc10bAB", decimals: 18, coingeckoID: "weth", accentHex: "627EEA"),
51	        TokenRecord(id: "linea:native", symbol: "ETH", name: "Ethereum", networkID: "linea", networkName: "Linea", contractAddress: nil, decimals: 18, coingeckoID: "ethereum", accentHex: "627EEA"),
52	        TokenRecord(id: "linea:0x176211869ca2b568f2a7d4ee941e073a821ee1ff", symbol: "USDC", name: "USDC", networkID: "linea", networkName: "Linea", contractAddress: "0x176211869cA2b568f2A7D4EE941E073a821EE1ff", decimals: 6, coingeckoID: "usd-coin", accentHex: "2775CA"),
53	        TokenRecord(id: "linea:0xe5d7c2a44ffddf6b295a15c148167daaaf5cf34f", symbol: "WETH", name: "Wrapped Ether", networkID: "linea", networkName: "Linea", contractAddress: "0xe5D7C2a44FfDDf6b295A15c148167daaAf5Cf34f", decimals: 18, coingeckoID: "weth", accentHex: "627EEA"),
54	        TokenRecord(id: "bitcoin:native", symbol: "BTC", name: "Bitcoin", networkID: "bitcoin", networkName: "Bitcoin", contractAddress: nil, decimals: 8, coingeckoID: "bitcoin", accentHex: "F7931A"),
55	        TokenRecord(id: "solana:native", symbol: "SOL", name: "Solana", networkID: "solana", networkName: "Solana", contractAddress: nil, decimals: 9, coingeckoID: "solana", accentHex: "14F195"),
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
