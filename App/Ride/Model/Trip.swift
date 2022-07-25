//
//  Trip.swift
//  Ride Report
//
//  Created by William Henderson on 10/29/14.
//  Copyright (c) 2014 Knock Softwae, Inc. All rights reserved.
//

import Foundation
import SwiftyJSON
import RouteRecorder
import CoreData
import CoreLocation
import CoreMotion
import MapKit
import HealthKit
import OpenWeatherMapKit
import UserNotifications
import CocoaLumberjack

public class  Trip: NSManagedObject {
    var isBeingSavedToHealthKit: Bool = false
    var workoutObject: HKWorkout? = nil
    var wasStoppedManually : Bool = false
    
    public var route: Route? {
        get {
            return Route.findRoute(withUUID: self.uuid)
        }
    }
    
    
    private struct Static {
        static var timeFormatter : DateFormatter!
    }
    
    class var timeDateFormatter : DateFormatter {
        get {
            if (Static.timeFormatter == nil) {
                Static.timeFormatter = DateFormatter()
                Static.timeFormatter.locale = Locale.current
                Static.timeFormatter.dateFormat = "h:mma"
                Static.timeFormatter.amSymbol = (Static.timeFormatter.amSymbol as NSString).lowercased
                Static.timeFormatter.pmSymbol = (Static.timeFormatter.pmSymbol as NSString).lowercased
            }
            
            return Static.timeFormatter
        }
    }
    
    private var tripStateNotification : UILocalNotification? = nil

    var tripStateNotificationIdentifier : String {
        get {
            return self.uuid.lowercased()
        }
    }
    
    var startDate : Date {
        get {
            return self.primitiveValue(forKey: "startDate") as! Date
        }
        set {
            let oldValue = self.primitiveValue(forKey: "startDate") as? Date // could be nil if entity is new
            
            self.willChangeValue(forKey: "startDate")
            self.setPrimitiveValue(newValue, forKey: "startDate")
            self.didChangeValue(forKey: "startDate")
            
            if (newValue != oldValue || (self.bikeTripOfTripsListRow == nil && self.otherTripOfTripsListRow == nil)) {
                updateTripListRow()
            }
        }
    }
    
    var activityType : ActivityType {
        get {
            return ActivityType(rawValue: self.activityTypeInteger) ?? ActivityType.unknown
        }
        set {
            let oldValue = self.activityType
            
            self.activityTypeInteger = newValue.rawValue
            if newValue == .cycling {
                self.sendNotificationAndTrophiesForBikeRide()
            } else {
                self.clearExistingTrophies()
            }
            
            if oldValue != newValue || (self.bikeTripOfTripsListRow == nil && self.otherTripOfTripsListRow == nil) {
                self.updateTripListRow()

                DispatchQueue.main.async {
                    // if we are changing the mode it may need to be re-synced to healthkit
                    self.updateHealthKitWorkout()
                }
            }
        }
    }
    
    var calories: Double? {
        get {
            return (self.primitiveValue(forKey: "calories") as? NSNumber)?.doubleValue
        }
        set {
            let oldValue = self.primitiveValue(forKey: "calories") as? NSNumber
            
            self.willChangeValue(forKey: "calories")
            self.setPrimitiveValue(newValue, forKey: "calories")
            self.didChangeValue(forKey: "calories")
            
            if (oldValue == nil || newValue != oldValue!.doubleValue) {
                DispatchQueue.main.async {
                    // if we are changing the mode it may need to be re-synced to healthkit
                    self.updateHealthKitWorkout()
                }
            }
        }
    }
    
    
    
    private func updateHealthKitWorkout() {
        if (HealthKitManager.hasStarted) {
            self.isSavedToHealthKit = false
            HealthKitManager.shared.saveOrUpdateTrip(self)
        }
    }
    
    private func updateTripListRow() {
        let section = TripsListSection.section(forTrip: self)
        
        if activityType == .cycling {
            self.otherTripOfTripsListRow = nil
            
            if let row = self.bikeTripOfTripsListRow {
                row.updateSortName()
                row.section = section
            } else {
                let row = TripsListRow()
                row.bikeTrip = self
                row.updateSortName()
                row.section = section
            }
        } else {
            self.bikeTripOfTripsListRow = nil
            var row: TripsListRow! = section.otherTripsRow
            
            if row == nil || !row.isOtherTripsRow {
                row = TripsListRow()
                row.isOtherTripsRow = true
                row.updateSortName()
                row.section = section
                section.otherTripsRow = row
            }
            self.otherTripOfTripsListRow = row
        }
    }
    
