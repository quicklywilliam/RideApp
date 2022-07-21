//
//  TrophyCategory.swift
//  Ride
//
//  Created by William Henderson on 12/11/17.
//  Copyright © 2017 Knock Softwae, Inc. All rights reserved.
//

import Foundation
import SwiftyJSON

public struct TrophyCategory: Equatable, Encodable {
    var name: String = ""
    var trophyDefinitions: [TrophyDefinition] = []
    var range: TrophyCalculationRange?
    
    enum CodingKeys: String, CodingKey {
            case name
            case trophyDefinitions = "content"
    }
    
    init() {
    }
    
    init?(_ dictionary: JSON) {        
        guard let name = dictionary["name"].string,
            let trophyJsons = dictionary["content"].array else {
                return nil
        }
        
        self.name = name
        
        if let range = TrophyCalculationRange(dictionary["range"]) {
            self.range = range
        }
        
        for trophyJson in trophyJsons {
            if let troph = TrophyDefinition(trophyJson, category: self) {
                trophyDefinitions.append(troph)
            }
        }
    }
    
    public static func == (lhs: TrophyCategory, rhs: TrophyCategory) -> Bool {
        return lhs.name == rhs.name
            && lhs.trophyDefinitions == rhs.trophyDefinitions
    }
}
