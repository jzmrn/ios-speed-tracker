//
//  SpeedGraphView.swift
//  SpeedTracker
//
//  Created on 20/01/2026.
//

import SwiftUI
import Charts

struct SpeedGraphView: View {
    let records: [SpeedRecord]
    let unit: SpeedUnit
    
    private var displayRecords: [SpeedRecord] {
        // Limit to last 100 records for performance
        Array(records.suffix(100))
    }
    
    private var maxY: Double {
        let maxSpeed = displayRecords.map { $0.speed(in: unit) }.max() ?? 100
        return max(maxSpeed * 1.2, 20) // At least 20, or 20% above max
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Speed Over Time")
                .font(.headline)
                .foregroundStyle(.secondary)
            
            if displayRecords.isEmpty {
                // Empty state
                ZStack {
                    RoundedRectangle(cornerRadius: 12)
                        .fill(Color.gray.opacity(0.1))
                    
                    VStack(spacing: 8) {
                        Image(systemName: "chart.line.uptrend.xyaxis")
                            .font(.largeTitle)
                            .foregroundStyle(.tertiary)
                        
                        Text("Start tracking to see your speed graph")
                            .font(.caption)
                            .foregroundStyle(.tertiary)
                    }
                }
                .frame(height: 200)
            } else {
                // Speed chart
                Chart {
                    ForEach(displayRecords) { record in
                        LineMark(
                            x: .value("Time", record.timestamp),
                            y: .value("Speed", record.speed(in: unit))
                        )
                        .foregroundStyle(
                            LinearGradient(
                                colors: [.blue, .green],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .lineStyle(StrokeStyle(lineWidth: 2.5, lineCap: .round))
                        
                        AreaMark(
                            x: .value("Time", record.timestamp),
                            y: .value("Speed", record.speed(in: unit))
                        )
                        .foregroundStyle(
                            LinearGradient(
                                colors: [.blue.opacity(0.3), .blue.opacity(0.05)],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                    }
                }
                .chartYScale(domain: 0...maxY)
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
                            if let speed = value.as(Double.self) {
                                Text("\(Int(speed))")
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
                            colors: [.blue, .green],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    .frame(width: 8, height: 8)
                
                Text("Speed (\(unit.rawValue))")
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
        SpeedGraphView(records: [], unit: .kmh)
        
        // With data
        SpeedGraphView(
            records: (0..<50).map { i in
                SpeedRecord(
                    timestamp: Date().addingTimeInterval(Double(i) * 2),
                    speedMps: Double.random(in: 10...30),
                    latitude: 0,
                    longitude: 0
                )
            },
            unit: .kmh
        )
    }
    .padding()
}
