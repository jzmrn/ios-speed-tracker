#if CARPLAY_ENABLED
import Foundation
import Combine

@MainActor
class CarPlayViewModel: ObservableObject {
    @Published var currentSpeed: Double = 0.0
    @Published var maxSpeed: Double = 0.0
    @Published var minSpeed: Double = 0.0
    @Published var averageSpeed: Double = 0.0
    @Published var isTracking: Bool = false
    @Published var isWaitingForGPS: Bool = false
    @Published var isSaving: Bool = false
    @Published var sessionDuration: TimeInterval = 0
    @Published var speedUnit: SpeedUnit = .kmh
    
    private var speedTrackingViewModel: SpeedTrackingViewModel
    private var cancellables = Set<AnyCancellable>()
    
    var currentSpeedFormatted: String {
        String(format: "%.1f", currentSpeed)
    }
    
    var sessionDurationFormatted: String {
        let minutes = Int(sessionDuration) / 60
        let seconds = Int(sessionDuration) % 60
        return String(format: "%02d:%02d", minutes, seconds)
    }
    
    init() {
        self.speedTrackingViewModel = SpeedTrackingViewModel.shared
        setupBindings()
    }
    
    private func setupBindings() {
        speedTrackingViewModel.$currentSpeed
            .receive(on: DispatchQueue.main)
            .assign(to: &$currentSpeed)
        
        speedTrackingViewModel.$maxSpeed
            .receive(on: DispatchQueue.main)
            .assign(to: &$maxSpeed)
        
        speedTrackingViewModel.$minSpeed
            .receive(on: DispatchQueue.main)
            .map { $0 == Double.infinity ? 0 : $0 }
            .assign(to: &$minSpeed)
        
        speedTrackingViewModel.$averageSpeed
            .receive(on: DispatchQueue.main)
            .assign(to: &$averageSpeed)
        
        speedTrackingViewModel.$isTracking
            .receive(on: DispatchQueue.main)
            .assign(to: &$isTracking)
        
        speedTrackingViewModel.$isWaitingForGPS
            .receive(on: DispatchQueue.main)
            .assign(to: &$isWaitingForGPS)
        
        speedTrackingViewModel.$isSaving
            .receive(on: DispatchQueue.main)
            .assign(to: &$isSaving)
        
        speedTrackingViewModel.$sessionDuration
            .receive(on: DispatchQueue.main)
            .assign(to: &$sessionDuration)
        
        speedTrackingViewModel.$speedUnit
            .receive(on: DispatchQueue.main)
            .assign(to: &$speedUnit)
    }
    
    func toggleTracking() {
        speedTrackingViewModel.toggleTracking()
    }
}
#endif