    convenience init() {
        let context = CoreDataManager.shared.currentManagedObjectContext()
        self.init(entity: NSEntityDescription.entity(forEntityName: "Trip", in: context)!, insertInto: context)
    }
    
    class func findAndUpdateOrCreateTrip(withRoute route: Route) -> Trip {
        var trip: Trip! = Trip.tripWithUUID(route.uuid)
            
        if (trip == nil) {
            let context = CoreDataManager.shared.currentManagedObjectContext()
            trip = Trip(entity: NSEntityDescription.entity(forEntityName: "Trip", in: context)!, insertInto: context)
            trip.uuid = route.uuid
        }
        
        trip.startDate = route.startDate
        trip.endDate = route.endDate
        trip.activityType = route.activityType
        trip.length = route.length
        
        trip.bikeTripOfTripsListRow?.updateSortName() // force a row update so our distance will re-draw
        
        return trip
    }
    
    class func tripCount(activityType: ActivityType? = nil) -> Int {
        let context = CoreDataManager.shared.currentManagedObjectContext()
        let fetchedRequest = NSFetchRequest<Trip>(entityName: "Trip")
        if let activityType = activityType {
            fetchedRequest.predicate = NSPredicate(format: "activityTypeInteger == %i", activityType.rawValue)
        }
        
        if let count = try? context.count(for: fetchedRequest) {
            return count
        }
        
        return 0
    }
    
    class func allBikeTrips(_ limit: Int = 0) -> [Trip] {
        let context = CoreDataManager.shared.currentManagedObjectContext()
        let fetchedRequest = NSFetchRequest<Trip>(entityName: "Trip")
        fetchedRequest.predicate = NSPredicate(format: "activityTypeInteger == %i", ActivityType.cycling.rawValue)
        fetchedRequest.sortDescriptors = [NSSortDescriptor(key: "startDate", ascending: false)]
        if (limit != 0) {
            fetchedRequest.fetchLimit = limit
        }
        
        let results: [Trip]?
        do {
            results = try context.fetch(fetchedRequest)
        } catch let error {
            DDLogWarn(String(format: "Error executing fetch request: %@", error as NSError))
            results = nil
        }
        if (results == nil) {
            return []
        }
        
        return results!
    }
    
    class func allTrips(_ limit: Int = 0) -> [Trip] {
        let context = CoreDataManager.shared.currentManagedObjectContext()
        let fetchedRequest = NSFetchRequest<Trip>(entityName: "Trip")
        fetchedRequest.sortDescriptors = [NSSortDescriptor(key: "startDate", ascending: false)]
        if (limit != 0) {
            fetchedRequest.fetchLimit = limit
        }
        
        let results: [Trip]?
        do {
            results = try context.fetch(fetchedRequest)
        } catch let error {
            DDLogWarn(String(format: "Error executing fetch request: %@", error as NSError))
            results = nil
        }
        if (results == nil) {
            return []
        }
        
        return results!
    }
    
    class func allTripsWithUUIDs(_ limit: Int = 0) -> [Trip] {
        let context = CoreDataManager.shared.currentManagedObjectContext()
        let fetchedRequest = NSFetchRequest<Trip>(entityName: "Trip")
        fetchedRequest.predicate = NSPredicate(format: "uuid != \"\" AND uuid != nil")
        fetchedRequest.sortDescriptors = [NSSortDescriptor(key: "startDate", ascending: false)]
        if (limit != 0) {
            fetchedRequest.fetchLimit = limit
        }
        
        let results: [Trip]?
        do {
            results = try context.fetch(fetchedRequest)
        } catch let error {
            DDLogWarn(String(format: "Error executing fetch request: %@", error as NSError))
            results = nil
        }
        if (results == nil) {
            return []
        }
        
        return results!
    }
    
