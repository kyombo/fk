import SwiftUI

@MainActor
final class Scans: ObservableObject {
    let olymp: ScanModel
    init(store: Store) {
        olymp = ScanModel(platform: .olymp, store: store)   // both trading sites open at launch and stay open and logged in
    }
}

@main
struct NectorApp: App {
    @StateObject private var store: Store
    @StateObject private var scans: Scans

    init() {
        let s = Store()
        _store = StateObject(wrappedValue: s)
        _scans = StateObject(wrappedValue: Scans(store: s))
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(store)
                .environmentObject(scans)
                .preferredColorScheme(.dark)
                .tint(Theme.accent)
                .task {
                    try? await Task.sleep(nanoseconds: 2_000_000_000)
                    scans.olymp.autoStartIfNeeded()
                }
        }
    }
}

enum Theme {
    static var accent: Color { LampColor.saved.color }   // the colour picked on the lamp at login
    static let buy = Color(red: 0.180, green: 0.769, blue: 0.627)
    static let danger = Color(red: 0.941, green: 0.392, blue: 0.416)
    static let muted = Color(red: 0.541, green: 0.608, blue: 0.690)
    static let bg = Color(red: 0.043, green: 0.067, blue: 0.098)
    static let panel = Color(red: 0.071, green: 0.106, blue: 0.153)
}


struct ContentView: View {
    @EnvironmentObject var store: Store
    @EnvironmentObject var scans: Scans

    var body: some View {
        TabView(selection: $store.tab) {
            QuizView().tabItem { Label("Quiz", systemImage: "checkmark.circle") }.tag(1)
            CalcView().tabItem { Label("Calculator", systemImage: "plusminus") }.tag(2)
            TradeView().tabItem { Label("Trade", systemImage: "chart.line.uptrend.xyaxis") }.tag(3)
            SignalsView().tabItem { Label("Signals", systemImage: "bell.badge") }.tag(4)
            PlatformView(model: scans.olymp).tabItem { Label("Olymp Trade", systemImage: "globe") }.tag(5)
            ProfileView().tabItem { Label("Profile", systemImage: "person.crop.circle") }.tag(7)
        }
    }
}
