//
//  TrophyDefinition.swift
//  RouteRecorder
//
//  Created by William Henderson on 10/19/17.
//  Copyright © 2017 Knock Softwae, Inc. All rights reserved.
//

import Foundation
import SwiftyJSON

@objc public enum TrophyType : Int16 {
    case simple = 0
    case rideCount
    case rideCountRecurring
    case rideStreak
    case aggregateDistance
}

public struct TrophyDefinition {
    public static let emptyBodyPlaceholderString = "???"
    
    let formatString: String!

    var emoji: String = ""
    var displayEmoji: String {
        if self.emoji == "" || self.emoji.containsUnsupportEmoji {
            // support for older versions of iOS without a given emoji
            return "🏆"
        }
        
        return self.emoji.preferredSkinTonedEmoji
    }
    
    var encouragementInstructions: String? = nil
    var encouragementName: String? = nil
    var iconURL: URL? = nil
    var type: TrophyType!
    var exactValue: Int?
    var recurringValue: Int?
    var maxValue: Int?
    var minValue: Int?
    var moreInfoUrl: URL? = nil
    var trophyCategory: TrophyCategory!
    
    private var _trophyProgress: TrophyProgress? = nil
    
    var trophyProgress: TrophyProgress {
        if let trophyProgress = _trophyProgress {
            return trophyProgress
        }
        
        return TripTrophy.trophyProgressForTrophyDefiniton(trophyDefinition: self)
    }
    
    init?(_ dictionary: JSON, category: TrophyCategory) {
        guard let emoji = dictionary["emoji"].string else {
            return nil
        }
        
        guard let typeInt = dictionary["type"].int16 else {
            return nil
            }
        
        guard let formatString = dictionary["format_string"].string else {
            return nil
        }
        
        trophyCategory = category
        
        if let urlString = dictionary["icon_url"].string {
            self.iconURL = URL(string: urlString)
        } else {
            self.iconURL = nil
        }
        
        if let urlString = dictionary["more_info_url"].string {
            self.moreInfoUrl = URL(string: urlString)
        }
        
        self.emoji = emoji
        self.formatString = formatString
        self.type = TrophyType(rawValue: typeInt)
        self.encouragementInstructions = dictionary["encouragement_instructions"].string
        self.encouragementName = dictionary["encouragement_title"].string
        self.exactValue = dictionary["exact_value"].int
        self.recurringValue = dictionary["recurring_value"].int
        self.maxValue = dictionary["max_value"].int
        self.minValue = dictionary["min_value"].int
    }
    
}
