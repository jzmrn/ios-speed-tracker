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
    
    private var speedRange: (min: Double, max: Double) {
        let speeds = displayRecords.map { $0.speed(in: unit) }
        let minSpeed = speeds.min() ?? 0
        let maxSpeed = speeds.max() ?? 100
        
        // Ensure a minimum range so Charts can generate axis labels
        let actualRange = maxSpeed - minSpeed
        let minimumRange: Double = 10.0  // At least 10 units range for readable axis
        let effectiveRange = max(actualRange, minimumRange)
        
        // Extra headroom so axis labels are never clipped
        let visualPadding = effectiveRange * 0.2
        
        // Center the range if we had to expand it
        let expansion = (effectiveRange - actualRange) / 2
        
        return (
            min: max(0, minSpeed - visualPadding - expansion),  // Never go below 0
            max: maxSpeed + visualPadding + expansion
        )
    }
    
    private var avgY: Double {
        guard !displayRecords.isEmpty else { return 50 }
        let total = displayRecords.reduce(0.0) { $0 + $1.speed(in: unit) }
        return total / Double(displayRecords.count)
    }
    
    /// Creates gradient stops based on min/avg/max values mapped to green/orange/red
    private var speedGradient: LinearGradient {
        let range = speedRange.max - speedRange.min
        guard range > 0 else {
            return LinearGradient(colors: [.green], startPoint: .bottom, endPoint: .top)
        }
        
        // Calculate relative position for average (0 = bottom/min, 1 = top/max)
        let avgStop: CGFloat = CGFloat((avgY - speedRange.min) / range)
        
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
                        Image(systemName: "chart.line.uptrend.xyaxis")
                            .font(.largeTitle)
                            .foregroundStyle(.tertiary)
                        
                        Text("Not enough data to display speed graph")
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
                // Speed chart
                Chart {
                    ForEach(displayRecords) { record in
                        LineMark(
                            x: .value("Time", record.timestamp),
                            y: .value("Speed", record.speed(in: unit))
                        )
                        .foregroundStyle(speedGradient)
                        .lineStyle(StrokeStyle(lineWidth: 2.5, lineCap: .round))
                    }
                }
                .chartXScale(domain: (startTime ?? Date())...(endTime ?? Date()))
                .chartYScale(domain: speedRange.min...speedRange.max)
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
                            if let speed = value.as(Double.self) {
                                Text("\(Int(speed))")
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
                    Text("Min")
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
                    Text("Max")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
                
                Text("(\(unit.rawValue))")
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
                recordsToProcess.decimated(by: \.speedMps)
            }.value
            displayRecords = decimated
            isLoading = false
        }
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
                    longitude: 0,
                    altitude: 100
                )
            },
            unit: .kmh
        )
    }
    .padding()
}
