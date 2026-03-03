#if CARPLAY_ENABLED
import UIKit
import CarPlay
import Combine

class CarPlaySceneDelegate: NSObject, CPTemplateApplicationSceneDelegate {
    
    var interfaceController: CPInterfaceController?
    private var viewModel: CarPlayViewModel?
    private var cancellables = Set<AnyCancellable>()
    private var listTemplate: CPListTemplate?
    private var recordButton: CPBarButton?
    
    // MARK: - Helper to create colored SF Symbol images for CarPlay
    private func coloredImage(systemName: String, color: UIColor) -> UIImage? {
        let config = UIImage.SymbolConfiguration(pointSize: 24, weight: .medium)
        guard let image = UIImage(systemName: systemName, withConfiguration: config) else { return nil }
        
        let renderer = UIGraphicsImageRenderer(size: image.size)
        return renderer.image { context in
            color.setFill()
            image.draw(at: .zero)
            context.fill(CGRect(origin: .zero, size: image.size), blendMode: .sourceIn)
        }
    }
    
    func templateApplicationScene(_ templateApplicationScene: CPTemplateApplicationScene, didConnect interfaceController: CPInterfaceController) {
        self.interfaceController = interfaceController
        
        Task { @MainActor in
            self.viewModel = CarPlayViewModel()
            
            // Create list items with SF Symbol images in matching colors
            let speedImage = self.coloredImage(systemName: "speedometer", color: .systemBlue)
            let maxImage = self.coloredImage(systemName: "gauge.with.dots.needle.100percent", color: .systemRed)
            let minImage = self.coloredImage(systemName: "gauge.with.dots.needle.0percent", color: .systemGreen)
            let avgImage = self.coloredImage(systemName: "gauge.medium", color: .systemOrange)
            let durationImage = self.coloredImage(systemName: "timer", color: .systemPurple)
            
            let durationItem = CPListItem(text: "Duration", detailText: "00:00", image: durationImage)
            durationItem.handler = { _, completion in completion() }
            let speedItem = CPListItem(text: "Speed", detailText: "0.0 km/h", image: speedImage)
            speedItem.handler = { _, completion in completion() }
            let avgSpeedItem = CPListItem(text: "Avg Speed", detailText: "0.0 km/h", image: avgImage)
            avgSpeedItem.handler = { _, completion in completion() }
            let maxSpeedItem = CPListItem(text: "Max Speed", detailText: "0.0 km/h", image: maxImage)
            maxSpeedItem.handler = { _, completion in completion() }
            let minSpeedItem = CPListItem(text: "Min Speed", detailText: "0.0 km/h", image: minImage)
            minSpeedItem.handler = { _, completion in completion() }
            
            let section = CPListSection(items: [durationItem, speedItem, avgSpeedItem, maxSpeedItem, minSpeedItem])
            let template = CPListTemplate(title: "Speed Tracker", sections: [section])
            self.listTemplate = template
            
            // Create record button for top right corner
            self.recordButton = self.createRecordButton(isTracking: false)
            template.trailingNavigationBarButtons = [self.recordButton!]
            
            interfaceController.setRootTemplate(template, animated: true) { _, _ in }
            
            self.setupSpeedObserver()
        }
    }
    
    // MARK: - Record Button
    private func createRecordButton(isTracking: Bool) -> CPBarButton {
        let imageName = isTracking ? "stop.fill" : "play.fill"
        let image = UIImage(systemName: imageName)!
        
        let button = CPBarButton(image: image) { [weak self] _ in
            self?.viewModel?.toggleTracking()
        }
        return button
    }
    
    private func updateRecordButton(isTracking: Bool) {
        guard let template = listTemplate else { return }
        self.recordButton = createRecordButton(isTracking: isTracking)
        template.trailingNavigationBarButtons = [self.recordButton!]
    }
    
    @MainActor
    private func setupSpeedObserver() {
        guard let viewModel = viewModel else { return }
        
        // Combine all relevant publishers and update the template
        Publishers.CombineLatest4(
            Publishers.CombineLatest4(
                viewModel.$currentSpeed,
                viewModel.$maxSpeed,
                viewModel.$minSpeed,
                viewModel.$averageSpeed
            ),
            viewModel.$sessionDuration,
            viewModel.$speedUnit,
            viewModel.$isTracking
        )
        .receive(on: DispatchQueue.main)
        .sink { [weak self] speeds, duration, speedUnit, isTracking in
            let (currentSpeed, maxSpeed, minSpeed, avgSpeed) = speeds
            self?.updateTemplate(currentSpeed: currentSpeed, maxSpeed: maxSpeed, minSpeed: minSpeed, avgSpeed: avgSpeed, duration: duration, speedUnit: speedUnit)
            self?.updateRecordButton(isTracking: isTracking)
        }
        .store(in: &cancellables)
    }
    
    private func updateTemplate(currentSpeed: Double, maxSpeed: Double, minSpeed: Double, avgSpeed: Double, duration: TimeInterval, speedUnit: SpeedUnit) {
        guard let template = listTemplate else { return }
        
        let multiplier = speedUnit.multiplier
        let unitLabel = speedUnit.rawValue
        
        let minutes = Int(duration) / 60
        let seconds = Int(duration) % 60
        let durationFormatted = String(format: "%02d:%02d", minutes, seconds)
        
        // Create new list items with updated values (detailText is read-only)
        // Colors aligned with iPhone UI - rendered into bitmap to preserve in CarPlay
        let speedImage = coloredImage(systemName: "speedometer", color: .systemBlue)
        let maxImage = coloredImage(systemName: "gauge.with.dots.needle.100percent", color: .systemRed)
        let minImage = coloredImage(systemName: "gauge.with.dots.needle.0percent", color: .systemGreen)
        let avgImage = coloredImage(systemName: "gauge.medium", color: .systemOrange)
        let durationImage = coloredImage(systemName: "timer", color: .systemPurple)
        
        let newDurationItem = CPListItem(text: "Duration", detailText: durationFormatted, image: durationImage)
        newDurationItem.handler = { _, completion in completion() }
        let newSpeedItem = CPListItem(text: "Speed", detailText: String(format: "%.1f %@", currentSpeed * multiplier, unitLabel), image: speedImage)
        newSpeedItem.handler = { _, completion in completion() }
        let newAvgSpeedItem = CPListItem(text: "Avg Speed", detailText: String(format: "%.1f %@", avgSpeed * multiplier, unitLabel), image: avgImage)
        newAvgSpeedItem.handler = { _, completion in completion() }
        let newMaxSpeedItem = CPListItem(text: "Max Speed", detailText: String(format: "%.1f %@", maxSpeed * multiplier, unitLabel), image: maxImage)
        newMaxSpeedItem.handler = { _, completion in completion() }
        let newMinSpeedItem = CPListItem(text: "Min Speed", detailText: String(format: "%.1f %@", minSpeed * multiplier, unitLabel), image: minImage)
        newMinSpeedItem.handler = { _, completion in completion() }
        
        // Update section with new items
        let section = CPListSection(items: [newDurationItem, newSpeedItem, newAvgSpeedItem, newMaxSpeedItem, newMinSpeedItem])
        template.updateSections([section])
    }
    
    func templateApplicationScene(_ templateApplicationScene: CPTemplateApplicationScene, didDisconnectInterfaceController interfaceController: CPInterfaceController) {
        self.interfaceController = nil
        self.viewModel = nil
        self.cancellables.removeAll()
        self.listTemplate = nil
    }
}
#endif