    class func weekTrips() -> [Trip]? {
        let context = CoreDataManager.shared.currentManagedObjectContext()
        let fetchedRequest = NSFetchRequest<Trip>(entityName: "Trip")
        fetchedRequest.sortDescriptors = [NSSortDescriptor(key: "startDate", ascending: false)]
        fetchedRequest.predicate = NSPredicate(format: "startDate > %@", Date().daysFrom(-7) as CVarArg)
        
        let results: [Trip]?
        do {
            results = try context.fetch(fetchedRequest)
        } catch let error {
            DDLogWarn(String(format: "Error executing fetch request: %@", error as NSError))
            results = nil
        }
        
        if (results == nil || results!.count == 0) {
            return []
        }
        
        return results!
    }
    
    class func tripWithUUID(_ uuid: String) -> Trip! {
        let context = CoreDataManager.shared.currentManagedObjectContext()
        let fetchedRequest = NSFetchRequest<Trip>(entityName: "Trip")
        fetchedRequest.predicate = NSPredicate(format: "uuid == [c] %@", uuid)
        fetchedRequest.fetchLimit = 1
        
        let results: [Trip]?
        do {
            results = try context.fetch(fetchedRequest)
        } catch let error {
            DDLogWarn(String(format: "Error executing fetch request: %@", error as NSError))
            results = nil
        }
        
        if (results == nil || results!.count == 0) {
            return nil
        }
        
        return results!.first
    }
    
    class func bikeTripsOfDay(day: Date) -> [Trip]? {
        let context = CoreDataManager.shared.currentManagedObjectContext()
        let fetchedRequest = NSFetchRequest<Trip>(entityName: "Trip")
        fetchedRequest.predicate = NSPredicate(format: "activityTypeInteger == %i AND startDate >= %@ AND startDate <= %@", ActivityType.cycling.rawValue, day.beginingOfDay() as CVarArg, day.endOfDay() as CVarArg)
        fetchedRequest.sortDescriptors = [NSSortDescriptor(key: "startDate", ascending: true)]
        
        let results: [Trip]?
        do {
            results = try context.fetch(fetchedRequest)
        } catch let error {
            DDLogWarn(String(format: "Error executing fetch request: %@", error as NSError))
            results = nil
        }
        
        if (results == nil || results!.count == 0) {
            return nil
        }
        
        return results!
    }
    
    class func mostRecentBikeTrip() -> Trip? {
        let context = CoreDataManager.shared.currentManagedObjectContext()
        let fetchedRequest = NSFetchRequest<Trip>(entityName: "Trip")
        fetchedRequest.predicate = NSPredicate(format: "activityTypeInteger == %i", ActivityType.cycling.rawValue)
        fetchedRequest.sortDescriptors = [NSSortDescriptor(key: "startDate", ascending: false)]
        fetchedRequest.fetchLimit = 1
        
        let results: [Trip]?
        do {
            results = try context.fetch(fetchedRequest)
        } catch let error {
            DDLogWarn(String(format: "Error executing fetch request: %@", error as NSError))
            results = nil
        }
        
        if (results == nil || results!.count == 0) {
            return nil
        }
        
        return results!.first
    }
    
    class func leastRecentBikeTrip() -> Trip? {
        let context = CoreDataManager.shared.currentManagedObjectContext()
        let fetchedRequest = NSFetchRequest<Trip>(entityName: "Trip")
        fetchedRequest.predicate = NSPredicate(format: "activityTypeInteger == %i", ActivityType.cycling.rawValue)
        fetchedRequest.sortDescriptors = [NSSortDescriptor(key: "startDate", ascending: true)]
        fetchedRequest.fetchLimit = 1
        
        let results: [Trip]?
        do {
            results = try context.fetch(fetchedRequest)
        } catch let error {
            DDLogWarn(String(format: "Error executing fetch request: %@", error as NSError))
            results = nil
        }
        
        if (results == nil || results!.count == 0) {
            return nil
        }
        
        return results!.first
    }
    
    class func numberOfTripsForActivity(activity: ActivityType) -> Int {
        let context = CoreDataManager.shared.currentManagedObjectContext()
        
