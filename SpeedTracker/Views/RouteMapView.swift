//
//  RouteMapView.swift
//  SpeedTracker
//
//  Created on 25/01/2026.
//

import SwiftUI
import MapKit

struct RouteMapView: View {
    let records: [SpeedRecord]
    let unit: SpeedUnit
    
    @State private var isMapReady = false
    
    private var coordinates: [CLLocationCoordinate2D] {
        records.map { CLLocationCoordinate2D(latitude: $0.latitude, longitude: $0.longitude) }
    }
    
    private var mapRegion: MKCoordinateRegion {
        guard !coordinates.isEmpty else {
            return MKCoordinateRegion(
                center: CLLocationCoordinate2D(latitude: 0, longitude: 0),
                span: MKCoordinateSpan(latitudeDelta: 0.01, longitudeDelta: 0.01)
            )
        }
        
        let latitudes = coordinates.map { $0.latitude }
        let longitudes = coordinates.map { $0.longitude }
        
        let minLat = latitudes.min() ?? 0
        let maxLat = latitudes.max() ?? 0
        let minLon = longitudes.min() ?? 0
        let maxLon = longitudes.max() ?? 0
        
        let center = CLLocationCoordinate2D(
            latitude: (minLat + maxLat) / 2,
            longitude: (minLon + maxLon) / 2
        )
        
        let latDelta = (maxLat - minLat) * 1.4 // Add some padding
        let lonDelta = (maxLon - minLon) * 1.4
        
        // Ensure minimum span for very short routes
        let span = MKCoordinateSpan(
            latitudeDelta: max(latDelta, 0.005),
            longitudeDelta: max(lonDelta, 0.005)
        )
        
        return MKCoordinateRegion(center: center, span: span)
    }
    
    private var speedRange: (min: Double, max: Double) {
        let speeds = records.map { $0.speed(in: unit) }
        let minSpeed = speeds.min() ?? 0
        let maxSpeed = speeds.max() ?? 100
        return (min: minSpeed, max: maxSpeed)
    }
    
    private var avgSpeed: Double {
        guard !records.isEmpty else { return 0 }
        let total = records.reduce(0.0) { $0 + $1.speed(in: unit) }
        return total / Double(records.count)
    }
    
    /// Returns a color for a given speed value based on min/avg/max gradient
    private func colorForSpeed(_ speed: Double) -> Color {
        let range = speedRange.max - speedRange.min
        guard range > 0 else { return .green }
        
        let normalized = (speed - speedRange.min) / range
        let avgNormalized = (avgSpeed - speedRange.min) / range
        
        if normalized <= avgNormalized {
            // Interpolate between green and orange
            let t = normalized / avgNormalized
            return interpolateColor(from: .green, to: .orange, t: t)
        } else {
            // Interpolate between orange and red
            let t = (normalized - avgNormalized) / (1.0 - avgNormalized)
            return interpolateColor(from: .orange, to: .red, t: t)
        }
    }
    
