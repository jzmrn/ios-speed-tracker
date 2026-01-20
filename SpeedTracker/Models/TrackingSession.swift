//
//  TrackingSession.swift
//  SpeedTracker
//
//  Created on 20/01/2026.
//

import Foundation
import CoreLocation

struct TrackingSession: Identifiable, Codable {
    let id: UUID
    let startTime: Date
    var endTime: Date?
    var records: [SpeedRecord]
    
    // Stored distance and elevation (calculated when session ends)
    var totalDistanceMeters: Double?
    var elevationGainMeters: Double?
    var elevationLossMeters: Double?
    
    init(id: UUID = UUID(), startTime: Date, endTime: Date? = nil, records: [SpeedRecord] = [], totalDistanceMeters: Double? = nil, elevationGainMeters: Double? = nil, elevationLossMeters: Double? = nil) {
        self.id = id
        self.startTime = startTime
        self.endTime = endTime
        self.records = records
        self.totalDistanceMeters = totalDistanceMeters
        self.elevationGainMeters = elevationGainMeters
        self.elevationLossMeters = elevationLossMeters
    }
    
    var duration: TimeInterval {
        let end = endTime ?? Date()
        return end.timeIntervalSince(startTime)
    }
    
    var maxSpeed: Double {
        records.map { $0.speedMps }.max() ?? 0
    }
    
    var minSpeed: Double {
        guard !records.isEmpty else { return 0 }
        let validSpeeds = records.filter { $0.speedMps >= 0 }
        return validSpeeds.map { $0.speedMps }.min() ?? 0
    }
    
    var averageSpeed: Double {
        guard !records.isEmpty else { return 0 }
        let validSpeeds = records.filter { $0.speedMps >= 0 }
        guard !validSpeeds.isEmpty else { return 0 }
        let total = validSpeeds.reduce(0) { $0 + $1.speedMps }
        return total / Double(validSpeeds.count)
    }
    
    var isActive: Bool {
        endTime == nil
    }
    
    func maxSpeed(in unit: SpeedUnit) -> Double {
        maxSpeed * unit.multiplier
    }
    
    func minSpeed(in unit: SpeedUnit) -> Double {
        minSpeed * unit.multiplier
    }
    
    func averageSpeed(in unit: SpeedUnit) -> Double {
        averageSpeed * unit.multiplier
    }
    
    var formattedDuration: String {
        let hours = Int(duration) / 3600
        let minutes = (Int(duration) % 3600) / 60
        let seconds = Int(duration) % 60
        
        if hours > 0 {
            return String(format: "%02d:%02d:%02d", hours, minutes, seconds)
        } else {
            return String(format: "%02d:%02d", minutes, seconds)
        }
    }
    
    // MARK: - Distance Calculations
    
    /// Calculate total distance from records
    func calculateTotalDistance() -> Double {
        guard records.count >= 2 else { return 0 }
        
        var totalDistance: Double = 0
        
        for i in 1..<records.count {
            let prevRecord = records[i - 1]
            let currentRecord = records[i]
            
            let prevLocation = CLLocation(latitude: prevRecord.latitude, longitude: prevRecord.longitude)
            let currentLocation = CLLocation(latitude: currentRecord.latitude, longitude: currentRecord.longitude)
            
            let distance = currentLocation.distance(from: prevLocation)
            totalDistance += distance
        }
        
        return totalDistance
    }
    
    /// Get total distance (stored or calculated)
    var totalDistance: Double {
        totalDistanceMeters ?? calculateTotalDistance()
    }
    
    /// Total distance in kilometers
    var totalDistanceKm: Double {
        totalDistance / 1000.0
    }
    
    /// Total distance in miles
    var totalDistanceMiles: Double {
        totalDistance / 1609.344
    }
    
    func totalDistance(in unit: SpeedUnit) -> Double {
        switch unit {
        case .kmh:
            return totalDistanceKm
        case .mph:
            return totalDistanceMiles
        }
    }
    
    var distanceUnitLabel: (kmh: String, mph: String) {
        ("km", "mi")
    }
    
    // MARK: - Elevation Calculations
    
    /// Calculate elevation gain and loss from records
    func calculateElevation() -> (gain: Double, loss: Double) {
        guard records.count >= 2 else { return (0, 0) }
        
        var gain: Double = 0
        var loss: Double = 0
        
        // Use a threshold to filter out GPS noise (typically 3-5 meters)
        let elevationThreshold: Double = 3.0
        var lastSignificantAltitude = records[0].altitude
        
        for i in 1..<records.count {
            let currentAltitude = records[i].altitude
            let difference = currentAltitude - lastSignificantAltitude
            
            if abs(difference) >= elevationThreshold {
                if difference > 0 {
                    gain += difference
                } else {
                    loss += abs(difference)
                }
                lastSignificantAltitude = currentAltitude
            }
        }
        
        return (gain, loss)
    }
    
    /// Get elevation gain (stored or calculated)
    var elevationGain: Double {
        elevationGainMeters ?? calculateElevation().gain
    }
    
    /// Get elevation loss (stored or calculated)
    var elevationLoss: Double {
        elevationLossMeters ?? calculateElevation().loss
    }
    
    /// Net elevation change (positive = uphill, negative = downhill)
    var netElevation: Double {
        elevationGain - elevationLoss
    }
    
    /// Create a finalized session with calculated values stored
    func finalized() -> TrackingSession {
        let elevation = calculateElevation()
        return TrackingSession(
            id: id,
            startTime: startTime,
            endTime: endTime,
            records: records,
            totalDistanceMeters: calculateTotalDistance(),
            elevationGainMeters: elevation.gain,
            elevationLossMeters: elevation.loss
        )
    }
}
