//
//  TrophyReward.swift
//  RouteRecorder
//
//  Created by William Henderson on 10/19/17.
//  Copyright © 2017 Knock Softwae, Inc. All rights reserved.
//

import Foundation
import SwiftyJSON

struct TrophyRewardPlainTextCoupon: Codable {
    var message: String
    
    init?(_ dictionary: JSON) {
        guard let msg = dictionary["message"].string else {
            return nil
        }
        message = msg
    }
}

enum TrophyRewardType {
    case unknown
    case plainTextCoupon(coupon: TrophyRewardPlainTextCoupon)
}

public struct TrophyReward: Codable {
    let description: String!
    let organizationName: String?
    let title: String?
    var voided: Bool = false
    let expires: Date?
    private var coupon: TrophyRewardPlainTextCoupon?
    
    var type: TrophyRewardType {
        if let coupon = self.coupon {
            return .plainTextCoupon(coupon: coupon)
        }
        return .unknown
    }
    
    enum CodingKeys: String, CodingKey {
        case description
        case organizationName = "organization_name"
        case voided
        case expires
        case coupon
        case title
    }
    
    init?(_ dictionary: JSON) {
        guard let description = dictionary["description"].string else {
            return nil
        }
        self.description = description
        
        self.voided = dictionary["voided"].bool ?? false
             
         if let expiresString = dictionary["expires"].string, let expiresDate = Date.dateFromJSONString(expiresString) {
             self.expires = expiresDate
         } else {
             self.expires = nil
         }
        
        self.organizationName = dictionary["organization_name"].string
        self.title = dictionary["title"].string

         
        if let coupon = TrophyRewardPlainTextCoupon(dictionary["coupon"]) {
            self.coupon = coupon
        }
     }
}
