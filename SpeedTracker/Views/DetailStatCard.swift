//
//  DetailStatCard.swift
//  SpeedTracker
//
//  Created on 25/01/2026.
//

import SwiftUI

struct DetailStatCard: View {
    let title: String
    let value: String
    let unit: String
    let icon: String
    let color: Color
    
    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: icon)
                .font(.title2)
                .foregroundStyle(color)
            
            VStack(spacing: 4) {
                Text(title)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                
                Text(value)
                    .font(.title2)
                    .fontWeight(.semibold)
                    .contentTransition(.numericText())
                    .animation(.spring(duration: 0.3), value: value)
                
                Text(unit)
                    .font(.caption2)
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
    HStack {
        DetailStatCard(
            title: "Max Speed",
            value: "124.5",
            unit: "km/h",
            icon: "speedometer",
            color: .red
        )
        DetailStatCard(
            title: "Avg Speed",
            value: "67.3",
            unit: "km/h",
            icon: "gauge.medium",
            color: .orange
        )
    }
    .padding()
}
