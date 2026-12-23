import SwiftUI
import CryptoKit

// The five lamp colours. The one chosen on the login screen becomes the app's accent colour.
enum LampColor: Int, CaseIterable {
    case amber, cyan, pink, green, white

    var color: Color {
        switch self {
        case .amber: return Color(red: 0.96, green: 0.65, blue: 0.14)
        case .cyan:  return Color(red: 0.00, green: 0.82, blue: 0.90)
        case .pink:  return Color(red: 0.93, green: 0.18, blue: 0.40)
        case .green: return Color(red: 0.13, green: 0.77, blue: 0.37)
        case .white: return Color(red: 0.78, green: 0.84, blue: 0.96)
        }
    }

    static var saved: LampColor {
        LampColor(rawValue: UserDefaults.standard.integer(forKey: "nector.lamp")) ?? .amber
    }
}

// Local account kept on this phone only (password stored as a SHA-256 hash).
enum Account {
    static func hash(_ s: String) -> String {
        SHA256.hash(data: Data(s.utf8)).map { String(format: "%02x", $0) }.joined()
    }
    static var exists: Bool { !Prefs.get("nector.user").isEmpty }
    static func create(user: String, pass: String) {
        Prefs.set("nector.user", user)
        Prefs.set("nector.pass", hash(pass))
    }
    static func check(user: String, pass: String) -> Bool {
        Prefs.get("nector.user").lowercased() == user.lowercased() && Prefs.get("nector.pass") == hash(pass)
    }
    static func reset() {
        Prefs.set("nector.user", "")
        Prefs.set("nector.pass", "")
    }
}

private struct Cone: Shape {
    func path(in r: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: r.midX - 40, y: r.minY))
        p.addLine(to: CGPoint(x: r.midX + 40, y: r.minY))
        p.addLine(to: CGPoint(x: r.maxX, y: r.maxY))
        p.addLine(to: CGPoint(x: r.minX, y: r.maxY))
        p.closeSubpath()
        return p
    }
}

private struct LampView: View {
    let on: Bool
    let color: Color
    let onPull: () -> Void
    @State private var pull: CGFloat = 0
    private let gold = Color(red: 0.80, green: 0.62, blue: 0.25)

    var body: some View {
        ZStack {
            Cone()
                .fill(LinearGradient(colors: [color.opacity(0.55), color.opacity(0)], startPoint: .top, endPoint: .bottom))
                .frame(width: 280, height: 200)
                .position(x: 140, y: 240)
                .opacity(on ? 1 : 0)

            Rectangle().fill(gold).frame(width: 5, height: 170).position(x: 140, y: 215)

            Ellipse().fill(Color(white: 0.12))
                .overlay(Ellipse().stroke(gold, lineWidth: 2))
                .frame(width: 110, height: 16)
                .position(x: 140, y: 300)

            Circle().fill(on ? color : Color(white: 0.25))
                .frame(width: 26, height: 26)
                .shadow(color: on ? color : .clear, radius: 18)
                .position(x: 140, y: 138)

            UnevenRoundedRectangle(topLeadingRadius: 64, bottomLeadingRadius: 6, bottomTrailingRadius: 6, topTrailingRadius: 64)
                .fill(Color(white: 0.08))
                .overlay(
                    UnevenRoundedRectangle(topLeadingRadius: 64, bottomLeadingRadius: 6, bottomTrailingRadius: 6, topTrailingRadius: 64)
                        .stroke(gold.opacity(0.5), lineWidth: 1.5)
                )
                .frame(width: 140, height: 76)
                .position(x: 140, y: 98)

            Path { p in
                p.move(to: CGPoint(x: 205, y: 110))
                p.addLine(to: CGPoint(x: 205, y: 190 + pull))
            }
            .stroke(gold, style: StrokeStyle(lineWidth: 1.5, dash: [3, 3]))

            ZStack { Circle().fill(gold).frame(width: 16, height: 16) }
                .frame(width: 44, height: 44)
                .contentShape(Rectangle())
                .position(x: 205, y: 198 + pull)
                .highPriorityGesture(
                    DragGesture(minimumDistance: 0)
                        .onChanged { v in pull = max(0, min(40, v.translation.height)) }
                        .onEnded { _ in
                            if pull > 22 {
                                UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                                onPull()
                            }
                            withAnimation(.spring(response: 0.3, dampingFraction: 0.5)) { pull = 0 }
                        }
                )

            Text(on ? "Pull to turn off" : "Pull to turn on")
                .font(.caption2).foregroundColor(Theme.muted)
                .position(x: 205, y: 250)
        }
        .frame(width: 280, height: 330)
    }
}