        let fetchedRequest = NSFetchRequest<Trip>(entityName: "Trip")
        fetchedRequest.resultType = NSFetchRequestResultType.countResultType
        fetchedRequest.predicate = NSPredicate(format: "activityTypeInteger == %i", activity.rawValue)
        
        if let count = try? context.count(for: fetchedRequest) {
            return count
        }
        
        return 0
    }
    class var numberOfCycledTrips : Int {
        let context = CoreDataManager.shared.currentManagedObjectContext()
        
        let fetchedRequest = NSFetchRequest<Trip>(entityName: "Trip")
        fetchedRequest.resultType = NSFetchRequestResultType.countResultType
        fetchedRequest.predicate = NSPredicate(format: "activityTypeInteger == %i", ActivityType.cycling.rawValue)
        
        if let count = try? context.count(for: fetchedRequest) {
            return count
        }
        
        return 0
    }
    
    class var numberOfAutomotiveTrips : Int {
        let context = CoreDataManager.shared.currentManagedObjectContext()
        
        let fetchedRequest = NSFetchRequest<Trip>(entityName: "Trip")
        fetchedRequest.resultType = NSFetchRequestResultType.countResultType
        fetchedRequest.predicate = NSPredicate(format: "activityTypeInteger == %i", ActivityType.automotive.rawValue)
        
        if let count = try? context.count(for: fetchedRequest) {
            return count
        }
        
        return 0
    }
    
    class var numberOfBusTrips : Int {
        let context = CoreDataManager.shared.currentManagedObjectContext()
        
        let fetchedRequest = NSFetchRequest<Trip>(entityName: "Trip")
        fetchedRequest.resultType = NSFetchRequestResultType.countResultType
        fetchedRequest.predicate = NSPredicate(format: "activityTypeInteger == %i", ActivityType.bus.rawValue)
        
        if let count = try? context.count(for: fetchedRequest) {
            return count
        }
        
        return 0
    }
    
    class var numberOfCycledTripsLast30Days : Int {
        let context = CoreDataManager.shared.currentManagedObjectContext()
        
        let fetchedRequest = NSFetchRequest<Trip>(entityName: "Trip")
        fetchedRequest.resultType = NSFetchRequestResultType.countResultType
        fetchedRequest.predicate = NSPredicate(format: "activityTypeInteger == %i AND startDate > %@", ActivityType.cycling.rawValue, Date().daysFrom(-30) as CVarArg)
        
        if let count = try? context.count(for: fetchedRequest) {
            return count
        }
        
        return 0
    }
    
    class var numberOfAutomotiveTripsLast30Days : Int {
        let context = CoreDataManager.shared.currentManagedObjectContext()
        
        let fetchedRequest = NSFetchRequest<Trip>(entityName: "Trip")
        fetchedRequest.resultType = NSFetchRequestResultType.countResultType
        fetchedRequest.predicate = NSPredicate(format: "activityTypeInteger == %i AND startDate > %@", ActivityType.automotive.rawValue, Date().daysFrom(-30) as CVarArg)
        
        if let count = try? context.count(for: fetchedRequest) {
            return count
        }
        
        return 0
    }
    
    class var numberOfBusTripsLast30Days : Int {
        let context = CoreDataManager.shared.currentManagedObjectContext()
        
        let fetchedRequest = NSFetchRequest<Trip>(entityName: "Trip")
        fetchedRequest.resultType = NSFetchRequestResultType.countResultType
        fetchedRequest.predicate = NSPredicate(format: "activityTypeInteger == %i AND startDate > %@", ActivityType.bus.rawValue, Date().daysFrom(-30) as CVarArg)
        
        if let count = try? context.count(for: fetchedRequest) {
            return count
        }
        
        return 0
    }
    
    override public func awakeFromInsert() {
        super.awakeFromInsert()
    }
    
    override public func awakeFromFetch() {
        super.awakeFromFetch()
    }
    
    func duration() -> TimeInterval {
        return fabs(self.startDate.timeIntervalSince(self.endDate))
    }
    
    func saveAndMarkDirty() {
        if (self.hasChanges && self.isSynced) {
            self.isSynced = false
        }
        
        CoreDataManager.shared.saveContext()
    }
    
