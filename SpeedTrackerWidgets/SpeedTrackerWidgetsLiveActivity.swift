//
//  SpeedTrackerWidgetsLiveActivity.swift
//  SpeedTrackerWidgets
//
//  Created on 20/01/2026.
//

import ActivityKit
import WidgetKit
import SwiftUI

struct SpeedTrackerWidgetsLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: SpeedTrackerWidgetsAttributes.self) { context in
            // Lock screen/banner UI
            LockScreenView(context: context)
        } dynamicIsland: { context in
            DynamicIsland {
                // Expanded UI
                DynamicIslandExpandedRegion(.leading) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("MAX")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                        Text(context.state.maxSpeedFormatted)
                            .font(.title2)
                            .fontWeight(.bold)
                            .foregroundStyle(.red)
                    }
                }
                
                DynamicIslandExpandedRegion(.trailing) {
                    VStack(alignment: .trailing, spacing: 2) {
                        Text("AVG")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                        Text(context.state.averageSpeedFormatted)
                            .font(.title2)
                            .fontWeight(.bold)
                            .foregroundStyle(.orange)
                    }
                }
                
                DynamicIslandExpandedRegion(.center) {
                    VStack(spacing: 2) {
                        Text(context.state.currentSpeedFormatted)
                            .font(.system(size: 44, weight: .bold, design: .rounded))
                            .foregroundStyle(.green)
                        Text(context.state.speedUnit)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                
                DynamicIslandExpandedRegion(.bottom) {
                    HStack {
                        Image(systemName: "location.fill")
                            .foregroundStyle(.green)
                        Text("Speed Tracking Active")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            } compactLeading: {
                Image(systemName: "speedometer")
                    .foregroundStyle(.green)
            } compactTrailing: {
                Text(context.state.currentSpeedFormatted)
                    .font(.system(.body, design: .rounded))
                    .fontWeight(.bold)
                    .foregroundStyle(.green)
            } minimal: {
                Image(systemName: "speedometer")
                    .foregroundStyle(.green)
            }
        }
    }
}

// MARK: - Lock Screen View
struct LockScreenView: View {
    let context: ActivityViewContext<SpeedTrackerWidgetsAttributes>
    
    var body: some View {
        HStack(spacing: 16) {
            // Current Speed (main)
            VStack(spacing: 2) {
                Text(context.state.currentSpeedFormatted)
                    .font(.system(size: 48, weight: .bold, design: .rounded))
                    .foregroundStyle(.green)
                Text(context.state.speedUnit)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity)
            
            // Divider
            Rectangle()
                .fill(.secondary.opacity(0.3))
                .frame(width: 1, height: 60)
            
            // Stats
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Image(systemName: "arrow.up")
                        .font(.caption)
                        .foregroundStyle(.red)
                    Text("Max: \(context.state.maxSpeedFormatted)")
                        .font(.subheadline)
                        .fontWeight(.medium)
                }
                
                HStack {
                    Image(systemName: "chart.line.uptrend.xyaxis")
                        .font(.caption)
                        .foregroundStyle(.orange)
                    Text("Avg: \(context.state.averageSpeedFormatted)")
                        .font(.subheadline)
                        .fontWeight(.medium)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding()
        .background(Color(.systemBackground))
    }
}

// MARK: - Preview
#Preview("Lock Screen", as: .content, using: SpeedTrackerWidgetsAttributes(sessionStartTime: Date())) {
    SpeedTrackerWidgetsLiveActivity()
} contentStates: {
    SpeedTrackerWidgetsAttributes.ContentState(
        currentSpeed: 85.2,
        maxSpeed: 124.5,
        averageSpeed: 67.3,
        speedUnit: "km/h",
        isTracking: true
    )
}
