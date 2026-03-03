import SwiftUI

struct DetectionRowView: View {
    let device: DetectedDevice

    private var rssiColor: Color {
        switch device.rssi {
        case (-50)...:      return .green
        case (-70) ..< (-50): return .yellow
        default:            return .orange
        }
    }

    private static let timeFormatter: DateFormatter = {
        let f = DateFormatter()
        f.timeStyle = .medium
        return f
    }()

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text(device.name ?? "Unknown Device")
                    .font(.body)
                    .fontWeight(.medium)
                Text(device.companyID.description)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Text(Self.timeFormatter.string(from: device.detectedAt))
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
            }
            Spacer()
            Text("\(device.rssi) dBm")
                .font(.subheadline.monospacedDigit())
                .foregroundStyle(rssiColor)
        }
        .padding(.vertical, 2)
    }
}
