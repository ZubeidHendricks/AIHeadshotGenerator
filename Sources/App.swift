import SwiftUI
import AppFactoryKit

// Headshot Studio — payments via native StoreKit 2 (no third-party SDK).
private enum Product {
    static let yearly = "headshot_pro_yearly"
    static let weekly = "headshot_pro_weekly"
}

@MainActor
enum HeadshotStudioFactory {
    static func make() -> AppFactory {
        let config = AppFactoryConfiguration(
            appName: "Headshot Studio",
            purchaseProvider: StoreKit2PurchaseProvider(productIDs: [Product.yearly, Product.weekly]),
            onboarding: OnboardingConfiguration(
                slides: [
                    .init(systemImage: "person.crop.square.badge.camera",
                          title: "Selfie In, Headshot Out",
                          message: "Turn any selfie into a clean studio headshot — processed on your device."),
                    .init(systemImage: "paintpalette.fill",
                          title: "Pick Your Backdrop",
                          message: "Professional studio backgrounds for LinkedIn, CVs and profiles.")
                ],
                presentsPaywallOnFinish: true,
                accent: .purple
            ),
            paywall: PaywallConfiguration(
                headline: "Unlock Headshot Studio Pro",
                subheadline: "Look professional everywhere.",
                benefits: [
                    .init(systemImage: "paintpalette.fill", title: "All studio backdrops"),
                    .init(systemImage: "square.and.arrow.down", title: "Save full-resolution headshots"),
                    .init(systemImage: "infinity", title: "Unlimited generations"),
                    .init(systemImage: "nosign", title: "No ads")
                ],
                productIDs: [Product.yearly, Product.weekly],
                highlightedProductID: Product.yearly,
                ctaTitle: "Continue",
                dismissButtonDelay: 4,
                isDismissable: true,
                termsURL: URL(string: "https://zubeidhendricks.github.io/AIHeadshotGenerator/terms.html"),
                privacyURL: URL(string: "https://zubeidhendricks.github.io/AIHeadshotGenerator/privacy.html"),
                style: PaywallStyle(accent: .purple, heroSystemImage: "person.crop.square.badge.camera")
            )
        )
        return AppFactory(config)
    }
}

@main
struct HeadshotStudioApp: App {
    @StateObject private var factory = HeadshotStudioFactory.make()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .appFactoryRoot(factory)
                .tint(.purple)
        }
    }
}
