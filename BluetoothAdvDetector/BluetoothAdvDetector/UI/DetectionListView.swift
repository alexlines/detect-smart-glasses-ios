import SwiftUI

struct DetectionListView: View {
    let detections: [DetectedDevice]
    let onClear: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Detections")
                    .font(.headline)
                Spacer()
                if !detections.isEmpty {
                    Button("Clear", action: onClear)
                        .font(.subheadline)
                        .foregroundStyle(.red)
                }
            }

            if detections.isEmpty {
                ContentUnavailableView(
                    "No Devices Detected",
                    systemImage: "antenna.radiowaves.left.and.right.slash",
                    description: Text("Start scanning to look for spy camera glasses nearby.")
                )
            } else {
                List(detections) { device in
                    DetectionRowView(device: device)
                }
                .listStyle(.inset)
            }
        }
    }
}