private enum LoginMode { case signIn, signUp }

struct LampLoginView: View {
    @EnvironmentObject var store: Store
    @State private var on = false
    @State private var mode: LoginMode = Account.exists ? .signIn : .signUp
    @State private var user = ""
    @State private var password = ""
    @State private var remember = true
    @State private var error = ""

    private var c: Color { store.lamp.color }

    var body: some View {
        ZStack {
            Theme.bg.ignoresSafeArea()
            RadialGradient(colors: [c.opacity(on ? 0.30 : 0), .clear],
                           center: UnitPoint(x: 0.4, y: 0.12), startRadius: 10, endRadius: 440)
                .ignoresSafeArea()
            ScrollView {
                VStack(spacing: 16) {
                    LampView(on: on, color: c) { on.toggle() }
                        .padding(.top, 10)
                    swatches
                    card
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 30)
            }
            .scrollDismissesKeyboard(.interactively)
        }
        .animation(.easeInOut(duration: 0.4), value: on)
        .animation(.easeInOut(duration: 0.4), value: store.lamp)
    }

    private var swatches: some View {
        HStack(spacing: 16) {
            ForEach(LampColor.allCases, id: \.rawValue) { l in
                Circle().fill(l.color)
                    .frame(width: 28, height: 28)
                    .overlay(Circle().stroke(Color.white, lineWidth: store.lamp == l ? 2.5 : 0))
                    .onTapGesture { store.lamp = l; on = true }
            }
        }
    }

    private func field(_ content: some View) -> some View {
        content
            .padding(12)
            .background(Color.white.opacity(0.06))
            .clipShape(RoundedRectangle(cornerRadius: 10))
    }

    private var card: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("NECTOR").font(.caption2.bold()).tracking(2).foregroundColor(c)
                Spacer()
                Image(systemName: "lightbulb.fill").foregroundColor(on ? c : Theme.muted)
            }
            Text(mode == .signIn ? "Welcome back" : "Sign Up")
                .font(.system(size: 30, weight: .semibold, design: .serif))
            Text(on ? (mode == .signIn ? "Sign in to continue." : "Create your account on this phone.") : "Pull the chain to switch on the light.")
                .font(.footnote).foregroundColor(Theme.muted)

            Picker("", selection: $mode) {
                Text("Sign In").tag(LoginMode.signIn)
                Text("Sign Up").tag(LoginMode.signUp)
            }
            .pickerStyle(.segmented)
            .labelsHidden()

            field(TextField("Username or email", text: $user)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled())
            field(SecureField("Password", text: $password))

            Toggle("Remember me", isOn: $remember).tint(c).font(.footnote)

            if !error.isEmpty {
                Text(error).font(.footnote).foregroundColor(Theme.danger)
            }

            Button(action: submit) {
                Text(mode == .signIn ? "Sign In" : "Create Account")
                    .bold()
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .background(c)
                    .foregroundColor(.black)
                    .clipShape(RoundedRectangle(cornerRadius: 10))
            }

            if mode == .signIn && Account.exists {
                Button("Forgot password? Reset account") {
                    Account.reset()
                    mode = .signUp
                    password = ""
                    error = "Account reset. Create a new one."
                }
                .font(.footnote).foregroundColor(Theme.muted)
            }
        }
        .padding(18)
        .background(Theme.panel.opacity(0.9))
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(c.opacity(on ? 0.35 : 0.08), lineWidth: 1))
        .opacity(on ? 1 : 0.35)
        .allowsHitTesting(on)
    }

    private func submit() {
        let u = user.trimmingCharacters(in: .whitespaces)
        if u.isEmpty || password.count < 4 {
            error = "Enter a name and a password of at least 4 characters."
            return
        }
        if mode == .signUp {
            Account.create(user: u, pass: password)
            finish(u)
        } else if !Account.exists {
            error = "No account yet. Use Sign Up first."
        } else if Account.check(user: u, pass: password) {
            finish(u)
        } else {
            error = "Wrong name or password."
        }
    }

    private func finish(_ u: String) {
        if store.name.isEmpty { store.name = u }
        UserDefaults.standard.set(remember, forKey: "nector.remember")
        withAnimation { store.loggedIn = true }
    }
}

struct RootView: View {
    @EnvironmentObject var store: Store

    var body: some View {
        if store.loggedIn {
            ContentView().id(store.lamp)
        } else {
            LampLoginView()
        }
    }
}
