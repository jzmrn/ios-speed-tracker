//
//  TrackingButton.swift
//  SpeedTracker
//
//  Created on 20/01/2026.
//

import SwiftUI

struct TrackingButton: View {
    let isTracking: Bool
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Image(systemName: isTracking ? "stop.fill" : "play.fill")
                    .font(.title2)
                
                Text(isTracking ? "Stop Tracking" : "Start Tracking")
                    .font(.headline)
            }
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 18)
            .background(
                RoundedRectangle(cornerRadius: 16)
                    .fill(
                        LinearGradient(
                            colors: isTracking 
                                ? [.red, .red.opacity(0.8)]
                                : [.green, .blue],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
            )
            .shadow(
                color: isTracking ? .red.opacity(0.4) : .blue.opacity(0.4),
                radius: 10,
                x: 0,
                y: 5
            )
        }
        .buttonStyle(.plain)
        .animation(.spring(duration: 0.3), value: isTracking)
    }
}

#Preview {
    VStack(spacing: 20) {
        TrackingButton(isTracking: false) {}
        TrackingButton(isTracking: true) {}
    }
    .padding()
}
