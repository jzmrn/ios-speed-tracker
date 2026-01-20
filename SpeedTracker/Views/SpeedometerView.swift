//
//  SpeedometerView.swift
//  SpeedTracker
//
//  Created on 20/01/2026.
//

import SwiftUI

struct SpeedometerView: View {
    let speed: String
    let unit: String
    let isTracking: Bool
    
    var body: some View {
        VStack(spacing: 8) {
            ZStack {
                // Background circle
                Circle()
                    .stroke(
                        LinearGradient(
                            colors: [
                                isTracking ? .green.opacity(0.3) : .gray.opacity(0.2),
                                isTracking ? .blue.opacity(0.3) : .gray.opacity(0.1)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 20
                    )
                    .frame(width: 220, height: 220)
                
                // Animated ring when tracking
                if isTracking {
                    Circle()
                        .trim(from: 0, to: 0.7)
                        .stroke(
                            LinearGradient(
                                colors: [.green, .blue],
                                startPoint: .leading,
                                endPoint: .trailing
                            ),
                            style: StrokeStyle(lineWidth: 8, lineCap: .round)
                        )
                        .frame(width: 220, height: 220)
                        .rotationEffect(.degrees(-90))
                }
                
                VStack(spacing: 4) {
                    Text(speed)
                        .font(.system(size: 64, weight: .bold, design: .rounded))
                        .foregroundStyle(isTracking ? .primary : .secondary)
                        .contentTransition(.numericText())
                        .animation(.spring(duration: 0.3), value: speed)
                    
                    Text(unit)
                        .font(.title2)
                        .fontWeight(.medium)
                        .foregroundStyle(.secondary)
                }
            }
            
            // Tracking status indicator
            HStack(spacing: 8) {
                Circle()
                    .fill(isTracking ? .green : .gray)
                    .frame(width: 10, height: 10)
                
                Text(isTracking ? "Tracking Active" : "Tap to change unit")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .padding(.top, 8)
        }
        .padding()
    }
}

#Preview {
    VStack {
        SpeedometerView(speed: "85.2", unit: "km/h", isTracking: true)
        SpeedometerView(speed: "0.0", unit: "km/h", isTracking: false)
    }
}
