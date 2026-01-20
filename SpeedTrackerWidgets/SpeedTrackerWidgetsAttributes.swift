//
//  SpeedTrackerWidgetsAttributes.swift
//  SpeedTrackerWidgets
//
//  Shared file with main app - this is a duplicate for the widget target
//  Created on 20/01/2026.
//

import ActivityKit
import Foundation

struct SpeedTrackerWidgetsAttributes: ActivityAttributes {
    public struct ContentState: Codable, Hashable {
        var currentSpeed: Double
        var maxSpeed: Double
        var minSpeed: Double
        var averageSpeed: Double
        var speedUnit: String
        var isTracking: Bool
        
        var currentSpeedFormatted: String {
            String(format: "%.1f", currentSpeed)
        }
        
        var maxSpeedFormatted: String {
            String(format: "%.1f", maxSpeed)
        }
        
        var minSpeedFormatted: String {
            String(format: "%.1f", minSpeed)
        }
        
        var averageSpeedFormatted: String {
            String(format: "%.1f", averageSpeed)
        }
    }
    
    var sessionStartTime: Date
}
