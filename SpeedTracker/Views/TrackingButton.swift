//
//  TrackingButton.swift
//  SpeedTracker
//
//  Created on 20/01/2026.
//

import SwiftUI

struct TrackingButton: View {
    let isTracking: Bool
    let isWaitingForGPS: Bool
    let action: () -> Void
    
    private var buttonState: ButtonState {
        if isWaitingForGPS {
            return .waiting
        } else if isTracking {
            return .tracking
        } else {
            return .idle
        }
    }
    
    private enum ButtonState {
        case idle, waiting, tracking
        
        var icon: String {
            switch self {
            case .idle: return "play.fill"
            case .waiting: return "antenna.radiowaves.left.and.right"
            case .tracking: return "stop.fill"
            }
        }
        
        var text: String {
            switch self {
            case .idle: return "Start Tracking"
            case .waiting: return "Waiting for GPS..."
            case .tracking: return "Stop Tracking"
            }
        }
        
        var gradientColors: [Color] {
            switch self {
            case .idle: return [.green, .blue]
            case .waiting: return [.orange, .yellow]
            case .tracking: return [.red, .red.opacity(0.8)]
            }
        }
        
        var shadowColor: Color {
            switch self {
            case .idle: return .blue.opacity(0.4)
            case .waiting: return .orange.opacity(0.4)
            case .tracking: return .red.opacity(0.4)
            }
        }
    }
    
    var body: some View {
        Button(action: action) {
            HStack(spacing: 12) {
                if isWaitingForGPS {
                    ProgressView()
                        .progressViewStyle(CircularProgressViewStyle(tint: .white))
                        .scaleEffect(0.9)
                } else {
                    Image(systemName: buttonState.icon)
                        .font(.title2)
                }
                
                Text(buttonState.text)
                    .font(.headline)
            }
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 18)
            .background(
                RoundedRectangle(cornerRadius: 16)
                    .fill(
                        LinearGradient(
                            colors: buttonState.gradientColors,
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
            )
            .shadow(
                color: buttonState.shadowColor,
                radius: 10,
                x: 0,
                y: 5
            )
        }
        .buttonStyle(.plain)
        .animation(.spring(duration: 0.3), value: buttonState.text)
    }
}

#Preview {
    VStack(spacing: 20) {
        TrackingButton(isTracking: false, isWaitingForGPS: false) {}
        TrackingButton(isTracking: false, isWaitingForGPS: true) {}
        TrackingButton(isTracking: true, isWaitingForGPS: false) {}
    }
    .padding()
}
