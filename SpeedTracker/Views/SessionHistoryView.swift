//
//  SessionHistoryView.swift
//  SpeedTracker
//
//  Created on 20/01/2026.
//

import SwiftUI
import MapKit

struct SessionHistoryView: View {
    @ObservedObject var sessionStore: SessionStore
    @State private var selectedSession: TrackingSession?
    @State private var showingDeleteConfirmation = false
    
    var body: some View {
        Group {
            if sessionStore.sessions.isEmpty {
                EmptyHistoryView()
            } else {
                List {
                    ForEach(sessionStore.sessions) { session in
                        SessionRowView(session: session)
                            .contentShape(Rectangle())
                            .onTapGesture {
                                selectedSession = session
                            }
                    }
                    .onDelete(perform: sessionStore.deleteSession)
                }
                .listStyle(.insetGrouped)
            }
        }
        .navigationTitle("History")
        .navigationBarTitleDisplayMode(.large)
        .toolbar {
            if !sessionStore.sessions.isEmpty {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(role: .destructive) {
                        showingDeleteConfirmation = true
                    } label: {
                        Image(systemName: "trash")
                    }
                }
            }
        }
        .alert("Delete All Sessions?", isPresented: $showingDeleteConfirmation) {
            Button("Cancel", role: .cancel) { }
            Button("Delete All", role: .destructive) {
                sessionStore.clearAllSessions()
            }
        } message: {
            Text("This action cannot be undone.")
        }
        .sheet(item: $selectedSession) { session in
            SessionDetailView(session: session)
        }
    }
}

// MARK: - Empty History View
struct EmptyHistoryView: View {
    var body: some View {
        VStack(spacing: 16) {
            Image(systemName: "clock.arrow.circlepath")
                .font(.system(size: 60))
                .foregroundStyle(.secondary)
            
            Text("No Activities Yet")
                .font(.title2)
                .fontWeight(.semibold)
            
            Text("Your tracked activities will appear here once you complete a session.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 40)
        }
    }
}

// MARK: - Session Row View
struct SessionRowView: View {
    let session: TrackingSession
    @AppStorage("preferredSpeedUnit") private var speedUnitRaw: String = SpeedUnit.kmh.rawValue
    
    private var speedUnit: SpeedUnit {
        SpeedUnit(rawValue: speedUnitRaw) ?? .kmh
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            // Date and Duration
            HStack {
                Text(session.startTime, style: .date)
                    .font(.headline)
                
                Spacer()
                
                Text(session.formattedDuration)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            
            // Time
            Text(session.startTime, style: .time)
                .font(.subheadline)
                .foregroundStyle(.secondary)
            
            // Stats
            HStack(spacing: 16) {
                StatBadge(
                    icon: "speedometer",
                    value: String(format: "%.1f", session.maxSpeed(in: speedUnit)),
                    label: "Max",
                    color: .red
                )
                
                StatBadge(
                    icon: "gauge.medium",
                    value: String(format: "%.1f", session.averageSpeed(in: speedUnit)),
                    label: "Avg",
                    color: .orange
                )
                
                StatBadge(
                    icon: "point.topleft.down.to.point.bottomright.curvepath.fill",
                    value: formatDistance(session.totalDistance(in: speedUnit), unit: speedUnit),
                    label: "Dist",
                    color: .blue
                )
                
                StatBadge(
                    icon: "arrow.up.right",
                    value: String(format: "%.0f m", session.elevationGain),
                    label: "Elev",
                    color: .green
                )
                
                Spacer()
            }
        }
        .padding(.vertical, 4)
    }
    
    private func formatDistance(_ distance: Double, unit: SpeedUnit) -> String {
        switch unit {
        case .kmh:
            return String(format: "%.2f km", distance)
        case .mph:
            return String(format: "%.2f mi", distance)
        }
    }
}

// MARK: - Stat Badge
struct StatBadge: View {
    let icon: String
    let value: String
    let label: String
    let color: Color
    
    var body: some View {
        HStack(spacing: 4) {
            Image(systemName: icon)
                .font(.caption)
                .foregroundStyle(color)
            
            VStack(alignment: .leading, spacing: 0) {
                Text(value)
                    .font(.subheadline)
                    .fontWeight(.semibold)
                
                Text(label)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
        }
    }
}

// MARK: - Session Detail View
struct SessionDetailView: View {
    let session: TrackingSession
    @Environment(\.dismiss) private var dismiss
    @AppStorage("preferredSpeedUnit") private var speedUnitRaw: String = SpeedUnit.kmh.rawValue
    @State private var showingFullScreenMap = false
    