    func clearTripInProgressNotification() {
        if #available(iOS 10.0, *) {
            UNUserNotificationCenter.current().removeDeliveredNotifications(withIdentifiers: [self.tripStateNotificationIdentifier])
        } else {
            if (self.tripStateNotification != nil) {
                UIApplication.shared.cancelLocalNotification(self.tripStateNotification!)
                self.tripStateNotification = nil
            }
        }
    }
    
    func updateTripInProgressNotification() {
        guard self.activityType == .cycling else {
            // don't show a notification for anything but bike trips
            
            // it's possible an in progress notification was delivered if we originally thought the trip was cycling but then changed our minds,
            // so we need to call clearTripInProgressNotification
            self.clearTripInProgressNotification()
            return
        }
        
        var message = ""
        
        if let route = self.route, route.requiresManualStopping {
            message = String(format: "🌄%@ Ride in progress! Open to end your ride.", self.activityType.emoji)
        } else {
            message = String(format: "%@ ride in progress.", self.activityType.emoji)
        }
        
        let userInfo: [String: Any] = ["uuid" : self.uuid]
        
        if #available(iOS 10.0, *) {
            var backgroundTaskID: UIBackgroundTaskIdentifier = UIBackgroundTaskIdentifier.invalid
            backgroundTaskID = UIApplication.shared.beginBackgroundTask(expirationHandler: { () -> Void in
                DDLogInfo("Schedule trip notification background task expired!")
                UIApplication.shared.endBackgroundTask(backgroundTaskID)
                backgroundTaskID = UIBackgroundTaskIdentifier.invalid
            })
            
            let content = UNMutableNotificationContent()
            content.categoryIdentifier = "RIDE_STARTED_CATEGORY"
            content.sound = nil
            content.body = message
            content.userInfo = userInfo
            
            let request = UNNotificationRequest(identifier: self.tripStateNotificationIdentifier,
                                                content: content,
                                                trigger: nil)
            
            UNUserNotificationCenter.current().add(request) { (error) in
                DispatchQueue.main.async {
                    if (backgroundTaskID != UIBackgroundTaskIdentifier.invalid) {
                        DDLogInfo("Ending trip notification background task!")
                        UIApplication.shared.endBackgroundTask(backgroundTaskID)
                    }
                }
            }
        } else {
            // pre iOS 10 we cannot update notifications so we must cancel and reschedule them
            self.clearTripInProgressNotification()
            
            self.tripStateNotification = UILocalNotification()
            self.tripStateNotification?.alertBody = message
            self.tripStateNotification?.soundName = nil
            self.tripStateNotification?.alertAction = "view"
            self.tripStateNotification?.category = "RIDE_STARTED_CATEGORY"
            self.tripStateNotification?.userInfo = userInfo
            
            // 1 second delay to avoid it being cleared at the end of the run loop by cancelTripStateNotification
            self.tripStateNotification?.fireDate = Date().secondsFrom(1)
            UIApplication.shared.scheduleLocalNotification(self.tripStateNotification!)
        }
    }
    
    func sendNotificationAndTrophiesForBikeRide() {
        guard self.activityType == .cycling else {
            return
        }
        
        guard let lastLoc = self.route?.fetchLastLocation() else {
            self.sendTripCompletionNotificationLocally(secondsFromNow:0.0, silent: true)
            return
        }
        
        OpenWeatherMapKit.instance.currentWeather(forCoordiante: (latitude: lastLoc.latitude, longitude: lastLoc.longitude)) { forecast, error in
            DispatchQueue.main.async {
                if let forecast = forecast {
                    self.temperature = NSNumber(value: forecast.main.fahrenheit.currentTemp)
                    self.cloudiness = NSNumber(value: forecast.clouds?.cloudiness ?? 0)
                    self.windSpeed = NSNumber(value: forecast.wind.speed)
                    self.rainOneHourAccumulation = NSNumber(value: forecast.rain?.rain_1h ?? 0)
                    self.snowOneHourAccumulation = NSNumber(value: forecast.snow?.snow_1h ?? 0)
                    if let weatherDescription = forecast.weather.first {
                        self.climacon = weatherDescription.emoji
                    }
                    CoreDataManager.shared.saveContext()
                }
                
                self.generateTrophies()
                self.sendTripCompletionNotificationLocally(secondsFromNow:0.0, silent: true)
            }
        }
    }
    
    func sendTripCompletionNotificationLocally(secondsFromNow: TimeInterval, silent: Bool = false) {
        if self.endingPlacemarkName == nil {
            self.findPlacemarksWithHandler {
                if (self.isInProgress) {
                    // in case the trip was reopened while we were calculating things
                    return
                }
            
                self.scheduleTripCompletionNotificationLocally(secondsFromNow: secondsFromNow, silent: silent)
            }
        } else {
            self.scheduleTripCompletionNotificationLocally(secondsFromNow: secondsFromNow, silent: silent)
        }
    }
    
    private func scheduleTripCompletionNotificationLocally(secondsFromNow: TimeInterval, silent: Bool = false) {
        DDLogInfo("Scheduling notification…")
        
        guard self.activityType == .cycling else {
            // don't show a notification for anything but bike trips
            
            // it's possible an in progress notification was delivered if we originally thought the trip was cycling but then changed our minds,
            // so we need to call clearTripInProgressNotification
            self.clearTripInProgressNotification()
            return
        }
        
        var userInfo: [String: Any] = ["uuid" : self.uuid, "description" : self.displayStringWithTime(), "length" : self.length]
        
        var trophyDicts: [[String: Any]] = []
        for element in self.tripTrophies {
            if let trophy = element as? TripTrophy {
                var trophyDict: [String: Any] = [:]
                trophyDict["trophy_uuid"] = trophy.trophyUUID
                trophyDict["icon_url_string"] = trophy.iconURLString
                trophyDict["emoji"] = trophy.displayEmoji
                trophyDict["description"] = trophy.descriptionText
                trophyDicts.append(trophyDict)
            }
        }
        userInfo["trophies"] = trophyDicts
        
        if #available(iOS 10.0, *) {
            var backgroundTaskID: UIBackgroundTaskIdentifier = UIBackgroundTaskIdentifier.invalid
            backgroundTaskID = UIApplication.shared.beginBackgroundTask(expirationHandler: { () -> Void in
                DDLogInfo("Schedule trip notification background task expired!")
                UIApplication.shared.endBackgroundTask(backgroundTaskID)
                backgroundTaskID = UIBackgroundTaskIdentifier.invalid
            })
            
            let content = UNMutableNotificationContent()
            content.categoryIdentifier = "RIDE_COMPLETION_CATEGORY"
            content.sound = silent ? nil : UNNotificationSound(named: UNNotificationSoundName(rawValue: "bell.aiff"))
            content.body = self.notificationString()
            content.userInfo = userInfo
            
            let trigger: UNTimeIntervalNotificationTrigger? = (secondsFromNow <= 0) ? nil : UNTimeIntervalNotificationTrigger(timeInterval: secondsFromNow, repeats: false)
            let request = UNNotificationRequest(identifier: self.tripStateNotificationIdentifier,
                                                content: content,
                                                trigger: trigger)
            
            UNUserNotificationCenter.current().add(request) { (error) in
                DispatchQueue.main.async {
                    if (backgroundTaskID != UIBackgroundTaskIdentifier.invalid) {
                        DDLogInfo("Ending trip notification background task!")
                        UIApplication.shared.endBackgroundTask(backgroundTaskID)
                    }
                }
            }
        } else {
            // pre iOS 10 we cannot update notifications so we must cancel and reschedule them
            self.clearTripInProgressNotification()
            
            self.tripStateNotification = UILocalNotification()
            self.tripStateNotification?.alertBody = self.notificationString()
            self.tripStateNotification?.soundName = silent ? nil : "bell.aiff"
            self.tripStateNotification?.alertAction = "rate"
            self.tripStateNotification?.category = "RIDE_COMPLETION_CATEGORY"
            self.tripStateNotification?.userInfo = userInfo
            
            if secondsFromNow > 0 {
                self.tripStateNotification?.fireDate = Date().secondsFrom(Int(secondsFromNow))
                UIApplication.shared.scheduleLocalNotification(self.tripStateNotification!)
            } else {
                // 1 second delay to avoid it being cleared at the end of the run loop by cancelTripStateNotification
                self.tripStateNotification?.fireDate = Date().secondsFrom(1)
                UIApplication.shared.scheduleLocalNotification(self.tripStateNotification!)
            }
        }
    }
    
    var areaDescriptionString: String {
        get {
            var areaDescriptionString = ""

            if let startingPlacemarkName = self.startingPlacemarkName, let endingPlacemarkName = self.endingPlacemarkName {
                if (startingPlacemarkName == endingPlacemarkName) {
                    areaDescriptionString = String(format: "in %@", startingPlacemarkName)
                } else {
                    areaDescriptionString = String(format: "from %@ to %@", startingPlacemarkName, endingPlacemarkName)
                }
            } else if let startingPlacemarkName = self.startingPlacemarkName {
                areaDescriptionString = String(format: "from %@", startingPlacemarkName)
            } else if let endingPlacemarkName = self.endingPlacemarkName {
                areaDescriptionString = String(format: "to %@", endingPlacemarkName)
            }
            
            return areaDescriptionString
        }
    }
    
    func findPlacemarksWithHandler(handler: @escaping ()->Void) {
        guard let startLoc = startLocation, let endLoc = endLocation else {
            handler()
            return
        }
        let geocoder = CLGeocoder()
        geocoder.reverseGeocodeLocation(CLLocation(latitude: startLoc.latitude, longitude: startLoc.longitude), completionHandler: { (placemarks, error) -> Void in
            DispatchQueue.main.async {
                if let unwrappedPlacemarks = placemarks, unwrappedPlacemarks.count > 0 {
                    let startingPlacemark = unwrappedPlacemarks[0]
                    self.startingPlacemarkName = startingPlacemark.subLocality
                    
                    geocoder.reverseGeocodeLocation(CLLocation(latitude: endLoc.latitude, longitude: endLoc.longitude), completionHandler: { (placemarks, error) -> Void in
                        DispatchQueue.main.async {
                            if let unwrappedPlacemarks = placemarks, unwrappedPlacemarks.count > 0 {
                                let endingPlacemark = unwrappedPlacemarks[0]
                                self.endingPlacemarkName = endingPlacemark.subLocality
                                handler()
                                return
                            } else {
                                handler()
                            }
                        }
                    })
                    return
                } else {
                    geocoder.reverseGeocodeLocation(CLLocation(latitude: endLoc.latitude, longitude: endLoc.longitude), completionHandler: { (placemarks, error) -> Void in
                        DispatchQueue.main.async {
                            if let unwrappedPlacemarks = placemarks, unwrappedPlacemarks.count > 0 {
                                let endingPlacemark = unwrappedPlacemarks[0]
                                self.endingPlacemarkName = endingPlacemark.subLocality
                                handler()
                                return
                            } else {
                                handler()
                            }
                        }
                    })
                }
            }
        })
    }
    
    func notificationString()->String {
        var message = ""
        
        message = String(format: "%@ %@ %@%@.", self.climacon ?? "", self.activityType.emoji, self.length.distanceString(), (areaDescriptionString != "") ? (" " + areaDescriptionString) : "")
        
        if let trophies = self.tripTrophies.allObjects as? [TripTrophy] {
            if let trophy = trophies.first {
                    message += (" " + trophy.displayEmoji + " " + trophy.descriptionText)
            }
        }
        
        
        if self.tripTrophies.count > 1 {
            var countEmoji = ""
            switch self.tripTrophies.count {
                case 2:
                    countEmoji = "2️⃣"
                case 3:
                    countEmoji = "3️⃣"
                case 4:
                    countEmoji = "4️⃣"
                case 5:
                    countEmoji = "5️⃣"
                case 6:
                    countEmoji = "6️⃣"
                case 7:
                    countEmoji = "7️⃣"
                case 8:
                    countEmoji = "8️⃣"
                case 9:
                    countEmoji = "9️⃣"
                case 10:
                    countEmoji = "🔟"
                default:
                    countEmoji = String(self.tripTrophies.count)
            }
            
            message += (" ❎" + countEmoji + " combo!")
        }
        
        return message
    }
    
    func weatherString()->String {
        var tempString = ""
        if let temp = self.temperature {
            if #available(iOS 10.0, *) {
                // if we try to drop the units using the temperatureWithoutUnit unit option
                // then we also end up always in fahrenheit.
                // tracked by rdar://problem/32681781
                let measurement = Measurement(value: temp.doubleValue, unit: UnitTemperature.fahrenheit)
                let formatter = MeasurementFormatter()
                formatter.numberFormatter.maximumFractionDigits = 0
                formatter.unitStyle = .short
                tempString = formatter.string(from: measurement)
            } else {
                tempString = String(format: "%0.fºF", temp.doubleValue)
            }
        }
        return String(format: "%@%@", self.climacon ?? "", tempString)
    }
    
    func geoJsonRouteString()-> String? {
        var geojsonFeatures: Array<[String: Any]> = []
        if let simplifiedLocations: [Location] = self.route?.fetchOrGenerateSummaryLocations() {
            for location in simplifiedLocations {
                geojsonFeatures.append(location.geoJsonFeature())
            }
        }
        let geojsonFeatureCollection: [String: Any] = [
            "type": "FeatureCollection",
            "features": geojsonFeatures,
            ]
        do {
            let featureCollectionString = try JSONSerialization.data(withJSONObject: geojsonFeatureCollection, options: .prettyPrinted)
            return String(data: featureCollectionString, encoding: String.Encoding.utf8)!
        }
        catch {
            print("Failed to convert locations to  geojson")
        }
        return nil
    }
    
    func timeString()->String {
        let timeString = String(format: "%@", Date.colloquialTimeFormatter.string(from: self.startDate))
        
        return timeString
    }
    
    func displayString()->String {
        let areaDescriptionString = self.areaDescriptionString
        let description = String(format: "%@%@.", self.length.distanceString(), (areaDescriptionString != "") ? (" " + areaDescriptionString) : "")
        
        return description
    }
    
    func displayStringWithTime()->String {
        let areaDescriptionString = self.areaDescriptionString
        let description = String(format: "%@%@", self.timeString(), (areaDescriptionString != "") ? (" " + areaDescriptionString) : "")
        
        return description
    }
    
    func fullDisplayString()->String {
        let areaDescriptionString = self.areaDescriptionString
        var description = String(format: "%@ %@%@.", self.climacon ?? "", self.length.distanceString(), (areaDescriptionString != "") ? (" " + areaDescriptionString) : "")
        
        for trophy in self.tripTrophies.allObjects as! [TripTrophy] {
            description += ("\n\n" + trophy.displayEmoji + " " + trophy.descriptionText)
        }
        
        return description
    }
    
    func shareString()->String {
        var message = ""
        
        if let startingPlacemarkName = self.startingPlacemarkName, let endingPlacemarkName = self.endingPlacemarkName {
            if (self.startingPlacemarkName == self.endingPlacemarkName) {
                message = String(format: "%@ %@ Rode %@ in %@ with @RideReportApp!", self.climacon ?? "", self.activityType.emoji, self.length.distanceString(), startingPlacemarkName)
            } else {
                message = String(format: "%@ %@ Rode %@ from %@ to %@ with @RideReportApp!", self.climacon ?? "", self.activityType.emoji, self.length.distanceString(), startingPlacemarkName, endingPlacemarkName)
            }
        } else if let startingPlacemarkName = self.startingPlacemarkName {
            message = String(format: "%@ %@ Rode %@ from %@ with @RideReportApp!", self.climacon ?? "", self.activityType.emoji, self.length.distanceString(), startingPlacemarkName)
        } else if let endingPlacemarkName = self.endingPlacemarkName {
            message = String(format: "%@ %@ Rode %@ to %@ with @RideReportApp!", self.climacon ?? "", self.activityType.emoji, self.length.distanceString(), endingPlacemarkName)
        } else {
            message = String(format: "%@ %@ Rode %@ with @RideReportApp!", self.climacon ?? "", self.activityType.emoji, self.length.distanceString())
        }
        
        
        return message
    }
    
    var isFirstBikeTripOfDay: Bool {
        if let tripsOfDay = Trip.bikeTripsOfDay(day: self.startDate) {
            return tripsOfDay.first == self
        }
        
        return false
    }
}
