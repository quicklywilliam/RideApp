//
//  NYCConstants.swift
//  Ride Report
//
//  Created by Heather Buletti on 8/8/18.
//  Copyright © 2018 Knock Softwae, Inc. All rights reserved.
//

import Foundation

enum MapFeatureType {
    case bikeshareStation
    case route
    case railStation
    case bikeShop
    case accessPoint
    case callout
}

enum RouteClassification: String {
    case protected = "I"
    case conventional = "II"
    case shared = "III"
    case signed = "Signed Route"
    case dirtTrail = "Dirt Trail"
    case potentialRoute = "Potential Bicycle Route"
    case potentialPath = "Potential Bicycle Path"
}


struct NYCConstants {
    static let signedRouteFacilities = ["Signed Route", "Bike-Friendly Parking"]
}