    private var speedUnit: SpeedUnit {
        SpeedUnit(rawValue: speedUnitRaw) ?? .kmh
    }
    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {
                    // Header - Date and Time
                    VStack(spacing: 8) {
                        Text(session.startTime, style: .date)
                            .font(.title2)
                            .fontWeight(.bold)
                        
                        Text(session.startTime, style: .time)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    .padding(.top)
                    
                    // Duration, Distance, and Data Points Cards
                    HStack(spacing: 12) {
                        DetailStatCard(
                            title: "Duration",
                            value: session.formattedDuration,
                            unit: "Hours",
                            icon: "clock.fill",
                            color: .blue
                        )
                        
                        DetailStatCard(
                            title: "Distance",
                            value: String(format: "%.2f", session.totalDistance(in: speedUnit)),
                            unit: speedUnit == .kmh ? "km" : "mi",
                            icon: "point.topleft.down.to.point.bottomright.curvepath.fill",
                            color: .cyan
                        )
                        
                        DetailStatCard(
                            title: "Data Points",
                            value: "\(session.records.count)",
                            unit: "Entries",
                            icon: "chart.dots.scatter",
                            color: .purple
                        )
                    }
                    .padding(.horizontal)
                    
                    // MARK: - Speed Section
                    if !session.validRecords.isEmpty {
                        VStack(alignment: .leading, spacing: 16) {
                            Text("Speed")
                                .font(.title3)
                                .fontWeight(.semibold)
                                .padding(.horizontal)
                            
                            // Speed Graph
                            SpeedGraphView(
                                records: session.validRecords,
                                unit: speedUnit
                            )
                            .padding(.horizontal)
                            
                            // Speed Stats
                            LazyVGrid(columns: [
                                GridItem(.flexible()),
                                GridItem(.flexible()),
                                GridItem(.flexible())
                            ], spacing: 12) {
                                DetailStatCard(
                                    title: "Min Speed",
                                    value: String(format: "%.1f", session.minSpeed(in: speedUnit)),
                                    unit: speedUnit.rawValue,
                                    icon: "gauge.with.dots.needle.0percent",
                                    color: .green
                                )
                                
                                DetailStatCard(
                                    title: "Avg Speed",
                                    value: String(format: "%.1f", session.averageSpeed(in: speedUnit)),
                                    unit: speedUnit.rawValue,
                                    icon: "gauge.medium",
                                    color: .orange
                                )
                                
                                DetailStatCard(
                                    title: "Max Speed",
                                    value: String(format: "%.1f", session.maxSpeed(in: speedUnit)),
                                    unit: speedUnit.rawValue,
                                    icon: "speedometer",
                                    color: .red
                                )
                            }
                            .padding(.horizontal)
                        }
                    }
                    
                    // MARK: - Elevation Section
                    if !session.validRecords.isEmpty {
                        VStack(alignment: .leading, spacing: 16) {
                            Text("Elevation")
                                .font(.title3)
                                .fontWeight(.semibold)
                                .padding(.horizontal)
                            
                            // Elevation Graph
                            ElevationGraphView(records: session.validRecords)
                                .padding(.horizontal)
                            
                            // Elevation Stats
                            HStack(spacing: 16) {
                                DetailStatCard(
                                    title: "Elevation Gain",
                                    value: String(format: "%.0f", session.elevationGain),
                                    unit: "m",
                                    icon: "arrow.up.right",
                                    color: .green
                                )
                                
                                DetailStatCard(
                                    title: "Elevation Loss",
                                    value: String(format: "%.0f", session.elevationLoss),
                                    unit: "m",
                                    icon: "arrow.down.right",
                                    color: .pink
                                )
                            }
                            .padding(.horizontal)
                        }
                    }
                    
                    // MARK: - Route Map Section
                    if !session.validRecords.isEmpty {
                        VStack(alignment: .leading, spacing: 16) {
                            HStack {
                                Text("Route")
                                    .font(.title3)
                                    .fontWeight(.semibold)
                                
                                Spacer()
                                
                                Button {
                                    showingFullScreenMap = true
                                } label: {
                                    Label("Expand", systemImage: "arrow.up.left.and.arrow.down.right")
                                        .font(.subheadline)
                                        .labelStyle(.iconOnly)
                                }
                            }
                            .padding(.horizontal)
                            
                            RouteMapView(
                                records: session.validRecords,
                                unit: speedUnit
                            )
                            .padding(.horizontal)
                            .contentShape(Rectangle())
                            .onTapGesture {
                                showingFullScreenMap = true
                            }
                        }
                    }
                    
                    Spacer(minLength: 40)
                }
            }
            .navigationTitle("Session Details")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                }
            }
            .sheet(isPresented: $showingFullScreenMap) {
                FullScreenMapView(
                    records: session.validRecords,
                    unit: speedUnit
                )
            }
        }
    }
}

