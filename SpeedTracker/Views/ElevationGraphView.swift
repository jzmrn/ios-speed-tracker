//
//  ElevationGraphView.swift
//  SpeedTracker
//
//  Created on 20/01/2026.
//

import SwiftUI
import Charts

struct ElevationGraphView: View {
    let records: [SpeedRecord]
    
    private var displayRecords: [SpeedRecord] {
        // Limit to last 100 records for performance
        Array(records.suffix(100))
    }
    
    private var altitudeRange: (min: Double, max: Double) {
        let altitudes = displayRecords.map { $0.altitude }
        let minAlt = altitudes.min() ?? 0
        let maxAlt = altitudes.max() ?? 100
        let padding = max((maxAlt - minAlt) * 0.1, 10) // At least 10m padding
        return (minAlt - padding, maxAlt + padding)
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if displayRecords.isEmpty {
                // Empty state
                ZStack {
                    RoundedRectangle(cornerRadius: 12)
                        .fill(Color.gray.opacity(0.1))
                    
                    VStack(spacing: 8) {
                        Image(systemName: "mountain.2")
                            .font(.largeTitle)
                            .foregroundStyle(.tertiary)
                        
                        Text("No elevation data available")
                            .font(.caption)
                            .foregroundStyle(.tertiary)
                    }
                }
                .frame(height: 200)
            } else {
                // Elevation chart
                Chart {
                    ForEach(displayRecords) { record in
                        LineMark(
                            x: .value("Time", record.timestamp),
                            y: .value("Elevation", record.altitude)
                        )
                        .foregroundStyle(
                            LinearGradient(
                                colors: [.green, .brown],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .lineStyle(StrokeStyle(lineWidth: 2.5, lineCap: .round))
                        
                        AreaMark(
                            x: .value("Time", record.timestamp),
                            yStart: .value("Base", altitudeRange.min),
                            yEnd: .value("Elevation", record.altitude)
                        )
                        .foregroundStyle(
                            LinearGradient(
                                colors: [.green.opacity(0.3), .green.opacity(0.05)],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                    }
                }
                .chartYScale(domain: altitudeRange.min...altitudeRange.max)
                .chartXAxis {
                    AxisMarks(values: .automatic(desiredCount: 4)) { _ in
                        AxisGridLine()
                        AxisValueLabel(format: .dateTime.minute().second())
                    }
                }
                .chartYAxis {
                    AxisMarks(position: .leading, values: .automatic(desiredCount: 5)) { value in
                        AxisGridLine()
                        AxisValueLabel {
                            if let altitude = value.as(Double.self) {
                                Text("\(Int(altitude))m")
                            }
                        }
                    }
                }
                .frame(height: 200)
                .padding(.vertical, 8)
            }
            
            // Legend
            HStack {
                Circle()
                    .fill(
                        LinearGradient(
                            colors: [.green, .brown],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    .frame(width: 8, height: 8)
                
                Text("Elevation (m)")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                
                Spacer()
                
                if !displayRecords.isEmpty {
                    Text("\(displayRecords.count) points")
                        .font(.caption2)
                        .foregroundStyle(.tertiary)
                }
            }
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(Color(.systemBackground))
                .shadow(color: .black.opacity(0.05), radius: 10, x: 0, y: 4)
        )
    }
}

#Preview {
    VStack {
        // Empty state
        ElevationGraphView(records: [])
        
        // With data
        ElevationGraphView(
            records: (0..<50).map { i in
                SpeedRecord(
                    timestamp: Date().addingTimeInterval(Double(i) * 2),
                    speedMps: Double.random(in: 10...30),
                    latitude: 0,
                    longitude: 0,
                    altitude: 100 + Double(i) * 0.5 + Double.random(in: -2...2)
                )
            }
        )
    }
    .padding()
}
