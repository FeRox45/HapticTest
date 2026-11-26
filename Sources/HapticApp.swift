import SwiftUI
import CoreHaptics

enum HapticMode: String, CaseIterable, Identifiable {
    case combo = "Combo (Max)"
    case rapid = "Rapid Heavy"
    case continuous = "Continuous"
    var id: String { rawValue }
}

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
    @State private var mode: HapticMode = .combo
    @State private var sharpness: Float = 0.8
    @State private var frequency: Double = 20

    var body: some View {
        VStack(spacing: 28) {
            Text(isRunning ? "RUNNING (100%)" : "READY")
            .font(.title2.bold())
            .foregroundStyle(isRunning ? .red : .primary)

            Picker("Mode", selection: $mode) {
                ForEach(HapticMode.allCases) { item in
                    Text(item.rawValue).tag(item)
                }
            }
            .pickerStyle(.segmented)
            .padding(.horizontal, 24)
            .disabled(isRunning)

            VStack(spacing: 18) {
                VStack {
                    Text("Sharpness: \(String(format: "%.2f", sharpness))")
                    .monospacedDigit()
                    Slider(value: $sharpness, in: 0...1)
                    .disabled(isRunning)
                }

                if mode != .continuous {
                    VStack {
                        Text("Speed: \(Int(frequency)) Hz (ударів/сек)")
                        .monospacedDigit()
                        Slider(value: $frequency, in: 5...30, step: 1)
                        .disabled(isRunning)
                    }
                }
            }
            .padding(.horizontal, 36)

            Button(action: { isRunning ? stop() : start() }) {
                Text(isRunning ? "STOP" : "START HEAVY")
                .font(.title3.bold())
                .frame(width: 220, height: 64)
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
        let loopDuration: TimeInterval = 1.0
        var events: [CHHapticEvent] = []

        let intensityParam = CHHapticEventParameter(parameterID: .hapticIntensity, value: 1.0)
        let sharpnessParam = CHHapticEventParameter(parameterID: .hapticSharpness, value: sharpness)

        if mode == .continuous || mode == .combo {
            let continuous = CHHapticEvent(
                eventType: .hapticContinuous,
                parameters: [intensityParam, sharpnessParam],
                relativeTime: 0,
                duration: loopDuration
            )
            events.append(continuous)
        }

        if mode == .rapid || mode == .combo {
            let count = Int(frequency)
            let step = loopDuration / Double(count)
            for i in 0..<count {
                let hit = CHHapticEvent(
                    eventType: .hapticTransient,
                    parameters: [intensityParam, sharpnessParam],
                    relativeTime: Double(i) * step
                )
                events.append(hit)
            }
        }

        guard let pattern = try? CHHapticPattern(events: events, parameters: []),
                             let advancedPlayer = try? engine?.makeAdvancedPlayer(with: pattern) else { return }

                             advancedPlayer.loopEnabled = true
                             advancedPlayer.loopEnd = loopDuration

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
