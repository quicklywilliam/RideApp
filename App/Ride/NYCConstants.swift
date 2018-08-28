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
    static let SignedRouteFacilities = ["Signed Route", "Bike-Friendly Parking"]
    static let MarkerLayers: Array<NYCMapLayers> = [.bikeShopLayer, .citibikeLayer, .subwayLayer, .calloutLayer]
    static let LegendRoutes: Array<NYCLegendRouteLabels> = [.protected, .conventional, .shared, .signedRoute, .potentialPath, .potentialRoute]
    static let DotBikingLink = "http://www.nyc.gov/html/dot/html/bicyclists/bicyclists.shtml"
    static let BikeSafetyLink = "http://www.nyc.gov/bikesmart"
    static let MarkerZoomLevelCutoff = 13.0
}

enum NYCLegendRouteLabels: String {
    case protected = "Protected Lane, Access Point"
    case conventional = "Conventional Lane"
    case shared = "Shared Lane"
    case signedRoute = "Signed Route"
    case potentialPath = "Potential Future Protected Lane"
    case potentialRoute = "Potential Future Route"
}

enum NYCMapLayers: String {
    case bikeShopLayer = "Bike Shops"
    case citibikeLayer = "Citibike Stations"
    case subwayLayer = "Subway Stations"
    case calloutLayer = "Callouts"
}

enum NYCMarkerImageNames: String {
    case bikeShopMarker = "marker_gear"
    case bikeShopDot = "bikeshop_dot"
    case bikeShopMarkerSelcted = "marker_gear--selected"
    case subwayMarker = "marker_train"
    case subwayDot = "subway_dot"
    case subwayMarkerSelected = "marker_train--selected"
    case citibikeMarker = "marker_bike"
    case citibikeMarkerSelected = "marker_bike--selected"
    case citibikeDot = "citibike_dot"
    case calloutMarker = "marker_info"
    case calloutMarkerSelected = "marker_info--selected"
    case calloutDot = "info_dot"
}
