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

        CoreDataManager.shared.saveContext()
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
        CoreDataManager.shared.saveContext()
        
        // Ensure the ride streak is updated before adding the streak to the notification message
        Profile.profile().updateCurrentRideStreakLength()
        
        guard let lastLoc = route.fetchLastLocation() else {
            trip.sendTripCompletionNotificationLocally(secondsFromNow:0.0, silent: true)
            return
        }
        
        OpenWeatherMapKit.instance.currentWeather(forCoordiante: (latitude: lastLoc.latitude, longitude: lastLoc.longitude)) { forecast, error in
            if let forecast = forecast {
                trip.temperature = NSNumber(value: forecast.main.fahrenheit.currentTemp)
                if let weatherDescription = forecast.weather.first {
                    trip.climacon = weatherDescription.emoji
                }
                CoreDataManager.shared.saveContext()
            }
            
            trip.sendTripCompletionNotificationLocally(secondsFromNow:0.0, silent: true)
        }
        
    }

    private func startup() {
        RouteRecorder.shared.delegate = self
        OpenWeatherMapKit.initialize(withAppId: "e14ad136dff5b996a0cd755a398dcf74")
        
        
        let moc = CoreDataManager.shared.currentManagedObjectContext()
        let tripsFetch = NSFetchRequest<NSFetchRequestResult>(entityName: "Trip")
        do {
            if let fetchedTrips: [Trip] = try moc.fetch(tripsFetch) as? [Trip] {
                AnotherAPIClient.shared.uploadTrips(fetchedTrips)
            }
        } catch {
            fatalError("Failed to fetch trips: \(error)")
        }
        AnotherAPIClient.shared.fetchStats()
    }
}


public class AnotherAPIClient {
    public static let shared = AnotherAPIClient()

    
    public func uploadTrips(_ trips: [Trip]) {
        var trip_data: Array<[String: Any]> = []
            for trip in trips {
                if let route = trip.route {
                    guard (route.isClosed) else {
                        DDLogWarn("Tried to upload route info on unclosed route!")
                        continue
                    }
                }
                trip_data.append([
                    "id": trip.uuid,
                    "start_time": String(Int(trip.startDate.timeIntervalSince1970)),
                    "end_time": String(Int(trip.endDate.timeIntervalSince1970)),
                    "mode": trip.activityType.noun,
                    "device_id": UIDevice.current.identifierForVendor!.uuidString,
                    "postal_code": trip.startingPostalCode,
                    "timezone": NSTimeZone.system.identifier,
                    "distance": trip.length,
                ])
            }
                let headers = ["Authorization": "5f42226a-a103-4c6b-9cc9-9def80e60b7c", "Content-Type": "application/json"]
                let parameters: [String: Any] = ["trips": trip_data]
                
                Alamofire.request("https://api.ridereport.com/v1/rideapp/trips", method:.post, parameters: parameters,encoding: JSONEncoding.default, headers: headers) .responseJSON { (response) in
                    DDLogInfo("Response successful?: \(response.result.isSuccess)")
                    DDLogInfo("Response String: \(String(describing: response.result.value))")
                    
                    var statusCode = response.response?.statusCode
                    if let error = response.result.error as? AFError {
                        statusCode = error._code // statusCode private
                        DDLogError("Request Error: \(String(describing: error.underlyingError))")
                    } else if let error = response.result.error as? URLError {
                        DDLogError("URLError occurred: \(error)")
                    } else {
                        DDLogError("Unknown error: \(String(describing: response.result.error))")
                    }
                    
                    DDLogError("Status Code: \(String(describing: statusCode))")
                }                         
                                
    }
    
    public func fetchStats() {
        let queryItems = [URLQueryItem(name: "token", value: "5f42226a-a103-4c6b-9cc9-9def80e60b7c"), URLQueryItem(name: "device_id", value: UIDevice.current.identifierForVendor!.uuidString)]
        
        var urlComps = URLComponents(string: "https://api.ridereport.com/v1/rideapp/stats")!
        urlComps.queryItems = queryItems
        let statsURL = urlComps.url!
        print(statsURL)
        
        Alamofire.request(statsURL)
                .responseString { response in
                    DDLogInfo("Response successful?: \(response.result.isSuccess)")
                    DDLogInfo("Response String: \(String(describing: response.result.value))")

                    var statusCode = response.response?.statusCode
                    if response.result.isSuccess {
                        // Write the stats from the server to our documents directory
                        let pathWithFilename = CoreDataManager.shared.applicationDocumentsDirectory.appendingPathComponent("stats.json")
                            do {
                                if let response_string = response.result.value {
                                    try response_string.write(to: pathWithFilename,
                                                         atomically: true,
                                                         encoding: .utf8)
                                }
                                
                            } catch {
                                DDLogError("Failed to write stats json to disk")
                            }
                    }
                    else if let error = response.result.error as? AFError {
                        statusCode = error._code // statusCode private
                        DDLogError("Request Error: \(String(describing: error.underlyingError))")
                    } else if let error = response.result.error as? URLError {
                        DDLogError("URLError occurred: \(error)")
                    } else {
                        DDLogError("Unknown error: \(String(describing: response.result.error))")
                    }

                    DDLogError("Status Code: \(String(describing: statusCode))") // the status code
            }
        
    }
}
