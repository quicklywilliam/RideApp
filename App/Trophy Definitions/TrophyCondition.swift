//
//  TrophyCondition.swift
//  Ride
//
//  Created by William Henderson on 7/11/22.
//  Copyright © 2022 Knock Softwae, Inc. All rights reserved.
//

import Foundation
import SwiftyJSON

@objc public enum TrophyConditionType : Int16, Encodable {
    case temperature = 0
    case windSpeed
    case cloudiness
    case rainVolume
    case snowVolume
    case origin
    case destination
    case startDate
    case endDate
    
    var debugDescription: String {
        return self.description
    }
    
    var description: String {
        switch self {
        case .temperature:
            return "Temperature (ºc)"
        case .windSpeed:
            return "Wind Speed (m/s)"
        case .cloudiness:
            return "Cloudiness (%)"
        case .rainVolume:
            return "Rain Volume (mm)"
        case .snowVolume:
            return "Snow Volume (mm)"
        case .origin:
            return "Origin"
        case .destination:
            return "Destination"
        case .startDate:
            return "Start Date"
        case .endDate:
            return "End Date"
        }
    }
}

public struct TrophyCondition: Equatable, Encodable {
    var conditionType: TrophyConditionType = .temperature
    var range: TrophyCalculationRange! = TrophyCalculationRange()
    
    enum CodingKeys: String, CodingKey {
        case conditionType = "condition_type"
        case range = "range"
    }
    
    var description: String {
        return conditionType.description + " " + range.description
    }
    
    init?() {
    }
    
    init?(_ dictionary: JSON) {
        guard let conditionType = dictionary["condition_type"].int16 else {
            return nil
        }
        
        self.conditionType = TrophyConditionType(rawValue: conditionType) ?? TrophyConditionType.temperature
        
        if let range = TrophyCalculationRange(dictionary["range"]) {
            self.range = range
        }
    }
    
    public static func == (lhs: TrophyCondition, rhs: TrophyCondition) -> Bool {
        return lhs.conditionType == rhs.conditionType && lhs.range == rhs.range
    }
}
