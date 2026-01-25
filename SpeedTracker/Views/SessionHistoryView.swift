//
//  SessionHistoryView.swift
//  SpeedTracker
//
//  Created on 20/01/2026.
//

import SwiftUI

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
                            icon: "clock.fill",
                            color: .blue
                        )
                        
                        DetailStatCard(
                            title: "Distance",
                            value: formatDetailDistance(session.totalDistance(in: speedUnit), unit: speedUnit),
                            icon: "point.topleft.down.to.point.bottomright.curvepath.fill",
                            color: .cyan
                        )
                        
                        DetailStatCard(
                            title: "Data Points",
                            value: "\(session.records.count)",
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
                                    value: String(format: "%.1f %@", session.minSpeed(in: speedUnit), speedUnit.rawValue),
                                    icon: "gauge.with.dots.needle.0percent",
                                    color: .green
                                )
                                
                                DetailStatCard(
                                    title: "Avg Speed",
                                    value: String(format: "%.1f %@", session.averageSpeed(in: speedUnit), speedUnit.rawValue),
                                    icon: "gauge.medium",
                                    color: .orange
                                )
                                
                                DetailStatCard(
                                    title: "Max Speed",
                                    value: String(format: "%.1f %@", session.maxSpeed(in: speedUnit), speedUnit.rawValue),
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
                                    value: String(format: "%.0f m", session.elevationGain),
                                    icon: "arrow.up.right",
                                    color: .green
                                )
                                
                                DetailStatCard(
                                    title: "Elevation Loss",
                                    value: String(format: "%.0f m", session.elevationLoss),
                                    icon: "arrow.down.right",
                                    color: .pink
                                )
                            }
                            .padding(.horizontal)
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
        }
    }
    
    private func formatDetailDistance(_ distance: Double, unit: SpeedUnit) -> String {
        switch unit {
        case .kmh:
            return String(format: "%.2f km", distance)
        case .mph:
            return String(format: "%.2f mi", distance)
        }
    }
}

// MARK: - Detail Stat Card
struct DetailStatCard: View {
    let title: String
    let value: String
    let icon: String
    let color: Color
    
    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: icon)
                .font(.title2)
                .foregroundStyle(color)
            
            VStack(spacing: 4) {
                Text(value)
                    .font(.headline)
                    .fontWeight(.semibold)
                
                Text(title)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: .infinity)
        .padding()
        .background(color.opacity(0.1))
        .cornerRadius(16)
    }
}

#Preview {
    NavigationStack {
        SessionHistoryView(sessionStore: SessionStore())
    }
}
