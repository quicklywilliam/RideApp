//
//  Trip+TrophyHelpers.swift
//  Ride
//
//  Created by William Henderson on 7/8/22.
//  Copyright © 2022 Knock Softwae, Inc. All rights reserved.
//

import Foundation
import CoreData
import CocoaLumberjack
import RouteRecorder

extension Trip {
    func generateTrophies() {
        guard self.activityType == ActivityType.cycling else {
            // You don't get shit for not biking
            return
        }
        
        guard let trophyDex = Trophydex.trophyDex else {
            // no trophy dex, no trophies
            return
        }
        
        // Delete Existing Trophies
        for trophy in self.tripTrophies.allObjects as! [TripTrophy] {
            self.managedObjectContext?.delete(trophy)
        }
        
        let count = self.countOfBikeTrip()

        var streakLength: Int? = nil
        if self.isFirstBikeTripOfDay { // only trophy one streak trophy per day
            // avoid calculating this if we dont need to, it's expensive
            streakLength = self.streakLength()
        }
        let distanceOfTrips = distanceOfTripsUpToTrip()
        
        for category in trophyDex.trophyCategories {
            for definition in category.trophyDefinitions {
                switch definition.type {
                case .rideCount:
                    if let exactValue = definition.exactValue, count == exactValue {
                        self.generateTrophy(emoji: definition.emoji, description: definition.formatString, type: definition.type, value: count)
                    }
                case .rideCountRecurring:
                    if let recurringValue = definition.recurringValue, count % recurringValue == 0 {
                        self.generateTrophy(emoji: definition.emoji, description: String(format: definition.formatString, count), type: definition.type, value: count)
                    }
                case .rideStreak:
                    if let minValue = definition.minValue,
                        let streakLength = streakLength, streakLength >= minValue {
                        if let maxValue = definition.maxValue, streakLength > maxValue { // max is optional
                            break
                        }
                        self.generateTrophy(emoji: definition.emoji, description: String(format: definition.formatString, streakLength), type: definition.type, value: streakLength)
                    }
                case .aggregateDistance:
                    if let recurringValue = definition.recurringValue, distanceOfTrips > Float(recurringValue) && // if the trip is long enough
                        floor(distanceOfTrips/Float(recurringValue)) - floor((distanceOfTrips - self.length)/Float(recurringValue)) == 1 // and if the trip is the one that took us over the limit
                    {
                        self.generateTrophy(emoji: definition.emoji, description: definition.formatString, type: definition.type, value: Int(floor(distanceOfTrips/Float(recurringValue))))
                    }
                default:
                    break
                }
            }
        }
        
        
        CoreDataManager.shared.saveContext()
    }
    
    @discardableResult private func generateTrophy(emoji: String, description: String, type: TrophyType, value: Int? = nil)->TripTrophy {
        let context = CoreDataManager.shared.currentManagedObjectContext()
        
        let trophy = TripTrophy.init(entity: NSEntityDescription.entity(forEntityName: "TripTrophy", in: context)!, insertInto: context)
        trophy.emoji = emoji
        trophy.descriptionText = description
        trophy.trophyType = type
        trophy.trip = self
        if let value = value {
            trophy.trophyValue = NSNumber(integerLiteral: value)
        }
        
        
        return trophy
    }
    
    func distanceOfTripsUpToTrip() -> Float {
        let context = CoreDataManager.shared.currentManagedObjectContext()
        let fetchedRequest = NSFetchRequest<NSFetchRequestResult>(entityName: "Trip")
        fetchedRequest.predicate = NSPredicate(format: "activityTypeInteger == %i AND startDate <= %@", ActivityType.cycling.rawValue, self.startDate as CVarArg)
        fetchedRequest.sortDescriptors = [NSSortDescriptor(key: "startDate", ascending: true)]
        fetchedRequest.resultType = .dictionaryResultType
        
        let expressionDescription = NSExpressionDescription()
        expressionDescription.name = "sumOfLengths"
        expressionDescription.expression = NSExpression(forKeyPath: "@sum.length")
        expressionDescription.expressionResultType = .floatAttributeType
        
        fetchedRequest.propertiesToFetch = [expressionDescription]
        
        let results: [AnyObject]?
        do {
            results = try context.fetch(fetchedRequest)
        } catch let error {
            DDLogWarn(String(format: "Error executing fetch request: %@", error as NSError))
            results = nil
        }
        if let results = results, let first = results.first as? Dictionary<String, Any>, let sumOfLengths = first["sumOfLengths"] as? NSNumber {
            return sumOfLengths.floatValue
        }
        
        return 0
    }
    
    func countOfBikeTrip() -> Int {
        let context = CoreDataManager.shared.currentManagedObjectContext()
        let fetchedRequest = NSFetchRequest<Trip>(entityName: "Trip")
        fetchedRequest.predicate = NSPredicate(format: "activityTypeInteger == %i AND startDate <= %@", ActivityType.cycling.rawValue, self.startDate as CVarArg)
        fetchedRequest.sortDescriptors = [NSSortDescriptor(key: "startDate", ascending: true)]
        
        if let count = try? context.count(for: fetchedRequest) {
            return count
        }
        
        return 0
    }
    
    func priorDaysBikeTrip() -> Trip? {
        let priorDay = self.startDate.daysFrom(-1)
        
        let context = CoreDataManager.shared.currentManagedObjectContext()
        let fetchedRequest = NSFetchRequest<Trip>(entityName: "Trip")
        fetchedRequest.predicate = NSPredicate(format: "activityTypeInteger == %i AND startDate => %@ AND startDate <= %@", ActivityType.cycling.rawValue, priorDay.beginingOfDay() as CVarArg, priorDay.endOfDay() as CVarArg)
        fetchedRequest.fetchLimit = 1
        fetchedRequest.sortDescriptors = [NSSortDescriptor(key: "startDate", ascending: true)]
        
        let results: [Trip]?
        do {
            results = try context.fetch(fetchedRequest)
        } catch let error {
            DDLogWarn(String(format: "Error executing fetch request: %@", error as NSError))
            results = nil
        }
        if (results == nil) {
            return nil
        }
        
        return results!.first
    }
    
    func streakLength() -> Int {
        var currentTrip = self
        var streakLength = 1
        
        while let priorTrip = currentTrip.priorDaysBikeTrip() {
            streakLength += 1
            currentTrip = priorTrip
        }
        
        return streakLength
    }
}
