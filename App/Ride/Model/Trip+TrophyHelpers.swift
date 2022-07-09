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
        
        // Delete Existing Trophies
        for trophy in self.tripTrophies.allObjects as! [TripTrophy] {
            self.managedObjectContext?.delete(trophy)
        }
        
        let count = self.countOfBikeTrip()
        
        //  Simple count-based Trophies
        if (count == 1) {
            self.generateTrophy(emoji: "🐣", description: "Your first ride!", type: .count, value: count)
        } else if (count == 5) {
            self.generateTrophy(emoji: "🖐", description: "Five rides!", type: .count, value: count)
        } else if (count == 23) {
            self.generateTrophy(emoji: "🤪", description: "Your 23rd ride! Here's a trophy, randomly.", type: .count, value: count)
        }
        
        //  Recurring count-based Trophies (priority goes from largest and most impressive to least)
        if (count % 1000 == 0) {
            self.generateTrophy(emoji: "🙌", description: String(format: "Holy moly, that's your %ith ride!", count), type: .count, value: count)
        } else if (count % 100 == 0) {
            self.generateTrophy(emoji: "💯", description: String(format: "Whoa, your %ith ride!", count), type: .count, value: count)
        } else if (count % 10 == 0 && count <= 200) {
            self.generateTrophy(emoji: "🎉", description: String(format: "Your %ith ride!", count), type: .count, value: count)
        }
        
//        Ride Streaks
        
        if self.isFirstBikeTripOfDay { // only trophy one streak trophy per day
            let streakLength = self.streakLength()
            
            if streakLength > 1 {
                var emoji = ""
                // Priority goes from largest and most impressive to least
                if streakLength >= 100 {
                    emoji = "🏆"
                } else if streakLength >= 50 {
                    emoji = "🏅"
                } else if streakLength >= 25 {
                    emoji = "🚀"
                } else if streakLength >= 14 {
                    emoji = "🔥"
                } else if streakLength >= 10 {
                    emoji = "💙"
                } else if streakLength >= 7 {
                    emoji = "💚"
                } else if streakLength >= 5 {
                    emoji = "💛"
                } else if streakLength >= 3 {
                    emoji = "💜"
                } else {
                    emoji = "❤️"
                }
                
                self.generateTrophy(emoji: emoji, description: String(format: "%i day ride streak!", streakLength), type: .streak, value: streakLength)
            }
        }
        
        // Impressive Distances
        
        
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
