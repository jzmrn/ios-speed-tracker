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
    
    /// Returns only records with timestamps within the session's time bounds.
    /// This filters out stale/cached location data that iOS may provide with timestamps from before tracking started.
    var validRecords: [SpeedRecord] {
        records.filter { isRecordWithinBounds($0) }
    }
    
    var duration: TimeInterval {
        let end = endTime ?? Date()
        return end.timeIntervalSince(startTime)
    }
    
    var maxSpeed: Double {
        validRecords.map { $0.speedMps }.max() ?? 0
    }
    
    var minSpeed: Double {
        guard !validRecords.isEmpty else { return 0 }
        let positiveSpeedRecords = validRecords.filter { $0.speedMps >= 0 }
        return positiveSpeedRecords.map { $0.speedMps }.min() ?? 0
    }
    
    var averageSpeed: Double {
        guard !validRecords.isEmpty else { return 0 }
        let positiveSpeedRecords = validRecords.filter { $0.speedMps >= 0 }
        guard !positiveSpeedRecords.isEmpty else { return 0 }
        let total = positiveSpeedRecords.reduce(0) { $0 + $1.speedMps }
        return total / Double(positiveSpeedRecords.count)
    }
    
    var isActive: Bool {
        endTime == nil
    }
    
    /// Check if a record's timestamp falls within the session's time bounds
    /// - Parameter record: The speed record to validate
    /// - Returns: true if the record's timestamp is within the session's start and end time
    func isRecordWithinBounds(_ record: SpeedRecord) -> Bool {
        // Allow a small tolerance (1 second) for timing variations
        let tolerance: TimeInterval = 1.0
        let adjustedStartTime = startTime.addingTimeInterval(-tolerance)
        
        // Record must be after session start (with tolerance)
        guard record.timestamp >= adjustedStartTime else {
            return false
        }
        
        // If session has ended, record must be before or at end time (with tolerance)
        if let end = endTime {
            let adjustedEndTime = end.addingTimeInterval(tolerance)
            guard record.timestamp <= adjustedEndTime else {
                return false
            }
        }
        
        return true
    }
    
    /// Add a record to the session if it's within the session's time bounds
    /// - Parameter record: The speed record to add
    /// - Returns: true if the record was added, false if it was rejected
    @discardableResult
    mutating func addRecordIfValid(_ record: SpeedRecord) -> Bool {
        guard isRecordWithinBounds(record) else {
            return false
        }
        records.append(record)
        return true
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
    
    /// Calculate total distance from valid records
    func calculateTotalDistance() -> Double {
        guard validRecords.count >= 2 else { return 0 }
        
        var totalDistance: Double = 0
        
        for i in 1..<validRecords.count {
            let prevRecord = validRecords[i - 1]
            let currentRecord = validRecords[i]
            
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
    
    /// Calculate elevation gain and loss from valid records
    func calculateElevation() -> (gain: Double, loss: Double) {
        guard validRecords.count >= 2 else { return (0, 0) }
        
        var gain: Double = 0
        var loss: Double = 0
        
        // Use a threshold to filter out GPS noise (typically 3-5 meters)
        let elevationThreshold: Double = 3.0
        var lastSignificantAltitude = validRecords[0].altitude
        
        for i in 1..<validRecords.count {
            let currentAltitude = validRecords[i].altitude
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
            records: validRecords,
            totalDistanceMeters: calculateTotalDistance(),
            elevationGainMeters: elevation.gain,
            elevationLossMeters: elevation.loss
        )
    }
}
