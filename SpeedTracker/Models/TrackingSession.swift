//
//  TrackingSession.swift
//  SpeedTracker
//
//  Created on 20/01/2026.
//

import Foundation

struct TrackingSession: Identifiable, Codable {
    let id: UUID
    let startTime: Date
    var endTime: Date?
    var records: [SpeedRecord]
    
    init(id: UUID = UUID(), startTime: Date, endTime: Date? = nil, records: [SpeedRecord] = []) {
        self.id = id
        self.startTime = startTime
        self.endTime = endTime
        self.records = records
    }
    
    var duration: TimeInterval {
        let end = endTime ?? Date()
        return end.timeIntervalSince(startTime)
    }
    
    var maxSpeed: Double {
        records.map { $0.speedMps }.max() ?? 0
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
}
