import SwiftUI
import CoreHaptics

@main
struct HapticTestApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
        }
    }
}

struct ContentView: View {
    @State private var engine: CHHapticEngine?
    @State private var player: CHHapticAdvancedPatternPlayer?
    @State private var isRunning = false
    @State private var sharpness: Float = 0.2

    var body: some View {
        VStack(spacing: 30) {
            Text(isRunning ? "RUNNING (100%)" : "READY")
                .font(.title2.bold())
                .foregroundStyle(isRunning ? .red : .primary)

            VStack {
                Text("Sharpness: \(String(format: "%.2f", sharpness))")
                    .monospacedDigit()
                Slider(value: $sharpness, in: 0...1)
                    .disabled(isRunning)
            }
            .padding(.horizontal, 40)

            Button(action: { isRunning ? stop() : start() }) {
                Text(isRunning ? "STOP" : "START HEAVY")
                    .font(.title3.bold())
                    .frame(width: 200, height: 60)
            }
            .buttonStyle(.borderedProminent)
            .tint(isRunning ? .red : .blue)
        }
        .onAppear(perform: prepareHaptics)
        .onDisappear(perform: stop)
    }

    private func prepareHaptics() {
        guard CHHapticEngine.capabilitiesForHardware().supportsHaptics else { return }
        engine = try? CHHapticEngine()
        engine?.resetHandler = {
            try? self.engine?.start()
        }
        try? engine?.start()
    }

    private func start() {
        let intensityParam = CHHapticEventParameter(parameterID: .hapticIntensity, value: 1.0)
        let sharpnessParam = CHHapticEventParameter(parameterID: .hapticSharpness, value: sharpness)
        let event = CHHapticEvent(
            eventType: .hapticContinuous,
            parameters: [intensityParam, sharpnessParam],
            relativeTime: 0,
            duration: 30
        )

        guard let pattern = try? CHHapticPattern(events: [event], parameters: []),
              let advancedPlayer = try? engine?.makeAdvancedPlayer(with: pattern) else { return }

        advancedPlayer.loopEnabled = true
        try? engine?.start()
        try? advancedPlayer.start(atTime: CHHapticTimeImmediate)
        player = advancedPlayer
        isRunning = true
        UIApplication.shared.isIdleTimerDisabled = true
    }

    private func stop() {
        try? player?.stop(atTime: CHHapticTimeImmediate)
        isRunning = false
        UIApplication.shared.isIdleTimerDisabled = false
    }
}