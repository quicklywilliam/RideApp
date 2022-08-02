//
//  TripTrophy.swift
//  Ride
//
//  Created by William Henderson on 6/6/16.
//  Copyright © 2016 Knock Softwae, Inc. All rights reserved.
//

import Foundation
import CoreData
import SwiftyJSON
import CoreLocation
import CocoaLumberjack
import RouteRecorder

public class  TripTrophy : NSManagedObject {
    var calculationType : TrophyCalculationType {
        get {
            return TrophyCalculationType(rawValue: self.trophyTypeInteger) ?? TrophyCalculationType.singleRideConditions
        }
        set {
            self.trophyTypeInteger = newValue.rawValue
        }
    }
    
    var earnedAtCoordinate: CLLocationCoordinate2D? {
        get {
            guard earnedAtLatitude != -1 && earnedAtLongitude != -1 else {
                return nil
            }
            
            return CLLocationCoordinate2D(latitude: earnedAtLatitude, longitude: earnedAtLongitude)
        }
        
        set {
            guard let coord = newValue else {
                self.earnedAtLatitude = -1
                self.earnedAtLongitude = -1
                return
            }
            
            self.earnedAtLatitude = coord.latitude
            self.earnedAtLongitude = coord.longitude
        }
    }
    
    private static var stupidHackDelimterString = "%%%"
    var displayEmoji: String {
        let components = self.emoji.components(separatedBy: TripTrophy.stupidHackDelimterString)
        if components.count != 1 {
            return "💵"
        }
        
        if self.emoji == "" || self.emoji.containsUnsupportEmoji {
            // support for older versions of iOS without a given emoji
            return "🏆"
        }
        
        return self.emoji.preferredSkinTonedEmoji
    }
    
    convenience init(trip: Trip, emoji: String, descriptionText: String) {
        let context = CoreDataManager.shared.currentManagedObjectContext()
        self.init(entity: NSEntityDescription.entity(forEntityName: "TripTrophy", in: context)!, insertInto: context)
        self.emoji = emoji
        self.descriptionText = descriptionText
        
        self.trip = trip
    }
    
    class func trophyProgressForTrophyDefiniton(trophyDefinition: TrophyDefinition)-> TrophyProgress {
        let context = CoreDataManager.shared.currentManagedObjectContext()
        let fetchedRequest = NSFetchRequest<TripTrophy>(entityName: "TripTrophy")
        var predicates = [NSPredicate(format: "trophyTypeInteger == %i", trophyDefinition.calculationType.rawValue)]
        var trophyProgress = TrophyProgress()
        let latestTrip = Trip.mostRecentBikeTrip()

        
        switch trophyDefinition.calculationType {
            case .totalRideCount:
                if let range = trophyDefinition.range, let count = latestTrip?.countOfBikeTrip(), let progress = range.progress(count) {
                    trophyProgress.progress = progress
                }
            case .rideStreak:
                if let minValue = trophyDefinition.range?.minValue {
                    // for a ride streak, only count the first time in a given streak that they reached the threshold!
                    predicates.append(NSPredicate(format: "trophyValue == %i", minValue))
                    if let range = trophyDefinition.range, let longestStreak = TripTrophy.longestStreak()?.trophyValue, let progress = range.progress(Int(longestStreak)) {
                        trophyProgress.progress = progress
                    }
                } else {
                    // somethng isnt right
                    return trophyProgress
                }
            case .totalRideDistance:
                if let range = trophyDefinition.range, let distanceOfTrips = latestTrip?.distanceOfTripsUpToTrip(), let progress = range.progress(Int(distanceOfTrips)) {
                    trophyProgress.progress = progress
                }
            case .singleRideConditions:
                break // single ride trophies do not show progress
            default:
                return trophyProgress
        }
   
        predicates.append(NSPredicate(format: "emoji == %@", trophyDefinition.emoji))

        fetchedRequest.predicate = NSCompoundPredicate(type: NSCompoundPredicate.LogicalType.and, subpredicates: predicates)
        
        if let count = try? context.count(for: fetchedRequest) {
            trophyProgress.count = count
        }
        
        let results: [TripTrophy]?
        fetchedRequest.fetchLimit = 1
        fetchedRequest.sortDescriptors = [NSSortDescriptor(key: "trip.startDate", ascending: false)]

        do {
            results = try context.fetch(fetchedRequest)
            if results!.count > 0 {
                trophyProgress.lastEarned = results!.first?.trip.startDate
            }
        } catch let error {
            DDLogWarn(String(format: "Error executing fetch request: %@", error as NSError))
        }
        
        return trophyProgress
    }
    
    class func generateEncouragedTrophies()-> [TrophyDefinition] {
        guard let trophyDex = Trophydex.trophyDex else {
            return []
        }
                
        var encouragements: [TrophyDefinition] = []
 
