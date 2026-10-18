import Foundation

struct ERC20TokenContract: Hashable, Sendable {
    let chainID: UInt64
    let contractAddress: String
    let name: String
    let symbol: String
    let decimals: Int
}