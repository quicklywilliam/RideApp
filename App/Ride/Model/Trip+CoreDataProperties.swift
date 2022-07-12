//
//  Trip+CoreDataProperties.swift
//  Ride
//
//  Created by William Henderson on 8/3/17.
//  Copyright © 2017 Knock Softwae, Inc. All rights reserved.
//

import Foundation
import CoreData


extension Trip {
    @NSManaged public var activityTypeInteger: Int16
    @NSManaged public var displayDataURLString: String?
    @NSManaged public var endDate: Date
    @NSManaged public var endingPlacemarkName: String?
    @NSManaged public var healthKitUuid: String?
    @NSManaged public var isInProgress: Bool
    @NSManaged public var isSavedToHealthKit: Bool
    @NSManaged public var isSynced: Bool
    @NSManaged public var length: Float
    @NSManaged public var movingSpeed: NSNumber?
    @NSManaged public var startingPlacemarkName: String?
    @NSManaged public var routeGeoJson: String?
    @NSManaged public var isSummarySynced: Bool
    @NSManaged public var uuid: String!
    @NSManaged public var bikeTripOfTripsListRow: TripsListRow?
    @NSManaged public var otherTripOfTripsListRow: TripsListRow?
    @NSManaged public var tripTrophies: NSSet
    
    @NSManaged public var climacon: String?
    @NSManaged public var temperature: NSNumber?
    @NSManaged public var cloudiness: NSNumber?
    @NSManaged public var windSpeed: NSNumber?
    @NSManaged public var rainOneHourAccumulation: NSNumber?
    @NSManaged public var snowOneHourAccumulation: NSNumber?
    
    @NSManaged public var startLocation: TripLocation?
    @NSManaged public var endLocation: TripLocation?
}
