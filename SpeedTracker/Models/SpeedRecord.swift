//
//  SpeedRecord.swift
//  SpeedTracker
//
//  Created on 20/01/2026.
//

import Foundation

struct SpeedRecord: Identifiable, Equatable, Codable {
    let id: UUID
    let timestamp: Date
    let speedMps: Double // Speed in meters per second
    let latitude: Double
    let longitude: Double
    let altitude: Double // Altitude in meters
    
    init(id: UUID = UUID(), timestamp: Date, speedMps: Double, latitude: Double, longitude: Double, altitude: Double = 0) {
        self.id = id
        self.timestamp = timestamp
        self.speedMps = speedMps
        self.latitude = latitude
        self.longitude = longitude
        self.altitude = altitude
    }
    
    // Speed in km/h
    var speedKmh: Double {
        speedMps * 3.6
    }
    
    // Speed in mph
    var speedMph: Double {
        speedMps * 2.237
    }
    
    // Get speed in preferred unit
    func speed(in unit: SpeedUnit) -> Double {
        switch unit {
        case .kmh:
            return speedKmh
        case .mph:
            return speedMph
        }
    }
}

enum SpeedUnit: String, CaseIterable {
    case kmh = "km/h"
    case mph = "mph"
    
    var multiplier: Double {
        switch self {
        case .kmh: return 3.6
        case .mph: return 2.237
        }
    }
}

// MARK: - Min-Max Decimation for Charts

extension Array where Element == SpeedRecord {
    /// Downsamples records using min-max decimation to preserve peaks while improving performance.
    /// - Parameters:
    ///   - threshold: Maximum number of records before downsampling kicks in (default: 300)
    ///   - targetBuckets: Number of buckets to divide the data into (default: 150)
    ///   - valueKeyPath: The key path to the value used for min/max comparison
    /// - Returns: Downsampled array preserving min and max values per bucket, always including first and last records
    func decimated(
        threshold: Int = 300,
        targetBuckets: Int = 150,
        by valueKeyPath: KeyPath<SpeedRecord, Double>
    ) -> [SpeedRecord] {
        guard count > threshold else { return self }
        guard let firstRecord = first, let lastRecord = last else { return self }
        
        let bucketSize = count / targetBuckets
        var result: [SpeedRecord] = []
        
        // Always include the first record
        result.append(firstRecord)
        
        // Process middle buckets (skip first and last record to avoid duplicates)
        for start in Swift.stride(from: bucketSize, to: count - bucketSize, by: bucketSize) {
            let end = Swift.min(start + bucketSize, count - 1)
            let bucket = Array(self[start..<end])
            
            if let minRecord = bucket.min(by: { $0[keyPath: valueKeyPath] < $1[keyPath: valueKeyPath] }),
               let maxRecord = bucket.max(by: { $0[keyPath: valueKeyPath] < $1[keyPath: valueKeyPath] }) {
                // Add in chronological order
                if minRecord.timestamp <= maxRecord.timestamp {
                    result.append(minRecord)
                    if minRecord.id != maxRecord.id { result.append(maxRecord) }
                } else {
                    result.append(maxRecord)
                    if minRecord.id != maxRecord.id { result.append(minRecord) }
                }
            }
        }
        
        // Always include the last record (if not already added)
        if result.last?.id != lastRecord.id {
            result.append(lastRecord)
        }
        
        return result
    }
}
