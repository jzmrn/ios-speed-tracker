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
            GeometryReader { geometry in
                ScrollView {
                    VStack(spacing: 0) {
                        // Current Speed Display - centered in available space
                        SpeedometerView(
                            speed: viewModel.currentSpeedFormatted,
                            isTracking: viewModel.isTracking,
                            sessionDuration: viewModel.sessionDurationFormatted
                        )
                        .frame(minHeight: geometry.size.height - 280)
                        
                        // Bottom section
                        VStack(spacing: 16) {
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