    private func interpolateColor(from: Color, to: Color, t: Double) -> Color {
        let clampedT = max(0, min(1, t))
        
        // Convert colors to RGB components
        let fromComponents = UIColor(from).cgColor.components ?? [0, 0, 0, 1]
        let toComponents = UIColor(to).cgColor.components ?? [0, 0, 0, 1]
        
        let r = fromComponents[0] + (toComponents[0] - fromComponents[0]) * clampedT
        let g = fromComponents[1] + (toComponents[1] - fromComponents[1]) * clampedT
        let b = fromComponents[2] + (toComponents[2] - fromComponents[2]) * clampedT
        
        return Color(red: r, green: g, blue: b)
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if records.count < 2 {
                // Empty/insufficient data state
                ZStack {
                    RoundedRectangle(cornerRadius: 12)
                        .fill(Color.gray.opacity(0.1))
                    
                    VStack(spacing: 8) {
                        Image(systemName: "map")
                            .font(.largeTitle)
                            .foregroundStyle(.tertiary)
                        
                        Text("Not enough data to display route map")
                            .font(.caption)
                            .foregroundStyle(.tertiary)
                    }
                }
                .frame(height: 200)
            } else {
                ZStack {
                    if isMapReady {
                        Map(initialPosition: .region(mapRegion), interactionModes: []) {
                            // Draw route segments with speed-based colors
                            ForEach(0..<records.count - 1, id: \.self) { index in
                        let startRecord = records[index]
                        let endRecord = records[index + 1]
                        let avgSegmentSpeed = (startRecord.speed(in: unit) + endRecord.speed(in: unit)) / 2
                        
                        MapPolyline(coordinates: [
                            CLLocationCoordinate2D(latitude: startRecord.latitude, longitude: startRecord.longitude),
                            CLLocationCoordinate2D(latitude: endRecord.latitude, longitude: endRecord.longitude)
                        ])
                        .stroke(colorForSpeed(avgSegmentSpeed), lineWidth: 4)
                    }
                    
                    // Start marker
                    if let firstRecord = records.first {
                        Annotation("Start", coordinate: CLLocationCoordinate2D(latitude: firstRecord.latitude, longitude: firstRecord.longitude)) {
                            ZStack {
                                Circle()
                                    .fill(.green)
                                    .frame(width: 24, height: 24)
                                Image(systemName: "flag.fill")
                                    .font(.system(size: 12))
                                    .foregroundStyle(.white)
                            }
                        }
                    }
                    
                    // End marker
                    if let lastRecord = records.last, records.count > 1 {
                        Annotation("End", coordinate: CLLocationCoordinate2D(latitude: lastRecord.latitude, longitude: lastRecord.longitude)) {
                            ZStack {
                                Circle()
                                    .fill(.red)
                                    .frame(width: 24, height: 24)
                                Image(systemName: "flag.checkered")
                                    .font(.system(size: 12))
                                    .foregroundStyle(.white)
                            }
                        }
                        }
                    }
                    .transition(.opacity)
                    } else {
                        // Loading placeholder
                        RoundedRectangle(cornerRadius: 12)
                            .fill(Color.gray.opacity(0.1))
                            .overlay {
                                ProgressView()
                                    .scaleEffect(1.2)
                            }
                    }
                }
                .frame(height: 200)
                .clipShape(RoundedRectangle(cornerRadius: 12))
                .onAppear {
                    // Load map asynchronously
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                        withAnimation(.easeIn(duration: 0.3)) {
                            isMapReady = true
                        }
                    }
                }
                
                // Speed gradient legend
                HStack(spacing: 8) {
                    Text(String(format: "%.0f", speedRange.min))
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                    
                    LinearGradient(
                        colors: [.green, .orange, .red],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                    .frame(height: 8)
                    .clipShape(Capsule())
                    
                    Text(String(format: "%.0f", speedRange.max))
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                    
                    Text(unit.rawValue)
                        .font(.caption2)
                        .foregroundStyle(.tertiary)
                }
                .padding(.horizontal, 4)
            }
        }
    }
}

#Preview {
    let sampleRecords = [
        SpeedRecord(timestamp: Date(), speedMps: 5, latitude: 52.520, longitude: 13.405, altitude: 34),
        SpeedRecord(timestamp: Date().addingTimeInterval(10), speedMps: 10, latitude: 52.521, longitude: 13.406, altitude: 35),
        SpeedRecord(timestamp: Date().addingTimeInterval(20), speedMps: 15, latitude: 52.522, longitude: 13.407, altitude: 36),
        SpeedRecord(timestamp: Date().addingTimeInterval(30), speedMps: 8, latitude: 52.523, longitude: 13.408, altitude: 35)
    ]
    
    RouteMapView(records: sampleRecords, unit: .kmh)
        .padding()
}
