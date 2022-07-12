//
//  TripLocation.swift
//  Ride Report
//
//  Created by William Henderson on 10/27/14.
//  Copyright (c) 2014 Knock Softwae, Inc. All rights reserved.
//

import Foundation
import CoreData
import CoreLocation
import CoreMotion
import MapKit
import SwiftyJSON
import CocoaLumberjack
import RouteRecorder

public class TripLocation: NSManagedObject {
    
    convenience init(routeLocation location: Location) {
        let context = CoreDataManager.shared.currentManagedObjectContext()
        self.init(entity: NSEntityDescription.entity(forEntityName: "TripLocation", in: context)!, insertInto: context)
        
        self.horizontalAccuracy = location.horizontalAccuracy
        self.latitude = location.latitude
        self.longitude = location.longitude
        self.speed = location.speed
        self.verticalAccuracy = location.verticalAccuracy
        self.date = location.date
    }
   
    public func coordinate() -> CLLocationCoordinate2D {
        return CLLocationCoordinate2DMake(self.latitude, self.longitude)
    }
}
