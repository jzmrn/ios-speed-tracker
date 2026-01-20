//
//  ContentView.swift
//  SpeedTracker
//
//  Created on 20/01/2026.
//

import SwiftUI
import Charts

struct ContentView: View {
    @StateObject private var viewModel = SpeedTrackingViewModel()
    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {
                    // Current Speed Display
                    SpeedometerView(
                        speed: viewModel.currentSpeedFormatted,
                        unit: viewModel.speedUnit.rawValue,
                        isTracking: viewModel.isTracking
                    )
                    .onTapGesture {
                        viewModel.toggleSpeedUnit()
                    }
                    
                    // Stats Cards
                    HStack(spacing: 16) {
                        StatsCardView(
                            title: "Max Speed",
                            value: viewModel.maxSpeedFormatted,
                            unit: viewModel.speedUnit.rawValue,
                            color: .red
                        )
                        
                        StatsCardView(
                            title: "Avg Speed",
                            value: viewModel.averageSpeedFormatted,
                            unit: viewModel.speedUnit.rawValue,
                            color: .orange
                        )
                    }
                    .padding(.horizontal)
                    
                    // Speed Graph
                    SpeedGraphView(
                        records: viewModel.speedRecords,
                        unit: viewModel.speedUnit
                    )
                    .padding(.horizontal)
                    
                    // Session Duration
                    if viewModel.isTracking || viewModel.sessionDuration > 0 {
                        Text("Session: \(viewModel.sessionDurationFormatted)")
                            .font(.headline)
                            .foregroundStyle(.secondary)
                    }
                    
                    // Start/Stop Button
                    TrackingButton(
                        isTracking: viewModel.isTracking,
                        action: viewModel.toggleTracking
                    )
                    .padding(.horizontal)
                    
                    // Permission Status
                    if !viewModel.hasLocationPermission {
                        PermissionView(
                            status: viewModel.authorizationStatus,
                            requestAction: viewModel.requestPermission
                        )
                        .padding(.horizontal)
                    }
                    
                    // Error Message
                    if let error = viewModel.errorMessage {
                        Text(error)
                            .font(.caption)
                            .foregroundStyle(.red)
                            .padding()
                            .background(Color.red.opacity(0.1))
                            .cornerRadius(8)
                            .padding(.horizontal)
                    }
                }
                .padding(.vertical)
            }
            .navigationTitle("Speed Tracker")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    NavigationLink {
                        SessionHistoryView(sessionStore: viewModel.sessionStore)
                    } label: {
                        Image(systemName: "clock.arrow.circlepath")
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button(action: viewModel.toggleSpeedUnit) {
                        Text(viewModel.speedUnit.rawValue)
                            .font(.headline)
                            .foregroundStyle(.blue)
                    }
                }
            }
        }
    }
}

// MARK: - Permission View
struct PermissionView: View {
    let status: String
    let requestAction: () -> Void
    
    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: "location.slash")
                .font(.largeTitle)
                .foregroundStyle(.orange)
            
            Text("Location Permission Required")
                .font(.headline)
            
            Text("Speed Tracker needs location access to measure your speed. Current status: \(status)")
                .font(.caption)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
            
            Button("Grant Permission") {
                requestAction()
            }
            .buttonStyle(.borderedProminent)
        }
        .padding()
        .background(Color.orange.opacity(0.1))
        .cornerRadius(16)
    }
}



#Preview {
    ContentView()
}
