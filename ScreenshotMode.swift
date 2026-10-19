import Foundation

/// CI-only capture hook.
///
/// The "iOS Screenshots" workflow launches the app on a Simulator with
/// the launch argument --vaulteth-screenshot=<screen> and then captures the
/// device with "xcrun simctl io booted screenshot". This type turns that
/// argument into an initial tab / presented sheet so every screen can be
/// photographed from the real running app without UI automation. Absent the
/// argument every property falls back to the app's normal behaviour.
enum ScreenshotMode {
    static var screen: String? {
        for arg in ProcessInfo.processInfo.arguments where arg.hasPrefix("--vaulteth-screenshot=") {
            return String(arg.dropFirst("--vaulteth-screenshot=".count))
        }
        return nil
    }

    static var isEnabled: Bool { screen != nil }

    static var initialTab: RootView.VaultTab {
        switch screen {
        case "wallets":  return .wallets
        case "activity": return .activity
        case "settings": return .settings
        default:         return .home
        }
    }

    static var buyStage: BuyFlowView.Stage? {
        switch screen {
        case "buy-payment": return .payment
        case "buy-review":  return .review
        default:            return nil
        }
    }

    static var swapStage: SwapFlowView.Stage? {
        switch screen {
        case "swap-review": return .review
        default:            return nil
        }
    }

    /// Delays sheet presentation until the launch animation and the demo-vault
    /// seed have settled, so the captured frame is always a fully drawn screen.
    static func presentSheet(delay: Double = 2.5,
                             onPresent: @escaping (String) -> Void) {
        guard let screen else { return }
        guard ["send", "receive", "buy", "buy-payment", "buy-review",
               "swap", "swap-review", "addasset"].contains(screen) else { return }
        DispatchQueue.main.asyncAfter(deadline: .now() + delay) {
            onPresent(screen)
        }
    }
}

