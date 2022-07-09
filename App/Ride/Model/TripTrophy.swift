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

public class  TripTrophy : NSManagedObject {
    var trophyType : TrophyType {
        get {
            return TrophyType(rawValue: self.trophyTypeInteger) ?? TrophyType.unknown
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
        var predicates = [NSPredicate(format: "trophyTypeInteger == %i", trophyDefinition.type.rawValue)]
        var trophyProgress = TrophyProgress()
        let latestTrip = Trip.mostRecentBikeTrip()

        
        switch trophyDefinition.type {
            case .count:
                trophyProgress.body = trophyDefinition.formatString
                trophyProgress.progress = Double(latestTrip?.countOfBikeTrip() ?? 0) / Double(trophyDefinition.exactValue ?? Int.max)
            case .countRecurring:
                guard let recurringValue = trophyDefinition.recurringValue else {
                    return trophyProgress
                }
                trophyProgress.body = String(format: "%i rides", recurringValue)
                trophyProgress.progress = Double(latestTrip?.countOfBikeTrip() ?? 0) / Double(trophyDefinition.recurringValue ?? Int.max)
            case .streak:
                guard let minValue = trophyDefinition.minValue else {
                    return trophyProgress
                }
                trophyProgress.body = String(format: trophyDefinition.formatString, minValue)
                trophyProgress.progress = Double(TripTrophy.longestStreak()?.trophyValue ?? 0) / Double(trophyDefinition.minValue ?? Int.max)
                // for a ride streak, only count the first time in a given streak that they reached the threshold!
                predicates.append(NSPredicate(format: "trophyValue == %i", minValue))
            case .impressiveDistance:
                let distanceOfTrips = latestTrip?.distanceOfTripsUpToTrip() ?? 0
                trophyProgress.progress = Double(distanceOfTrips) / Double(trophyDefinition.recurringValue ?? Int.max)
                trophyProgress.body = trophyDefinition.formatString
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
        
        var nextUp: TrophyDefinition?
        var nextUpCount: Int = Int.max
        
        var encouragements: [TrophyDefinition] = []
        let currentStreak = TripTrophy.streakOfDay(day: Date())
        let latestTrip = Trip.mostRecentBikeTrip()
        let bikeTripCount = latestTrip?.countOfBikeTrip()
 
        for category in trophyDex.trophyCategories {
            for definition in category.trophyDefinitions {
                if definition.trophyProgress.count == 0 {
                    switch definition.type {
                    case .count:
                        if nextUp == nil || (definition.exactValue ?? 0) < nextUpCount {
                            if let exactValue = definition.exactValue, let bikeTripCount = bikeTripCount, Int(Double(bikeTripCount) * 1.25) >= exactValue {
                                // if they are within 25% of the next count trophy
                                nextUp = definition
                                nextUpCount = exactValue
                            }
                        }
                    case .streak:
                        if nextUp == nil || (definition.minValue ?? 0) < nextUpCount {
                            if let currentStreak = currentStreak, let minValue = definition.minValue, let trophyValue = currentStreak.trophyValue, Int(trophyValue.doubleValue * 1.25) >= minValue {
                                // if they are on a streak and within 25% of the next one
                                nextUp = definition
                                nextUpCount = minValue
                            }
                        }
                    case .countRecurring:
                        if nextUp == nil || (definition.recurringValue ?? 0) < nextUpCount {
                            if let recurringValue = definition.recurringValue, let bikeTripCount = bikeTripCount, Int(Double(bikeTripCount) * 1.25) >= recurringValue {
                                // if they are within 25% of the next recurring count trophy
                                nextUp = definition
                                nextUpCount = recurringValue
                            }
                        }
                    case .impressiveDistance:
                        if nextUp == nil || (definition.recurringValue ?? 0) < nextUpCount {
                            // always show one of these so we aways have at least one Encouragement
                            nextUp = definition
                            nextUpCount = definition.recurringValue ?? Int.max
                        }
                    default:
                        break
                    }
                }
            }
            if let nextUp = nextUp {
                encouragements.append(nextUp)
            }
            nextUp = nil
            nextUpCount = Int.max
        }
        
        return encouragements
    }
    
    class func longestStreak()-> TripTrophy? {
        let context = CoreDataManager.shared.currentManagedObjectContext()
        let fetchedRequest = NSFetchRequest<TripTrophy>(entityName: "TripTrophy")
        fetchedRequest.predicate = NSPredicate(format: "trophyTypeInteger == %i", TrophyType.streak.rawValue)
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
        fetchedRequest.predicate = NSPredicate(format: "trophyTypeInteger == %i AND trip.startDate > %@", TrophyType.streak.rawValue, Date().beginingOfDay() as CVarArg)
        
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
}
