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
        
        let rideCount = self.countOfBikeTrip()

        var streakLength: Int? = nil
        if self.isFirstBikeTripOfDay { // only trophy one streak trophy per day
            // avoid calculating this if we dont need to, it's expensive
            streakLength = self.streakLength()
        }
        let distanceOfTrips = Int(distanceOfTripsUpToTrip())
        
        for category in trophyDex.trophyCategories {
            for definition in category.trophyDefinitions {
            calculationSwitch: switch definition.calculationType {
                case .singleRideConditions:
                    if let conditions = definition.conditions {
                        for condition in conditions {
                            if !evaluateCondition(condition) { break calculationSwitch }
                        }
                        
                        self.generateTrophy(emoji: definition.emoji, description: definition.displayString(forCount: 0), calculationType: definition.calculationType, value: nil)
                    }
                case .totalRideCount:
                    if let range = definition.range, range.evaluate(rideCount) {
                        self.generateTrophy(emoji: definition.emoji, description: definition.displayString(forCount: rideCount), calculationType: definition.calculationType, value: rideCount)
                    }
                case .rideStreak:
                    if let range = definition.range, let streakLength = streakLength, range.evaluate(streakLength) {
                        self.generateTrophy(emoji: definition.emoji, description: definition.displayString(forCount: streakLength), calculationType: definition.calculationType, value: streakLength)
                    }
                case .totalRideDistance:
                    if let range = definition.range, range.evaluate(distanceOfTrips, valueLength: Int(self.length)) {
                        self.generateTrophy(emoji: definition.emoji, description: definition.displayString(forCount: distanceOfTrips), calculationType: definition.calculationType, value: distanceOfTrips)
                    }
                default:
                    break
                }
            }
        }
        
        
        CoreDataManager.shared.saveContext()
    }
    
    func evaluateCondition(_ trophyCondition: TrophyCondition)->Bool {
        var evaluationValue = 0
        
        switch trophyCondition.conditionType {
        case .temperature:
            guard let temp = self.temperature else {
                return false
            }
            evaluationValue = temp.intValue.celsius
        case .windSpeed:
            guard let windSpeed = self.windSpeed else {
                return false
            }
            evaluationValue = windSpeed.intValue
        case .cloudiness:
            guard let cloudiness = self.cloudiness else {
                return false
            }
            evaluationValue = cloudiness.intValue
        case .rainVolume:
            guard let rainValue = self.rainOneHourAccumulation else {
                return false
            }
            evaluationValue = rainValue.intValue
        case .snowVolume:
            guard let snowValue = self.snowOneHourAccumulation else {
                return false
            }
            evaluationValue = snowValue.intValue
        default:
            return false
        }
        
        return trophyCondition.range.evaluate(evaluationValue)
    }
    
    @discardableResult private func generateTrophy(emoji: String, description: String, calculationType: TrophyCalculationType, value: Int? = nil)->TripTrophy {
        let context = CoreDataManager.shared.currentManagedObjectContext()
        
        let trophy = TripTrophy.init(entity: NSEntityDescription.entity(forEntityName: "TripTrophy", in: context)!, insertInto: context)
        trophy.emoji = emoji
        trophy.descriptionText = description
        trophy.calculationType = calculationType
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
