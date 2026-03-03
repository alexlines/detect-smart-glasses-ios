import SwiftUI

struct ScanStatusView: View {
    let state: BLEScannerState
    let statusMessage: String

    private var dotColor: Color {
        switch state {
        case .poweredOn:   return .green
        case .poweredOff:  return .gray
        case .unauthorized, .unsupported: return .red
        default:           return .yellow
        }
    }

    var body: some View {
        HStack(spacing: 10) {
            Circle()
                .fill(dotColor)
                .frame(width: 14, height: 14)
                .overlay(
                    Circle()
                        .stroke(dotColor.opacity(0.4), lineWidth: 4)
                        .scaleEffect(1.5)
                        .opacity(state == .poweredOn ? 1 : 0)
                        .animation(.easeInOut(duration: 1).repeatForever(autoreverses: true),
                                   value: state)
                )
            Text(statusMessage)
                .font(.subheadline)
                .foregroundStyle(.secondary)
            Spacer()
        }
        .padding(.horizontal, 4)
    }
}