// MARK: - Full Screen Map View
struct FullScreenMapView: View {
    let records: [SpeedRecord]
    let unit: SpeedUnit
    @Environment(\.dismiss) private var dismiss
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
        
        let latDelta = (maxLat - minLat) * 1.4
        let lonDelta = (maxLon - minLon) * 1.4
        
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
    
    private func colorForSpeed(_ speed: Double) -> Color {
        let range = speedRange.max - speedRange.min
        guard range > 0 else { return .green }
        
        let normalized = (speed - speedRange.min) / range
        let avgNormalized = (avgSpeed - speedRange.min) / range
        
        if normalized <= avgNormalized {
            let t = avgNormalized > 0 ? normalized / avgNormalized : 0
            return interpolateColor(from: .green, to: .orange, t: t)
        } else {
            let denominator = 1.0 - avgNormalized
            let t = denominator > 0 ? (normalized - avgNormalized) / denominator : 0
            return interpolateColor(from: .orange, to: .red, t: t)
        }
    }
    
    private func interpolateColor(from: Color, to: Color, t: Double) -> Color {
        let clampedT = max(0, min(1, t))
        let fromComponents = UIColor(from).cgColor.components ?? [0, 0, 0, 1]
        let toComponents = UIColor(to).cgColor.components ?? [0, 0, 0, 1]
        
        let r = fromComponents[0] + (toComponents[0] - fromComponents[0]) * clampedT
        let g = fromComponents[1] + (toComponents[1] - fromComponents[1]) * clampedT
        let b = fromComponents[2] + (toComponents[2] - fromComponents[2]) * clampedT
        
        return Color(red: r, green: g, blue: b)
    }
    
    var body: some View {
        NavigationStack {
            ZStack(alignment: .bottom) {
                if isMapReady {
                    Map(initialPosition: .region(mapRegion)) {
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
                        
                        if let firstRecord = records.first {
                            Annotation("Start", coordinate: CLLocationCoordinate2D(latitude: firstRecord.latitude, longitude: firstRecord.longitude)) {
                                ZStack {
                                    Circle()
                                        .fill(.green)
                                        .frame(width: 28, height: 28)
                                    Image(systemName: "flag.fill")
                                        .font(.system(size: 14))
                                        .foregroundStyle(.white)
                                }
                            }
                        }
                        
                        if let lastRecord = records.last, records.count > 1 {
                            Annotation("End", coordinate: CLLocationCoordinate2D(latitude: lastRecord.latitude, longitude: lastRecord.longitude)) {
                                ZStack {
                                    Circle()
                                        .fill(.red)
                                        .frame(width: 28, height: 28)
                                    Image(systemName: "flag.checkered")
                                        .font(.system(size: 14))
                                        .foregroundStyle(.white)
                                }
                            }
                        }
                    }
                    .mapStyle(.standard(elevation: .realistic))
                    .mapControls {
                        MapCompass()
                        MapScaleView()
                    }
                    .ignoresSafeArea(edges: .bottom)
                    .transition(.opacity)
                } else {
                    // Loading state
                    VStack(spacing: 16) {
                        ProgressView()
                            .scaleEffect(1.2)
                        
                        Text("Loading route...")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(Color(.systemGroupedBackground))
                }
                
                // Speed legend overlay
                if isMapReady {
                    HStack(spacing: 8) {
                        Text(String(format: "%.0f", speedRange.min))
                            .font(.caption)
                            .fontWeight(.medium)
                        
                        LinearGradient(
                            colors: [.green, .orange, .red],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                        .frame(width: 120, height: 8)
                        .clipShape(Capsule())
                        
                        Text(String(format: "%.0f", speedRange.max))
                            .font(.caption)
                            .fontWeight(.medium)
                        
                        Text(unit.rawValue)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 12)
                    .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 12))
                    .padding(.bottom, 40)
                }
            }
            .navigationTitle("Route")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                }
            }
            .onAppear {
                // Defer map loading to allow sheet animation to complete smoothly
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                    withAnimation(.easeIn(duration: 0.2)) {
                        isMapReady = true
                    }
                }
            }
        }
    }
}

#Preview {
    NavigationStack {
        SessionHistoryView(sessionStore: SessionStore())
    }
}
