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
                    EmptyView()
                }
                
                DynamicIslandExpandedRegion(.trailing) {
                    EmptyView()
                }
                
                DynamicIslandExpandedRegion(.center) {
                    VStack(spacing: 2) {
                        Text(context.state.currentSpeedFormatted)
                            .font(.system(size: 44, weight: .bold, design: .rounded))
                            .foregroundStyle(.primary)
                        Text(context.state.speedUnit)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                
                DynamicIslandExpandedRegion(.bottom) {
                    EmptyView()
                }
            } compactLeading: {
                Image(systemName: "speedometer")
                    .foregroundStyle(.green)
            } compactTrailing: {
                Text(context.state.currentSpeedFormatted)
                    .font(.system(.body, design: .rounded))
                    .fontWeight(.bold)
                    .foregroundStyle(.primary)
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
                    .foregroundStyle(.primary)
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
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Image(systemName: "speedometer")
                        .font(.caption)
                        .foregroundStyle(.red)
                    Text("\(context.state.maxSpeedFormatted)")
                        .font(.subheadline)
                        .fontWeight(.medium)
                    Text(context.state.speedUnit)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                
                HStack {
                    Image(systemName: "gauge.medium")
                        .font(.caption)
                        .foregroundStyle(.orange)
                    Text("\(context.state.averageSpeedFormatted)")
                        .font(.subheadline)
                        .fontWeight(.medium)
                    Text(context.state.speedUnit)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                
                HStack {
                    Image(systemName: "gauge.with.dots.needle.0percent")
                        .font(.caption)
                        .foregroundStyle(.green)
                    Text("\(context.state.minSpeedFormatted)")
                        .font(.subheadline)
                        .fontWeight(.medium)
                    Text(context.state.speedUnit)
                        .font(.caption)
                        .foregroundStyle(.secondary)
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
        minSpeed: 12.3,
        averageSpeed: 67.3,
        speedUnit: "km/h",
        isTracking: true
    )
}
