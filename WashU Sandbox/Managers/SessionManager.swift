//
//  SessionManager.swift
//  WashU Sandbox
//
//  Created by Sasha Levine on 4/22/26.
//

import Foundation


class SessionManager {
    static let shared = SessionManager()
    
    private let startKey = "sessionStartTime"
    private let totalKey = "totalSessionTimeToday"
    private let dateKey = "sessionDate"
    
    //start the ession for the day
    func startSession() {
        resetIfNewDay()
        UserDefaults.standard.set(Date(), forKey: startKey)
    }
    
    // End the session and save the total time
    func endSession() {
        guard let start = UserDefaults.standard.object(forKey: startKey) as? Date else { return }
        
        let duration = Date().timeIntervalSince(start)
        let currentTotal = UserDefaults.standard.double(forKey: totalKey)
        
        UserDefaults.standard.set(currentTotal + duration, forKey: totalKey)
        UserDefaults.standard.removeObject(forKey: startKey)
    }
    
    // Get todays total session time
    func getTodaySessionTime() -> TimeInterval {
        resetIfNewDay()
        return UserDefaults.standard.double(forKey: totalKey)
    }
    
    // Reset the session timer if its a new day
    private func resetIfNewDay() {
        let today = Calendar.current.startOfDay(for: Date())
        let savedDate = UserDefaults.standard.object(forKey: dateKey) as? Date
        
        if savedDate == nil || savedDate! < today {
            UserDefaults.standard.set(today, forKey: dateKey)
            UserDefaults.standard.set(0, forKey: totalKey)
        }
    }
}
