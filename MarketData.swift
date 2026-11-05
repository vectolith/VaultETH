import Foundation

// MARK: - Live market data (CoinGecko)

/// A single live price snapshot for one CoinGecko coin id.
struct MarketQuote: Codable, Hashable, Sendable {
    let priceUSD: Double
    let change24h: Double
    let marketCapUSD: Double?
    let updatedAt: Date

    var isStale: Bool { Date().timeIntervalSince(updatedAt) > 900 }
}

/// Batched, cached price oracle. One request covers every asset in the wallet
/// (CoinGecko's /simple/price endpoint), cached on disk for two minutes so a
/// pull-to-refresh storm or a rate limit never leaves the UI blank.
enum MarketPriceService {
    static let endpoint = URL(string: "https://api.coingecko.com/api/v3/simple/price")!
    private static let cacheKey = "vaulteth.market.cache.v2"
    private static let ttl: TimeInterval = 120

    struct Snapshot {
        let quotes: [String: MarketQuote]
        /// true when the values came from the network, false when served from cache.
        let isLive: Bool
    }

    private struct Cached: Codable {
        var price: Double
        var change: Double
        var cap: Double?
        var at: Double
    }

    private struct Raw: Decodable {
        let usd: Double?
        let change: Double?
        let cap: Double?

        enum CodingKeys: String, CodingKey {
            case usd
            case change = "usd_24h_change"
            case cap = "usd_market_cap"
        }
    }

    // MARK: Cache

    private static func loadCache() -> [String: Cached] {
        guard let data = UserDefaults.standard.data(forKey: cacheKey),
              let decoded = try? JSONDecoder().decode([String: Cached].self, from: data)
        else { return [:] }
        return decoded
    }

    private static func saveCache(_ cache: [String: Cached]) {
        guard let data = try? JSONEncoder().encode(cache) else { return }
        UserDefaults.standard.set(data, forKey: cacheKey)
    }

    private static func snapshot(from cache: [String: Cached], ids: [String]) -> [String: MarketQuote] {
        var quotes: [String: MarketQuote] = [:]
        for id in ids {
            guard let entry = cache[id] else { continue }
            quotes[id] = MarketQuote(priceUSD: entry.price,
                                     change24h: entry.change,
                                     marketCapUSD: entry.cap,
                                     updatedAt: Date(timeIntervalSince1970: entry.at))
        }
        return quotes
    }

    // MARK: Fetch

    /// Returns quotes for the requested coin ids. Never throws: on failure it
    /// degrades to the last cached values (possibly empty on first launch).
    static func quotes(for ids: [String], force: Bool = false) async -> Snapshot {
        let ids = Array(Set(ids.filter { !$0.isEmpty })).sorted()
        guard !ids.isEmpty else { return Snapshot(quotes: [:], isLive: false) }

        var cache = loadCache()
        let now = Date().timeIntervalSince1970
        let fresh = ids.allSatisfy { id in
            if let entry = cache[id] { return now - entry.at < ttl } else { return false }
        }
        if fresh && !force {
            return Snapshot(quotes: snapshot(from: cache, ids: ids), isLive: false)
        }

        var components = URLComponents(url: endpoint, resolvingAgainstBaseURL: false)
        components?.queryItems = [
            URLQueryItem(name: "ids", value: ids.joined(separator: ",")),
            URLQueryItem(name: "vs_currencies", value: "usd"),
            URLQueryItem(name: "include_24hr_change", value: "true"),
            URLQueryItem(name: "include_market_cap", value: "true")
        ]
        guard let url = components?.url else {
            return Snapshot(quotes: snapshot(from: cache, ids: ids), isLive: false)
        }

        var request = URLRequest(url: url)
        request.timeoutInterval = 10
        request.setValue("application/json", forHTTPHeaderField: "Accept")

        guard let (data, response) = try? await URLSession.shared.data(for: request),
              let http = response as? HTTPURLResponse,
              http.statusCode == 200,
              let decoded = try? JSONDecoder().decode([String: Raw].self, from: data),
              !decoded.isEmpty
        else {
            return Snapshot(quotes: snapshot(from: cache, ids: ids), isLive: false)
        }

        for (id, raw) in decoded {
            guard let price = raw.usd else { continue }
            cache[id] = Cached(price: price, change: raw.change ?? 0, cap: raw.cap, at: now)
        }
        saveCache(cache)
        return Snapshot(quotes: snapshot(from: cache, ids: ids), isLive: true)
    }
}
