//
//  ContentView.swift
//  SpeedTracker
//
//  Created on 20/01/2026.
//

import SwiftUI
import Charts

struct ContentView: View {
    @StateObject private var viewModel = SpeedTrackingViewModel.shared
    
    var body: some View {
        NavigationStack {
            Group {
                if viewModel.hasLocationPermission {
                    GeometryReader { geometry in
                        let isLandscape = geometry.size.width > geometry.size.height
                        
                        if isLandscape {
                            // Landscape: side by side
                            HStack(spacing: 0) {
                                // Left: Speedometer
                                SpeedometerView(
                                    speed: viewModel.currentSpeedFormatted,
                                    isTracking: viewModel.isTracking,
                                    sessionDuration: viewModel.sessionDurationFormatted
                                )
                                .frame(width: geometry.size.width / 2)
                                
                                // Right: Stats and Button
                                VStack {
                                    Spacer()
                                    statsAndButtonSection
                                    Spacer()
                                }
                                .frame(width: geometry.size.width / 2)
                            }
                        } else {
                            // Portrait: vertical layout
                            VStack(spacing: 0) {
                                Spacer()
                                SpeedometerView(
                                    speed: viewModel.currentSpeedFormatted,
                                    isTracking: viewModel.isTracking,
                                    sessionDuration: viewModel.sessionDurationFormatted
                                )
                                Spacer()
                                statsAndButtonSection
                            }
                        }
                    }
                } else {
                    // No permission: show permission request
                    VStack {
                        Spacer()
                        PermissionView(
                            status: viewModel.authorizationStatus,
                            requestAction: viewModel.requestPermission
                        )
                        .padding(.horizontal)
                        Spacer()
                    }
                }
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
    
    // MARK: - Stats and Button Section
    private var statsAndButtonSection: some View {
        VStack(spacing: 16) {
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
            
            // Stats Cards
            HStack(spacing: 12) {
                DetailStatCard(
                    title: "Min Speed",
                    value: viewModel.minSpeedFormatted,
                    unit: viewModel.speedUnit.rawValue,
                    icon: "gauge.with.dots.needle.0percent",
                    color: .green
                )
                
                DetailStatCard(
                    title: "Avg Speed",
                    value: viewModel.averageSpeedFormatted,
                    unit: viewModel.speedUnit.rawValue,
                    icon: "gauge.medium",
                    color: .orange
                )
                
                DetailStatCard(
                    title: "Max Speed",
                    value: viewModel.maxSpeedFormatted,
                    unit: viewModel.speedUnit.rawValue,
                    icon: "speedometer",
                    color: .red
                )
            }
            .padding(.horizontal)
            
            // Start/Stop Button
            TrackingButton(
                isTracking: viewModel.isTracking,
                isWaitingForGPS: viewModel.isWaitingForGPS,
                isSaving: viewModel.isSaving,
                action: viewModel.toggleTracking
            )
            .padding(.horizontal)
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
            
            Text("Speed Tracker needs location access to measure your speed.")
                .font(.caption)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)

            Text("Current status: \(status)")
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
