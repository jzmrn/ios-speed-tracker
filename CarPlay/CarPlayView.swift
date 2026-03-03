#if CARPLAY_ENABLED
import SwiftUI
import CarPlay

struct CarPlayView: View {
    @ObservedObject var viewModel: CarPlayViewModel
    
    var body: some View {
        VStack {
            SpeedometerView(speed: viewModel.currentSpeedFormatted, isTracking: viewModel.isTracking, sessionDuration: viewModel.sessionDurationFormatted)
            TrackingButton(isTracking: viewModel.isTracking, isWaitingForGPS: viewModel.isWaitingForGPS, isSaving: viewModel.isSaving, action: viewModel.toggleTracking)
        }
    }
}
#endif
