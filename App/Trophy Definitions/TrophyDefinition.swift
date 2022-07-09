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
    case unknown = 0
    case count
    case countRecurring
    case streak
    case impressiveDistance
}

public struct TrophyDefinition {
    public static let emptyBodyPlaceholderString = "???"
    
    let formatString: String!
    var emoji: String = ""
    var instructions: String? = nil
    var iconURL: URL? = nil
    var type: TrophyType!
    var exactValue: Int16?
    var recurringValue: Int16?
    var maxValue: Int16?
    var minValue: Int16?
    var moreInfoUrl: URL? = nil
    
    private var _trophyProgress: TrophyProgress? = nil
    
    var trophyProgress: TrophyProgress? {
        if let trophyProgress = _trophyProgress {
            return trophyProgress
        }
        
        return TripTrophy.trophyProgressForTrophyDefiniton(trophyDefinition: self)
    }
    
    init?(_ dictionary: JSON) {
        guard let emoji = dictionary["emoji"].string else {
            return nil
        }
        
        guard let typeInt = dictionary["type"].int16 else {
            return nil
            }
        
        guard let formatString = dictionary["format_string"].string else {
            return nil
        }
        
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
        self.instructions = dictionary["instructions"].string
        self.exactValue = dictionary["exact_value"].int16
        self.recurringValue = dictionary["recurring_value"].int16
        self.maxValue = dictionary["max_value"].int16
        self.minValue = dictionary["min_value"].int16
    }
    
}
