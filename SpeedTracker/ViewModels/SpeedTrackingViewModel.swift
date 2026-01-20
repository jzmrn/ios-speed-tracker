//
//  SpeedTrackingViewModel.swift
//  SpeedTracker
//
//  Created on 20/01/2026.
//

import Foundation
import Combine
import SwiftUI

@MainActor
class SpeedTrackingViewModel: ObservableObject {
    // MARK: - Published Properties
    @Published var currentSpeed: Double = 0
    @Published var maxSpeed: Double = 0
    @Published var minSpeed: Double = Double.infinity
    @Published var averageSpeed: Double = 0
    @Published var speedRecords: [SpeedRecord] = []
    @Published var isTracking = false
    @Published var currentSession: TrackingSession?
    @Published var errorMessage: String?
    @Published var speedUnit: SpeedUnit = .kmh
    @Published var sessionDuration: TimeInterval = 0
    
    // MARK: - Dependencies
    private let locationManager: LocationManager
    let liveActivityManager: LiveActivityManager
    let sessionStore: SessionStore
    
    // MARK: - Private Properties
    private var cancellables = Set<AnyCancellable>()
    private var timer: Timer?
    
    // MARK: - Computed Properties
    var currentSpeedFormatted: String {
        String(format: "%.1f", currentSpeed * speedUnit.multiplier)
    }
    
    var maxSpeedFormatted: String {
        String(format: "%.1f", maxSpeed * speedUnit.multiplier)
    }
    
    var minSpeedFormatted: String {
        let displaySpeed = minSpeed == Double.infinity ? 0 : minSpeed
        return String(format: "%.1f", displaySpeed * speedUnit.multiplier)
    }
    
    var averageSpeedFormatted: String {
        String(format: "%.1f", averageSpeed * speedUnit.multiplier)
    }
    
    var sessionDurationFormatted: String {
        let hours = Int(sessionDuration) / 3600
        let minutes = (Int(sessionDuration) % 3600) / 60
        let seconds = Int(sessionDuration) % 60
        
        if hours > 0 {
            return String(format: "%02d:%02d:%02d", hours, minutes, seconds)
        } else {
            return String(format: "%02d:%02d", minutes, seconds)
        }
    }
    
    var hasLocationPermission: Bool {
        locationManager.authorizationStatus == .authorizedWhenInUse ||
        locationManager.authorizationStatus == .authorizedAlways
    }
    
    var authorizationStatus: String {
        switch locationManager.authorizationStatus {
        case .notDetermined:
            return "Not Determined"
        case .restricted:
            return "Restricted"
        case .denied:
            return "Denied"
        case .authorizedWhenInUse:
            return "When In Use"
        case .authorizedAlways:
            return "Always"
        @unknown default:
            return "Unknown"
        }
    }
    
    // MARK: - Initialization
    init(locationManager: LocationManager? = nil,
         liveActivityManager: LiveActivityManager? = nil,
         sessionStore: SessionStore? = nil) {
        self.locationManager = locationManager ?? LocationManager()
        self.liveActivityManager = liveActivityManager ?? LiveActivityManager()
        self.sessionStore = sessionStore ?? SessionStore()
        
        setupBindings()
    }
    
    // MARK: - Setup
    private func setupBindings() {
        // Subscribe to speed updates
        locationManager.speedPublisher
            .receive(on: DispatchQueue.main)
            .sink { [weak self] record in
                self?.handleSpeedRecord(record)
            }
            .store(in: &cancellables)
        
        // Subscribe to tracking state
        locationManager.$isTracking
            .receive(on: DispatchQueue.main)
            .assign(to: &$isTracking)
        
        // Subscribe to errors
        locationManager.$errorMessage
            .receive(on: DispatchQueue.main)
            .assign(to: &$errorMessage)
        
        // Subscribe to current speed
        locationManager.$currentSpeed
            .receive(on: DispatchQueue.main)
            .sink { [weak self] speed in
                self?.currentSpeed = speed
            }
            .store(in: &cancellables)
    }
    
    // MARK: - Public Methods
    func requestPermission() {
        locationManager.requestPermission()
    }
    
    func startTracking() {
        // Reset state
        speedRecords = []
        maxSpeed = 0
        minSpeed = Double.infinity
        averageSpeed = 0
        currentSpeed = 0
        sessionDuration = 0
        
        // Create new session
        currentSession = TrackingSession(startTime: Date())
        
        // Start location updates
        locationManager.startTracking()
        
        // Start timer for duration
        startTimer()
        
        // Start Live Activity
        liveActivityManager.startActivity(
            speed: 0,
            maxSpeed: 0,
            minSpeed: 0,
            avgSpeed: 0,
            unit: speedUnit
        )
    }
    
    func stopTracking() {
        // Stop location updates
        locationManager.stopTracking()
        
        // End session and save - properly mutate the struct
        if var session = currentSession {
            session.endTime = Date()
            currentSession = session
            sessionStore.saveSession(session)
        }
        
        // Stop timer
        stopTimer()
        
        // End Live Activity
        Task {
            await liveActivityManager.endActivity()
        }
    }
    
    func toggleTracking() {
        if isTracking {
            stopTracking()
        } else {
            startTracking()
        }
    }
    
    func toggleSpeedUnit() {
        speedUnit = speedUnit == .kmh ? .mph : .kmh
        
        // Update Live Activity with new unit
        if isTracking {
            let displayMinSpeed = minSpeed == Double.infinity ? 0 : minSpeed
            liveActivityManager.updateActivity(
                speed: currentSpeed * speedUnit.multiplier,
                maxSpeed: maxSpeed * speedUnit.multiplier,
                minSpeed: displayMinSpeed * speedUnit.multiplier,
                avgSpeed: averageSpeed * speedUnit.multiplier,
                unit: speedUnit
            )
        }
    }
    
    // MARK: - Private Methods
    private func handleSpeedRecord(_ record: SpeedRecord) {
        speedRecords.append(record)
        
        // Properly mutate the struct by reassigning
        if var session = currentSession {
            session.records.append(record)
            currentSession = session
        }
        
        // Update max speed
        if record.speedMps > maxSpeed {
            maxSpeed = record.speedMps
        }
        
        // Update min speed (only for valid positive speeds)
        if record.speedMps >= 0 && record.speedMps < minSpeed {
            minSpeed = record.speedMps
        }
        
        // Calculate average speed
        let validSpeeds = speedRecords.filter { $0.speedMps >= 0 }
        if !validSpeeds.isEmpty {
            let total = validSpeeds.reduce(0) { $0 + $1.speedMps }
            averageSpeed = total / Double(validSpeeds.count)
        }
        
        // Update Live Activity
        let displayMinSpeed = minSpeed == Double.infinity ? 0 : minSpeed
        liveActivityManager.updateActivity(
            speed: record.speedMps * speedUnit.multiplier,
            maxSpeed: maxSpeed * speedUnit.multiplier,
            minSpeed: displayMinSpeed * speedUnit.multiplier,
            avgSpeed: averageSpeed * speedUnit.multiplier,
            unit: speedUnit
        )
    }
    
    private func startTimer() {
        timer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
            Task { @MainActor in
                guard let self = self, let session = self.currentSession else { return }
                self.sessionDuration = Date().timeIntervalSince(session.startTime)
            }
        }
    }
    
    private func stopTimer() {
        timer?.invalidate()
        timer = nil
    }
}
