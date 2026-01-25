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
    
    @State private var displayRecords: [SpeedRecord] = []
    @State private var isLoading = true
    
    private var startTime: Date? {
        records.first?.timestamp
    }
    
    private var endTime: Date? {
        records.last?.timestamp
    }
    
    private func elapsedTimeString(from date: Date) -> String {
        guard let start = startTime else { return "" }
        let elapsed = date.timeIntervalSince(start)
        let minutes = Int(elapsed) / 60
        let seconds = Int(elapsed) % 60
        return String(format: "%d:%02d", minutes, seconds)
    }
    
    private var altitudeRange: (min: Double, max: Double) {
        let altitudes = displayRecords.map { $0.altitude }
        let minAlt = altitudes.min() ?? 0
        let maxAlt = altitudes.max() ?? 100

        // Extra headroom so axis labels are never clipped
        let visualPadding = (maxAlt - minAlt) * 0.2

        return (
            min: minAlt - visualPadding,
            max: maxAlt + visualPadding
        )
    }

    private var avgAltitude: Double {
        guard !displayRecords.isEmpty else { return 0 }
        let total = displayRecords.reduce(0.0) { $0 + $1.altitude }
        return total / Double(displayRecords.count)
    }
    
    /// Creates gradient stops based on min/avg/max values mapped to green/orange/red
    private var elevationGradient: LinearGradient {
        let range = altitudeRange.max - altitudeRange.min
        guard range > 0 else {
            return LinearGradient(colors: [.green], startPoint: .bottom, endPoint: .top)
        }
        
        // Calculate relative position for average (0 = bottom/min, 1 = top/max)
        let avgStop: CGFloat = CGFloat((avgAltitude - altitudeRange.min) / range)
        
        return LinearGradient(
            stops: [
                .init(color: .green, location: 0.0),
                .init(color: .orange, location: avgStop),
                .init(color: .red, location: 1.0)
            ],
            startPoint: .bottom,
            endPoint: .top
        )
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if records.count < 2 {
                // Empty/insufficient data state
                ZStack {
                    RoundedRectangle(cornerRadius: 12)
                        .fill(Color.gray.opacity(0.1))
                    
                    VStack(spacing: 8) {
                        Image(systemName: "mountain.2")
                            .font(.largeTitle)
                            .foregroundStyle(.tertiary)
                        
                        Text("Not enough data to display elevation graph")
                            .font(.caption)
                            .foregroundStyle(.tertiary)
                    }
                }
                .frame(height: 200)
            } else if isLoading {
                // Loading state
                ZStack {
                    RoundedRectangle(cornerRadius: 12)
                        .fill(Color.gray.opacity(0.1))
                    
                    ProgressView()
                        .scaleEffect(1.2)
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
                        .foregroundStyle(elevationGradient)
                        .lineStyle(StrokeStyle(lineWidth: 2.5, lineCap: .round))
                    }
                }
                .chartXScale(domain: (startTime ?? Date())...(endTime ?? Date()))
                .chartYScale(domain: altitudeRange.min...altitudeRange.max)
                .chartPlotStyle { plotArea in
                    plotArea
                        .padding(.trailing, 16)
                }
                .chartXAxis {
                    AxisMarks(preset: .aligned, values: .automatic(desiredCount: 4)) { value in
                        AxisGridLine()
                        AxisValueLabel {
                            if let date = value.as(Date.self) {
                                Text(elapsedTimeString(from: date))
                            }
                        }
                    }
                }
                .chartYAxis {
                    AxisMarks(position: .leading, values: .automatic(desiredCount: 4)) { value in
                        AxisGridLine()
                        AxisValueLabel {
                            if let altitude = value.as(Double.self) {
                                Text("\(Int(altitude))m")
                            }
                        }
                    }
                }
                .frame(height: 200)
                .drawingGroup()
                .padding(.vertical, 8)
            }
            
            // Legend
            HStack(spacing: 12) {
                HStack(spacing: 4) {
                    Circle()
                        .fill(.green)
                        .frame(width: 6, height: 6)
                    Text("Low")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
                
                HStack(spacing: 4) {
                    Circle()
                        .fill(.orange)
                        .frame(width: 6, height: 6)
                    Text("Avg")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
                
                HStack(spacing: 4) {
                    Circle()
                        .fill(.red)
                        .frame(width: 6, height: 6)
                    Text("High")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
                
                Text("(m)")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                
                Spacer()
                
                if !records.isEmpty {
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
        .task(id: records.count) {
            isLoading = true
            let recordsToProcess = records
            let decimated = await Task.detached(priority: .userInitiated) {
                recordsToProcess.decimated(by: \.altitude)
            }.value
            displayRecords = decimated
            isLoading = false
        }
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
