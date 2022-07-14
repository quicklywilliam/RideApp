//
//  TrophyDefinition.swift
//  RouteRecorder
//
//  Created by William Henderson on 10/19/17.
//  Copyright © 2017 Knock Softwae, Inc. All rights reserved.
//

import Foundation
import SwiftyJSON

@objc public enum TrophyCalculationType : Int16, Encodable {
    case singleRideConditions = 0 // awards any ride matching conditions
    case totalRideCount // awards based on total ride count
    case totalRideDistance // awards based on total ride distance
    case rideStreak // awards based on multi day ride streak
}

public struct TrophyDefinition: Equatable, Encodable {
    public static let emptyBodyPlaceholderString = "???"
    var calculationType: TrophyCalculationType!
    var range: TrophyCalculationRange? // should be given except for singleRideConditions
    var conditions: [TrophyCondition] = [] // should be given singleRideConditions

    var emoji: String = ""
    var displayEmoji: String {
        if self.emoji == "" || self.emoji.containsUnsupportEmoji {
            // support for older versions of iOS without a given emoji
            return "🏆"
        }
        
        return self.emoji.preferredSkinTonedEmoji
    }
    
    var formatString: String = ""
    func displayString(forCount count: Int)->String {
        if formatString.contains("%i") {
            return String(format: formatString, count)
        }
        
        return formatString
    }
    
    var encouragementInstructions: String? = nil
    var encouragementName: String? = nil
    var iconURL: URL? = nil
    var moreInfoUrl: URL? = nil
    var trophyCategory: TrophyCategory!
    
    var reward: TrophyReward!
    
    enum CodingKeys: String, CodingKey {
        case calculationType = "calculation_type"
        case range = "range"
        case emoji
        case formatString = "format_string"
        case conditions
        case encouragementName = "encouragement_title"
        case encouragementInstructions = "encouragement_instructions"
        case iconURL = "icon_url"
        case moreInfoUrl = "more_info_url"
        case reward = "reward"
    }
    
    private var _trophyProgress: TrophyProgress? = nil
    
    var trophyProgress: TrophyProgress {
        if let trophyProgress = _trophyProgress {
            return trophyProgress
        }
        
        return TripTrophy.trophyProgressForTrophyDefiniton(trophyDefinition: self)
    }
    
    public static func == (lhs: TrophyDefinition, rhs: TrophyDefinition) -> Bool {
        return lhs.calculationType == rhs.calculationType
            && lhs.range == rhs.range
            && lhs.conditions == rhs.conditions
            && lhs.emoji == rhs.emoji
            && lhs.formatString == rhs.formatString
            && lhs.encouragementInstructions == rhs.encouragementInstructions
            && lhs.encouragementName == rhs.encouragementName
            && lhs.iconURL == rhs.iconURL
            && lhs.moreInfoUrl == rhs.moreInfoUrl
    }
    
    init(calculationType: TrophyCalculationType, category: TrophyCategory) {
        self.trophyCategory = category
        self.calculationType = calculationType
    }
    
    init?(_ dictionary: JSON, category: TrophyCategory) {
        guard let emoji = dictionary["emoji"].string else {
            return nil
        }
        
        guard let calculationTypeInt = dictionary["calculation_type"].int16 else {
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
        
        if let range = TrophyCalculationRange(dictionary["range"]) {
            self.range = range
        }
        
        if let conditionsJson = dictionary["conditions"].array {
            self.conditions = []
            for conditionJson in conditionsJson {
                if let condition = TrophyCondition(conditionJson) {
                    self.conditions.append(condition)
                }
            }
        }
        
        if let urlString = dictionary["more_info_url"].string {
            self.moreInfoUrl = URL(string: urlString)
        }
        
        if let reward = TrophyReward(dictionary["reward"]) {
            self.reward = reward
        }
        
        self.emoji = emoji
        self.formatString = formatString
        self.calculationType = TrophyCalculationType(rawValue: calculationTypeInt)
        self.encouragementInstructions = dictionary["encouragement_instructions"].string
        self.encouragementName = dictionary["encouragement_title"].string
    }
    
}
