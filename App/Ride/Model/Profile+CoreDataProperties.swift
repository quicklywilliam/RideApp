//
//  Profile+CoreDataProperties.swift
//  Ride
//
//  Created by William Henderson on 8/3/17.
//  Copyright © 2017 Knock Softwae, Inc. All rights reserved.
//

import Foundation
import CoreData

extension Profile {
    @NSManaged public var dateOfBirth: Date?
    @NSManaged var currentStreakStartDate : Date?
    @NSManaged var currentStreakLength : NSNumber?
    @NSManaged var longestStreakStartDate : Date?
    @NSManaged var longestStreakLength : NSNumber?
    @NSManaged var voucherCode : String?
    @NSManaged var purchaseStore : String?
    @NSManaged var denverSubsidyProgramMember : Bool
//    @NSManaged var userId: UUID!
}
