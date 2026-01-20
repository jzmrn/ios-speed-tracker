//
//  SpeedometerView.swift
//  SpeedTracker
//
//  Created on 20/01/2026.
//

import SwiftUI

struct SpeedometerView: View {
    let speed: String
    let isTracking: Bool
    let sessionDuration: String
    
    var body: some View {
        VStack(spacing: 8) {
            Text(speed)
                .font(.system(size: 56, weight: .bold, design: .rounded))
                .foregroundStyle(isTracking ? .primary : .secondary)
                .contentTransition(.numericText())
                .animation(.spring(duration: 0.3), value: speed)
            
            // Session duration indicator
            HStack(spacing: 8) {
                Circle()
                    .fill(isTracking ? .green : .gray)
                    .frame(width: 10, height: 10)
                
                Text(sessionDuration)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .padding()
    }
}

#Preview {
    VStack {
        SpeedometerView(speed: "85.2", isTracking: true, sessionDuration: "00:05:23")
        SpeedometerView(speed: "0.0", isTracking: false, sessionDuration: "00:00:00")
    }
}
