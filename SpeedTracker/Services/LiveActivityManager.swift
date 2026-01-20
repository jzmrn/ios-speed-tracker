//
//  LiveActivityManager.swift
//  SpeedTracker
//
//  Created on 20/01/2026.
//

import Foundation
import ActivityKit

@MainActor
class LiveActivityManager: ObservableObject {
    @Published var activityID: String?
    @Published var isActivityActive = false
    
    private var currentActivity: Activity<SpeedTrackerWidgetsAttributes>?
    
    func startActivity(speed: Double, maxSpeed: Double, minSpeed: Double, avgSpeed: Double, unit: SpeedUnit) {
        guard ActivityAuthorizationInfo().areActivitiesEnabled else { return }
        
        // End any existing activities before starting new one
        for activity in Activity<SpeedTrackerWidgetsAttributes>.activities {
            Task {
                await activity.end(nil, dismissalPolicy: .immediate)
            }
        }
        
        let attributes = SpeedTrackerWidgetsAttributes(sessionStartTime: Date())
        let state = SpeedTrackerWidgetsAttributes.ContentState(
            currentSpeed: speed,
            maxSpeed: maxSpeed,
            minSpeed: minSpeed,
            averageSpeed: avgSpeed,
            speedUnit: unit.rawValue,
            isTracking: true
        )
        
        let content = ActivityContent(state: state, staleDate: nil)
        
        do {
            let activity = try Activity.request(
                attributes: attributes,
                content: content,
                pushType: nil
            )
            currentActivity = activity
            activityID = activity.id
            isActivityActive = true
        } catch {
            // Live Activity failed to start
        }
    }
    
    func updateActivity(speed: Double, maxSpeed: Double, minSpeed: Double, avgSpeed: Double, unit: SpeedUnit) {
        guard let activity = currentActivity else { return }
        
        let state = SpeedTrackerWidgetsAttributes.ContentState(
            currentSpeed: speed,
            maxSpeed: maxSpeed,
            minSpeed: minSpeed,
            averageSpeed: avgSpeed,
            speedUnit: unit.rawValue,
            isTracking: true
        )
        
        let content = ActivityContent(state: state, staleDate: nil)
        
        Task {
            await activity.update(content)
        }
    }
    
    func endActivity() async {
        guard let activity = currentActivity else { return }
        
        let state = SpeedTrackerWidgetsAttributes.ContentState(
            currentSpeed: 0,
            maxSpeed: 0,
            minSpeed: 0,
            averageSpeed: 0,
            speedUnit: "km/h",
            isTracking: false
        )
        
        let content = ActivityContent(state: state, staleDate: nil)
        
        await activity.end(content, dismissalPolicy: .immediate)
        currentActivity = nil
        activityID = nil
        isActivityActive = false
    }
    
    func endAllActivities() async {
        for activity in Activity<SpeedTrackerWidgetsAttributes>.activities {
            let state = SpeedTrackerWidgetsAttributes.ContentState(
                currentSpeed: 0,
                maxSpeed: 0,
                minSpeed: 0,
                averageSpeed: 0,
                speedUnit: "km/h",
                isTracking: false
            )
            let content = ActivityContent(state: state, staleDate: nil)
            await activity.end(content, dismissalPolicy: .immediate)
        }
        currentActivity = nil
        activityID = nil
        isActivityActive = false
    }
}
