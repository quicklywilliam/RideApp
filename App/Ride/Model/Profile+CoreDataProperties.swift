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
    @NSManaged var voucherCode : String?
    @NSManaged var purchaseStore : String?
    @NSManaged var denverSubsidyProgramMember : Bool
    @NSManaged public var bikeTypeInteger: Int16
    @NSManaged var lastTrophyMigrationVersionNumber : Int16
    @NSManaged var hasCompletedSetup : Bool
}
