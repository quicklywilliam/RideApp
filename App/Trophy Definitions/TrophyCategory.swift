//
//  TrophyCategory.swift
//  Ride
//
//  Created by William Henderson on 12/11/17.
//  Copyright © 2017 Knock Softwae, Inc. All rights reserved.
//

import Foundation
import SwiftyJSON

public struct TrophyCategory {
    var name: String = ""
    var trophyDefinitions: [TrophyDefinition] = []
    
    init?(_ dictionary: JSON) {        
        guard let name = dictionary["name"].string,
            let trophyJsons = dictionary["content"].array else {
                return nil
        }
        
        self.name = name
        
        for trophyJson in trophyJsons {
            if let troph = TrophyDefinition(trophyJson, category: self) {
                trophyDefinitions.append(troph)
            }
        }
    }
}
