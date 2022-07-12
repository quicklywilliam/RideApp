//
//  TripsManager.swift
//  Ride
//
//  Created by William Henderson on 8/31/17.
//  Copyright © 2017 Knock Softwae, Inc. All rights reserved.
//

import Foundation
import RouteRecorder
import CocoaLumberjack
import OpenWeatherMapKit
import Alamofire
import CoreLocation
import CoreData

class TripsManager : NSObject, RouteRecorderDelegate {
    static private(set) var shared : TripsManager!
    
    struct Static {
        static var onceToken : Int = 0
        static var sharedManager : TripsManager?
    }
    
    class func startup() {
        if (TripsManager.shared == nil) {
            TripsManager.shared = TripsManager()
            TripsManager.shared.startup()
        }
    }
    
    override init () {
        super.init()
    }
    
    func didOpenRoute(route: Route) {
        let trip = Trip.findAndUpdateOrCreateTrip(withRoute: route)
        trip.isInProgress = true
        trip.endingPlacemarkName = nil // clear out in case of a reopened trip
        CoreDataManager.shared.saveContext()
        
        if !UIDevice.current.isWiFiEnabled {
            DDLogVerbose("WiFi is turned off.")
        }
    }
    
    func didUpdateInProgressRoute(route: Route) {
        let trip = Trip.findAndUpdateOrCreateTrip(withRoute: route)
        
        if (UIApplication.shared.applicationState == UIApplication.State.active) {
            // avoid saving the database and triggering cloudkit when we are in the background.
            CoreDataManager.shared.saveContext()
        }
    }
    
    func didCancelRoute(withUUID uuid: String) {
        guard let trip = Trip.tripWithUUID(uuid) else {
            return
        }
        
        trip.clearTripInProgressNotification()
        
        CoreDataManager.shared.currentManagedObjectContext().delete(trip)
        CoreDataManager.shared.saveContext()
    }
    
    func didCloseRoute(route: Route) {
        let trip = Trip.findAndUpdateOrCreateTrip(withRoute: route)
        trip.isInProgress = false
        TripStats.invalidateStats()
        
        if let firstLoc = route.fetchFirstLocation(), let lastLoc = route.fetchLastLocation() {
            trip.startLocation = TripLocation(routeLocation: firstLoc)
            trip.endLocation = TripLocation(routeLocation: lastLoc)
        }
        
        if let routeGeoJson = trip.geoJsonRouteString() {
            trip.routeGeoJson = routeGeoJson
            CoreDataManager.shared.saveContext()
            RouteRecorder.setRouteTripGeoJsonStored(route)
        }
                
        guard let lastLoc = route.fetchLastLocation() else {
            trip.sendTripCompletionNotificationLocally(secondsFromNow:0.0, silent: true)
            return
        }
        
        OpenWeatherMapKit.instance.currentWeather(forCoordiante: (latitude: lastLoc.latitude, longitude: lastLoc.longitude)) { forecast, error in
            if let forecast = forecast {
                trip.temperature = NSNumber(value: forecast.main.fahrenheit.currentTemp)
                trip.cloudiness = NSNumber(value: forecast.clouds?.cloudiness ?? 0)
                trip.windSpeed = NSNumber(value: forecast.wind.speed)
                trip.rainOneHourAccumulation = NSNumber(value: forecast.rain?.rain_1h ?? 0)
                trip.snowOneHourAccumulation = NSNumber(value: forecast.snow?.snow_1h ?? 0)
                if let weatherDescription = forecast.weather.first {
                    trip.climacon = weatherDescription.emoji
                }
                CoreDataManager.shared.saveContext()
            }
            
            trip.generateTrophies()
            trip.sendTripCompletionNotificationLocally(secondsFromNow:0.0, silent: true)
        }
        
    }
    
    private func startup() {
        RouteRecorder.shared.delegate = self
        OpenWeatherMapKit.initialize(withAppId: "e14ad136dff5b996a0cd755a398dcf74")
        
    }
}
