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
            HStack(spacing: 20) {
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
                
                Spacer()
                
                Text(speedUnit.rawValue)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 4)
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
                    // Header
                    VStack(spacing: 8) {
                        Text(session.startTime, style: .date)
                            .font(.title2)
                            .fontWeight(.bold)
                        
                        Text(session.startTime, style: .time)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    .padding(.top)
                    
                    // Stats Grid
                    LazyVGrid(columns: [
                        GridItem(.flexible()),
                        GridItem(.flexible())
                    ], spacing: 16) {
                        DetailStatCard(
                            title: "Duration",
                            value: session.formattedDuration,
                            icon: "clock.fill",
                            color: .blue
                        )
                        
                        DetailStatCard(
                            title: "Max Speed",
                            value: String(format: "%.1f %@", session.maxSpeed(in: speedUnit), speedUnit.rawValue),
                            icon: "speedometer",
                            color: .red
                        )
                        
                        DetailStatCard(
                            title: "Avg Speed",
                            value: String(format: "%.1f %@", session.averageSpeed(in: speedUnit), speedUnit.rawValue),
                            icon: "gauge.medium",
                            color: .orange
                        )
                        
                        DetailStatCard(
                            title: "Data Points",
                            value: "\(session.records.count)",
                            icon: "chart.dots.scatter",
                            color: .purple
                        )
                    }
                    .padding(.horizontal)
                    
                    // Speed Graph
                    if !session.records.isEmpty {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Speed Over Time")
                                .font(.headline)
                                .padding(.horizontal)
                            
                            SpeedGraphView(
                                records: session.records,
                                unit: speedUnit
                            )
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
