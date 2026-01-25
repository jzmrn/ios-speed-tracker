//
//  SessionStore.swift
//  SpeedTracker
//
//  Created on 20/01/2026.
//

import Foundation

@MainActor
class SessionStore: ObservableObject {
    @Published private(set) var sessions: [TrackingSession] = []
    
    private let fileManager = FileManager.default
    private let sessionsFileName = "tracking_sessions.json"
    
    private var sessionsFileURL: URL {
        let documentsDirectory = fileManager.urls(for: .documentDirectory, in: .userDomainMask).first!
        return documentsDirectory.appendingPathComponent(sessionsFileName)
    }
    
    init() {
        loadSessions()
    }
    
    // MARK: - Public Methods
    
    func saveSession(_ session: TrackingSession) async {
        // Only save completed sessions
        guard session.endTime != nil else { return }
        
        // Skip sessions shorter than 1 second with no data
        if session.records.isEmpty && session.duration < 1 {
            return
        }
        
        // Finalize session to calculate and store distance/elevation
        let finalizedSession = session.finalized()
        sessions.insert(finalizedSession, at: 0) // Add new sessions at the beginning
        await persistSessions()
    }
    
    func deleteSession(at indexSet: IndexSet) {
        sessions.remove(atOffsets: indexSet)
        Task { await persistSessions() }
    }
    
    func deleteSession(_ session: TrackingSession) {
        sessions.removeAll { $0.id == session.id }
        Task { await persistSessions() }
    }
    
    func clearAllSessions() {
        sessions.removeAll()
        Task { await persistSessions() }
    }
    
    // MARK: - Private Methods
    
    private func loadSessions() {
        guard fileManager.fileExists(atPath: sessionsFileURL.path) else {
            sessions = []
            return
        }
        
        do {
            let data = try Data(contentsOf: sessionsFileURL)
            let decoder = JSONDecoder()
            decoder.dateDecodingStrategy = .iso8601
            sessions = try decoder.decode([TrackingSession].self, from: data)
        } catch {
            print("Error loading sessions: \(error)")
            sessions = []
        }
    }
    
    private func persistSessions() async {
        do {
            let encoder = JSONEncoder()
            encoder.dateEncodingStrategy = .iso8601
            encoder.outputFormatting = .prettyPrinted
            let data = try encoder.encode(sessions)
            try data.write(to: sessionsFileURL, options: .atomic)
        } catch {
            print("Error saving sessions: \(error)")
        }
    }
}