        for category in trophyDex.trophyCategories {
        categoryLoop: for definition in category.trophyDefinitions {
                if definition.encouragementName == nil || definition.encouragementInstructions == nil {
                    // don't encourage secret trophies
                    continue categoryLoop
                }
                
                if definition.trophyProgress.count == 0 {
                    switch definition.calculationType {
                    case .totalRideCount:
                        if definition.trophyProgress.progress >= 0.75 {
                            // if they are over 7% of the way to the next count trophy
                            encouragements.append(definition)
                        } else if let exactValue = definition.range?.exactValue, exactValue == 1 {
                            // special case for bobble chick!
                            encouragements.append(definition)
                        }
                        break categoryLoop
                    case .rideStreak:
                        if let currentStreak = TripTrophy.streakOfDay(day: Date()), let minValue = definition.range?.minValue, let trophyValue = currentStreak.trophyValue, Int(trophyValue.doubleValue * 1.25) >= minValue {
                            // if they are on a streak and within 25% of the next one
                            encouragements.append(definition)
                        }
                        break categoryLoop
                    case .totalRideDistance:
                        // always show one of these so we aways have at least one Encouragement
                        encouragements.append(definition)
                        break categoryLoop
                    case .singleRideConditions:
                        for condition in definition.conditions {
                            switch condition.conditionType {
                            case .destination:
                                if let loc = condition.range.location, let currentLocation = RouteRecorder.shared.routeManager.currentLocation {
                                    let circle = CLCircularRegion(center: loc, radius: 1600, identifier: "circle")
                                    
                                    // if they are not reasonably nearby
                                    if !circle.contains(currentLocation.coordinate) {
                                        continue categoryLoop
                                    }
                                } else {
                                    break categoryLoop
                                }
                            case .startDate, .endDate:
                                if let fromDate = condition.range.fromDate, let toDate = condition.range.toDate {
                                    let now = Date()
                                    
                                    // if the trophy doesn't start within 2 hours or it has already passed
                                    if now.hoursFrom(2) <= fromDate || now >= toDate {
                                        break categoryLoop
                                    }
                                } else {
                                    break categoryLoop
                                }
                            default:
                                // if we hit any other condition, break
                                break categoryLoop
                            }
                        }
                        // if we make it through, append!
                        encouragements.append(definition)
                    default:
                        break
                    }
                }
            }
        }
        
        return encouragements
    }
    
    class func longestStreak()-> TripTrophy? {
        let context = CoreDataManager.shared.currentManagedObjectContext()
        let fetchedRequest = NSFetchRequest<TripTrophy>(entityName: "TripTrophy")
        fetchedRequest.predicate = NSPredicate(format: "trophyTypeInteger == %i", TrophyCalculationType.rideStreak.rawValue)
        fetchedRequest.sortDescriptors = [NSSortDescriptor(key: "trophyValue", ascending: false)]
        fetchedRequest.fetchLimit = 1

        let results: [TripTrophy]?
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
    
    class func streakOfDay(day: Date) -> TripTrophy? {
        let context = CoreDataManager.shared.currentManagedObjectContext()
        let fetchedRequest = NSFetchRequest<TripTrophy>(entityName: "TripTrophy")
        fetchedRequest.predicate = NSPredicate(format: "trophyTypeInteger == %i AND trip.startDate > %@", TrophyCalculationType.rideStreak.rawValue, day.beginingOfDay() as CVarArg)
        
        let results: [TripTrophy]?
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
    
    class func tripTrophyCountsGroupedByAttribute(_ attribute: String, additionalAttributes: [String]? = nil) -> [[String: AnyObject]] {
        let context = CoreDataManager.shared.currentManagedObjectContext()
        let  countExpression = NSExpressionDescription()
        countExpression.name = "count"
        countExpression.expression = NSExpression(forFunction: "count:", arguments: [NSExpression(forKeyPath: attribute)])
        countExpression.expressionResultType = NSAttributeType.integer32AttributeType
        let entityDescription = NSEntityDescription.entity(forEntityName: "TripTrophy", in: CoreDataManager.shared.managedObjectContext!)!
        
        guard let attributeDescription = entityDescription.attributesByName[attribute] else {
            return []
        }
        
        let fetchedRequest = NSFetchRequest<NSFetchRequestResult>(entityName: "TripTrophy")
        fetchedRequest.sortDescriptors = [NSSortDescriptor(key: "trip.startDate", ascending: true)]
        var propertiesToFetch = [attributeDescription, countExpression]
        var propertiesToGroupBy = [attributeDescription]
        if let otherAttributes = additionalAttributes {
            for otherAttribute in otherAttributes {
                if let attributeDesc = entityDescription.attributesByName[otherAttribute] {
                    propertiesToFetch.append(attributeDesc)
                    propertiesToGroupBy.append(attributeDesc)
                }
            }
        }
        
        fetchedRequest.propertiesToFetch = propertiesToFetch
        fetchedRequest.propertiesToGroupBy = propertiesToGroupBy
        fetchedRequest.resultType = NSFetchRequestResultType.dictionaryResultType
        
        var error : NSError?
        let results: [AnyObject]?
        
        do {
            results = try context.fetch(fetchedRequest)  
        } catch let error1 as NSError {
            error = error1
            results = nil
        }
        if (results == nil || error != nil) {
            return []
        }
        
        let dictResults = results as! [[String: AnyObject]]
        
        if (dictResults.count == 1 && (dictResults[0]["count"]! as? NSNumber)?.int32Value == 0) {
            return []
        }
        
        return dictResults
    }
    
    class func trophyCount() -> Int {
        let context = CoreDataManager.shared.currentManagedObjectContext()
        let fetchedRequest = NSFetchRequest<Trip>(entityName: "TripTrophy")
        
        if let count = try? context.count(for: fetchedRequest) {
            return count
        }
        
        return 0
    }
}
