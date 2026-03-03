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
    // MARK: - Shared Instance
    static let shared = SpeedTrackingViewModel()
    
    // MARK: - Published Properties
    @Published var currentSpeed: Double = 0
    @Published var maxSpeed: Double = 0
    @Published var minSpeed: Double = Double.infinity
    @Published var averageSpeed: Double = 0
    @Published var speedRecords: [SpeedRecord] = []
    @Published var isTracking = false
    @Published var isWaitingForGPS = false
    @Published var isSaving = false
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
    private var trackingStartedAt: Date?  // When the user pressed start button
    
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
        
        // Enter waiting state - session will start when first valid data arrives
        isWaitingForGPS = true
        currentSession = nil
        trackingStartedAt = Date()  // Record when user pressed start
        
        // Start location updates
        locationManager.startTracking()
        
        // Start Live Activity with waiting state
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
        
        // Clear waiting state
        isWaitingForGPS = false
        
        // Stop timer
        stopTimer()
        
        // End session and save - properly mutate the struct
        if var session = currentSession {
            session.endTime = Date()
            currentSession = session
            
            // Capture the session value for the async task
            let sessionToSave = session
            
            // Show saving state
            isSaving = true
            
            Task {
                // Run save and minimum delay in parallel, wait for both
                async let saveTask: () = sessionStore.saveSession(sessionToSave)
                async let delayTask: () = Task.sleep(nanoseconds: 500_000_000)
                
                _ = await (saveTask, try? delayTask)
                
                // Clear the screen after saving
                resetState()
                isSaving = false
            }
        }
        
        // End Live Activity
        Task {
            await liveActivityManager.endActivity()
        }
    }
    
    private func resetState() {
        speedRecords = []
        maxSpeed = 0
        minSpeed = Double.infinity
        averageSpeed = 0
        currentSpeed = 0
        sessionDuration = 0
        currentSession = nil
        trackingStartedAt = nil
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
        // If we're waiting for GPS, check if this is a fresh location update
        // iOS can return cached locations with timestamps from before tracking started
        if isWaitingForGPS {
            guard let startedAt = trackingStartedAt else { return }
            
            // Allow 2 second tolerance for GPS timing variations
            let tolerance: TimeInterval = 2.0
            let cutoffTime = startedAt.addingTimeInterval(-tolerance)
            
            // Reject stale cached locations - keep waiting for fresh GPS data
            guard record.timestamp >= cutoffTime else {
                print("Rejected stale cached location: timestamp \(record.timestamp) is before tracking started at \(startedAt)")
                return
            }
            
            // This is fresh data - start the session now
            isWaitingForGPS = false
            currentSession = TrackingSession(startTime: Date())  // Use current time, not GPS timestamp
            startTimer()
        }
        
        // Validate that the record's timestamp is within the session's time bounds
        // iOS can provide cached location data with timestamps from before tracking started
        guard var session = currentSession else { return }
        
        guard session.isRecordWithinBounds(record) else {
            // Reject records with timestamps outside the session bounds
            print("Rejected record with timestamp \(record.timestamp) - outside session bounds (started: \(session.startTime))")
            return
        }
        
        speedRecords.append(record)
        
        // Add the record to the session
        session.records.append(record)
        currentSession = session
        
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
