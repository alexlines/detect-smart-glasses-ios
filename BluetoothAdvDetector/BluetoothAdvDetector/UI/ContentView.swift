import SwiftUI

struct ContentView: View {
    @StateObject private var viewModel: ScanViewModel

    init() {
        let scanner = BLEScanner()
        let alertCoordinator = AlertCoordinator()
        let watchSession = WatchSessionManager()

        // Restore persisted threshold (guard against missing key returning 0)
        let storedThreshold = UserDefaults.standard.integer(forKey: "rssiThreshold")
        let rssiThreshold = storedThreshold < -10 ? storedThreshold : -75
        let config = ScanConfig(
            rssiThreshold: rssiThreshold,
            targetCompanyIDs: CompanyID.targets,
            allowDuplicates: false
        )
        _viewModel = StateObject(wrappedValue: ScanViewModel(
            scanner: scanner,
            alertCoordinator: alertCoordinator,
            watchSession: watchSession,
            config: config
        ))
    }

    @State private var showSettings = false

    var body: some View {
        NavigationStack {
            VStack(spacing: 20) {
                ScanStatusView(state: viewModel.scannerState,
                               statusMessage: viewModel.statusMessage)

                Button(viewModel.isScanning ? "Stop Scanning" : "Start Scanning") {
                    viewModel.toggleScanning()
                }
                .buttonStyle(.borderedProminent)
                .tint(viewModel.isScanning ? .red : .blue)
                .disabled(viewModel.scannerState == .poweredOff ||
                          viewModel.scannerState == .unauthorized ||
                          viewModel.scannerState == .unsupported)

                DetectionListView(detections: viewModel.detections) {
                    viewModel.clearDetections()
                }
            }
            .padding()
            .navigationTitle("BLE smart glasses detector")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Settings") { showSettings = true }
                }
            }
            .sheet(isPresented: $showSettings) {
                SettingsView(viewModel: viewModel)
            }
        }
    }
}
