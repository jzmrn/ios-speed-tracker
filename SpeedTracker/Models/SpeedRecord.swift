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
