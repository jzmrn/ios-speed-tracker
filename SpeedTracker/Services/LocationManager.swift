//
//  LocationManager.swift
//  SpeedTracker
//
//  Created on 20/01/2026.
//

import Foundation
import CoreLocation
import Combine

class LocationManager: NSObject, ObservableObject {
    private let locationManager = CLLocationManager()
    
    @Published var currentSpeed: Double = 0 // meters per second
    @Published var currentLocation: CLLocation?
    @Published var authorizationStatus: CLAuthorizationStatus = .notDetermined
    @Published var isTracking = false
    @Published var errorMessage: String?
    
    private var speedSubject = PassthroughSubject<SpeedRecord, Never>()
    var speedPublisher: AnyPublisher<SpeedRecord, Never> {
        speedSubject.eraseToAnyPublisher()
    }
    
    override init() {
        super.init()
        locationManager.delegate = self
        locationManager.desiredAccuracy = kCLLocationAccuracyBestForNavigation
        locationManager.activityType = .automotiveNavigation
        locationManager.distanceFilter = 5 // Update every 5 meters
        locationManager.allowsBackgroundLocationUpdates = true
        locationManager.pausesLocationUpdatesAutomatically = false
        locationManager.showsBackgroundLocationIndicator = true
        
        authorizationStatus = locationManager.authorizationStatus
    }
    
    func requestPermission() {
        locationManager.requestWhenInUseAuthorization()
    }
    
    func requestAlwaysPermission() {
        locationManager.requestAlwaysAuthorization()
    }
    
    func startTracking() {
        guard authorizationStatus == .authorizedWhenInUse || 
              authorizationStatus == .authorizedAlways else {
            requestPermission()
            return
        }
        
        isTracking = true
        locationManager.startUpdatingLocation()
    }
    
    func stopTracking() {
        isTracking = false
        locationManager.stopUpdatingLocation()
        currentSpeed = 0
    }
}

// MARK: - CLLocationManagerDelegate
extension LocationManager: CLLocationManagerDelegate {
    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let location = locations.last else { return }
        
        currentLocation = location
        
        // Speed is in meters per second, -1 means invalid (iOS hasn't calculated speed yet)
        var speed = location.speed
        var hasValidSpeed = speed >= 0
        
        #if targetEnvironment(simulator)
        // Simulate speed in simulator since GPS speed is unavailable
        if speed < 0 {
            speed = Double.random(in: 5...25) // Simulate 18-90 km/h
            hasValidSpeed = true
        }
        #endif
        
        // Update UI with current speed (show 0 if invalid)
        currentSpeed = hasValidSpeed ? speed : 0
        
        // Only record data points with valid speed values
        // iOS needs multiple position updates to calculate speed, so the first
        // update often has an invalid speed (-1). We skip these to avoid
        // false "0 speed" data points at the start of tracking.
        guard hasValidSpeed else { return }
        
        let record = SpeedRecord(
            timestamp: location.timestamp,
            speedMps: speed,
            latitude: location.coordinate.latitude,
            longitude: location.coordinate.longitude,
            altitude: location.altitude
        )
        speedSubject.send(record)
    }
    
    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        authorizationStatus = manager.authorizationStatus
        
        switch authorizationStatus {
        case .authorizedWhenInUse:
            // Prompt for always authorization for background tracking
            requestAlwaysPermission()
        case .authorizedAlways:
            errorMessage = nil
        case .denied, .restricted:
            errorMessage = "Location access denied. Please enable in Settings."
            stopTracking()
        case .notDetermined:
            break
        @unknown default:
            break
        }
    }
    
    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        if let clError = error as? CLError {
            switch clError.code {
            case .denied:
                errorMessage = "Location access denied."
                stopTracking()
            case .locationUnknown:
                // Temporary error, continue trying
                break
            default:
                errorMessage = "Location error: \(error.localizedDescription)"
            }
        }
    }
}
