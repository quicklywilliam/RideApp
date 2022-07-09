//
//  TripTrophy+CoreDataProperties.swift
//  Ride
//
//  Created by William Henderson on 8/3/17.
//  Copyright © 2017 Knock Softwae, Inc. All rights reserved.
//

import Foundation
import CoreData


extension TripTrophy {
    @NSManaged public var descriptionText: String
    @NSManaged public var emoji: String
    @NSManaged public var trophyUUID: String?
    @NSManaged public var trophyTypeInteger: Int16
    @NSManaged public var trophyValue: NSNumber?
    @NSManaged public var iconURLString: String?
    @NSManaged public var trip: Trip
    @NSManaged public var earnedAtLatitude: Double
    @NSManaged public var earnedAtLongitude: Double
}
