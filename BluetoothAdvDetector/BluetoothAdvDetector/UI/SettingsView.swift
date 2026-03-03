import SwiftUI

struct SettingsView: View {
    @ObservedObject var viewModel: ScanViewModel
    @Environment(\.dismiss) private var dismiss

    @State private var threshold: Double = -75

    var body: some View {
        NavigationStack {
            Form {
                Section("RSSI Threshold") {
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Text("Threshold")
                            Spacer()
                            Text("\(Int(threshold)) dBm")
                                .monospacedDigit()
                                .foregroundStyle(.secondary)
                        }
                        Slider(value: $threshold, in: -100 ... -40, step: 1) {
                            Text("RSSI Threshold")
                        } minimumValueLabel: {
                            Text("-100")
                                .font(.caption)
                        } maximumValueLabel: {
                            Text("-40")
                                .font(.caption)
                        }
                        .onChange(of: threshold) { _, newValue in
                            viewModel.updateThreshold(Int(newValue))
                        }
                        Text("Devices must be at least this strong to trigger an alert (~\(distanceHint) away).")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }

                Section("Target Company IDs") {
                    ForEach(Array(CompanyID.targets).sorted(by: { $0.rawValue < $1.rawValue }), id: \.rawValue) { cid in
                        Text(cid.description)
                            .font(.system(.body, design: .monospaced))
                    }
                }
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }
                }
            }
            .onAppear {
                let stored = UserDefaults.standard.integer(forKey: "rssiThreshold")
                threshold = Double(stored < -10 ? stored : -75)
            }
        }
    }

    private var distanceHint: String {
        switch Int(threshold) {
        case (-50)...:          return "<1 m"
        case (-65) ..< (-50):   return "~2 m"
        case (-75) ..< (-65):   return "~5 m"
        case (-85) ..< (-75):   return "~10 m"
        default:                return ">15 m"
        }
    }
}
