//
//  StatsManager.swift
//  WashU Sandbox
//
//  Created by Sasha Levine on 4/22/26.
//

import Foundation
import UIKit

import Foundation

class BlockStatsManager {
    static let shared = BlockStatsManager()
    
    private let key = "blockTypeCounts"
    
    // Increment the block
    func incrementBlock(type: String) {
        var counts = getCounts()
        counts[type] = (counts[type] ?? 0) + 1
        UserDefaults.standard.set(counts, forKey: key)
    }
    
   //Update the total count
    func getCounts() -> [String: Int] {
        return UserDefaults.standard.dictionary(forKey: key) as? [String: Int] ?? [:]
    }
    
    func getTotalBlocks() -> Int {
        return getCounts().values.reduce(0, +)
    }
}
