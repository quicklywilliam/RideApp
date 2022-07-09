//
//  TrophyProgress.swift
//  RouteRecorder
//
//  Created by William Henderson on 10/19/17.
//  Copyright © 2017 Knock Softwae, Inc. All rights reserved.
//

import Foundation
import SwiftyJSON

public struct TrophyProgress {
    var progress: Double = 0
    var count: Int = 0
    
    var body: String? = nil
    var imageURL: URL? = nil
    var instructions: String? = nil
    var lastEarned: Date? = nil
    
    var reward: TrophyReward? = nil
}
