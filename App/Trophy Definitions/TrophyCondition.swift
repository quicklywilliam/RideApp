//
//  TrophyCondition.swift
//  Ride
//
//  Created by William Henderson on 7/11/22.
//  Copyright © 2022 Knock Softwae, Inc. All rights reserved.
//

import Foundation
import SwiftyJSON

@objc public enum TrophyConditionType : Int16 {
    case temperature = 0
    case windSpeed
    case cloudiness
    case rainVolume
    case snowVolume
    case destinationLongitude
    case destinationLatitude
}

public struct TrophyCondition {
    var conditionType: TrophyConditionType!
    var range: TrophyCalculationRange!
    
    init?(_ dictionary: JSON) {
        guard let conditionType = dictionary["condition_type"].int16 else {
            return nil
        }
        
        self.conditionType = TrophyConditionType(rawValue: conditionType)
        
        if let range = TrophyCalculationRange(dictionary["range"]) {
            self.range = range
        }
    }
}
