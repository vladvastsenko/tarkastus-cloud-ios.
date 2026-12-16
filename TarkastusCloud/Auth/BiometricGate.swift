import SwiftUI
import LocalAuthentication

struct BiometricGate<Content: View>: View {
    @AppStorage("biometricPromptShown") private var prompted = false
    @State private var offer = false
    @AppStorage("biometricLock") private var enabled = false
    @Environment(\.scenePhase) private var phase
    @State private var unlocked = false
    @State private var authenticating = false
    @State private var generation = UUID()
    @State private var context: LAContext?
    @State private var message = ""
    @ViewBuilder var content: () -> Content
    var body: some View {
        ZStack {
            if !enabled || unlocked { content() }
            else {
                VStack(spacing: 20) {
                    Image(systemName: "lock.shield").font(.largeTitle)
                    Button("Unlock Tarkastus Cloud") { unlock() }.disabled(authenticating)
                    Text(message).font(.footnote)
                }.padding()
            }
            if enabled && phase != .active && !authenticating {
                Color(uiColor: .systemBackground).ignoresSafeArea()
                    .overlay { Image(systemName: "lock.shield").font(.largeTitle) }
            }
        }
        .onAppear {
            if enabled { if phase == .active { unlock() } }
            else if !prompted {
                var error: NSError?
                if LAContext().canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: &error) { offer = true }
            }
        }
        .alert("Biometric protection", isPresented: $offer) {
            Button("Not now", role: .cancel) { prompted = true }
            Button("Enable") { prompted = true; enabled = true; unlock() }
        } message: {
            Text("Protect access to Tarkastus Cloud with Face ID or Touch ID. You can change this later in Settings.")
        }
        .onChange(of: enabled) { value in
            lock()
            if value && phase == .active { unlock() }
        }
        .onChange(of: phase) { value in
            if value == .background && enabled { lock() }
            if value == .active && enabled && !unlocked { unlock() }
        }
    }
    private func lock() {
        generation = UUID()
        context?.invalidate(); context = nil
        unlocked = false; authenticating = false
    }
    private func unlock() {
        guard enabled, !unlocked, !authenticating, phase == .active else { return }
        let attemptContext = LAContext()
        var error: NSError?
        guard attemptContext.canEvaluatePolicy(.deviceOwnerAuthentication, error: &error) else {
            message = AppMessage.text("Device authentication unavailable.")
            return
        }
        authenticating = true
        context = attemptContext
        let attempt = UUID(); generation = attempt
        attemptContext.evaluatePolicy(.deviceOwnerAuthentication, localizedReason: AppMessage.text("Unlock inspection reports")) { success, error in
            DispatchQueue.main.async {
                guard generation == attempt, enabled else { return }
                authenticating = false; context = nil
                unlocked = success
                message = success ? "" : AppMessage.text("Authentication failed.")
            }
        }
    }
}


struct CloudBiometricSetting: View {
    @AppStorage("biometricLock") private var enabled = false
    @State private var busy = false
    @State private var message = ""
    var body: some View {
        Toggle("Device authentication", isOn: Binding(get: { enabled }, set: change))
            .disabled(busy)
        if !message.isEmpty { Text(message).font(.caption) }
    }
    private func change(_ value: Bool) {
        guard !busy, value != enabled else { return }
        let context = LAContext()
        var error: NSError?
        guard context.canEvaluatePolicy(.deviceOwnerAuthentication, error: &error) else {
            message = AppMessage.text("Device authentication unavailable.")
            return
        }
        busy = true
        context.evaluatePolicy(.deviceOwnerAuthentication, localizedReason: AppMessage.text("Device authentication")) { success, _ in
            DispatchQueue.main.async {
                busy = false
                if success { enabled = value; message = "" }
                else { message = AppMessage.text("Authentication failed.") }
            }
        }
    }
}
