//
//  Profile.swift
//  Ride Report
//
//  Created by William Henderson on 4/30/15.
//  Copyright (c) 2015 Knock Softwae, Inc. All rights reserved.
//

import Foundation
import CoreData
import CoreLocation
import HealthKit
import CocoaLumberjack

public class Profile: NSManagedObject {
    
    public var weightKilograms: Double? {
        get {
            willAccessValue(forKey: "weightKilograms")
            defer { didAccessValue(forKey: "weightKilograms") }
            return (self.primitiveValue(forKey: "weightKilograms") as? NSNumber)?.doubleValue
        }
        set {
            willChangeValue(forKey: "weightKilograms")
            defer { didChangeValue(forKey: "weightKilograms") }
            self.setPrimitiveValue(newValue.map({NSNumber(value: $0)}), forKey: "weightKilograms")
        }
    }
    
    public var gender: HKBiologicalSex {
        get {
            willAccessValue(forKey: "gender")
            defer { didAccessValue(forKey: "gender") }
            guard let genderRawValue = self.primitiveValue(forKey: "gender") as? Int else {
                return HKBiologicalSex.notSet
            }
            return HKBiologicalSex(rawValue: genderRawValue) ?? HKBiologicalSex.notSet
        }
        set {
            willChangeValue(forKey: "gender")
            defer { didChangeValue(forKey: "gender") }
            self.setPrimitiveValue(newValue.rawValue, forKey: "gender")
        }
    }
    
    public var userId: UUID {
        get {
            willAccessValue(forKey: "userId")
            defer { didAccessValue(forKey: "userId") }
            guard let userId = self.primitiveValue(forKey: "userId") as? UUID else {
                let uid = UUID()
                self.setPrimitiveValue(uid, forKey: "userId")
                return uid
            }
            return userId
        }
    }
    
    public var currentStreakJewel: String {
        guard let streakLength = self.longestStreakLength else {
            return ""
        }
                
        return self.jewelForLength(length: streakLength.intValue)
    }
    
    private func jewelForLength(length: Int)->String {
         if length >= 100 {
             return "🏆"
         } else if length >= 50 {
             return "🏅"
         } else if length >= 25 {
             return "🚀"
         } else if length >= 14 {
             return "🔥"
         } else if length >= 10 {
             return "💙"
         } else if length >= 7 {
             return "💚"
         } else if length >= 5 {
             return "💛"
         } else if length >= 3 {
             return "💜"
         } else {
             return "❤️"
         }
     }

    struct Static {
        static var onceToken : Int = 0
        static var profile : Profile!
    }

    class func resetPagitionState() {
        if let _ = Static.profile {
            CoreDataManager.shared.saveContext()
        }
    }
    
    class func resetProfile() {
        Static.profile = nil
    }

    
    func updateCurrentRideStreakLength() {
            if (self.longestStreakStartDate == nil || self.longestStreakLength == nil) {
                var longestStreakFoundYetLength = 0
                var longestStreakFoundYetStartDate = Date()
                
                var thisStreakLength = 0
                var thisStreakStartDate = Date()
                for trip in Trip.allBikeTrips() {
                    let tripDate = (trip as! Trip).endDate
                    if (tripDate.isEqualToDay(thisStreakStartDate)) {
                        thisStreakStartDate = thisStreakStartDate.daysFrom(-1)
                        thisStreakLength += 1
                    } else if (tripDate.compare(thisStreakStartDate) == ComparisonResult.orderedDescending) {
                        // if the tripDate is after the thisStreakStartDate, keep going
                    } else {
                        // there was no trip on thisStreakStartDate. thisStreak is over,
                        // so update longestStreak and then go back to the prior day
                        // to keep looking for a longer streak
                        if (thisStreakLength > longestStreakFoundYetLength) {
                            longestStreakFoundYetLength = thisStreakLength
                            longestStreakFoundYetStartDate = thisStreakStartDate
                        }
                        
                        thisStreakLength = 0
                        thisStreakStartDate = thisStreakStartDate.daysFrom(-1)
                    }
                }
                
                self.longestStreakLength = NSNumber(value: longestStreakFoundYetLength)
                self.longestStreakStartDate = longestStreakFoundYetStartDate
                
                CoreDataManager.shared.saveContext()
            }
        
        guard let currentStreakLength = self.currentStreakLength, let currentStreakDate = self.currentStreakStartDate else {
                    // if it isn't currently set, calculate the current streak. this should only happen
                    // if the user is upgrading from a version that didnt store it
                    var count = 0
                    var currentDate = Date()
                    for trip in Trip.allBikeTrips() {
                        let tripDate = (trip as! Trip).endDate
                        if (tripDate.isEqualToDay(currentDate)) {
                            currentDate = currentDate.daysFrom(-1)
                            count += 1
                        } else if (tripDate.compare(currentDate) == ComparisonResult.orderedDescending) {
                            // if the tripDate is after the currentDate, keep going
                        } else if (currentDate.isEqualToDay(Date())) {
                            // if the trip wasn't today but there was a trip yesterday,
                            // they could still take a trip today so the streak is still valid
                            // even though today doesn't count
                            if (tripDate.isEqualToDay(currentDate.daysFrom(-1))) {
                                // we have a ride yesterday, skip to the day before
                                currentDate = currentDate.daysFrom(-2)
                                count += 1
                            }
                        } else {
                            break
                        }
                    }
            self.currentStreakLength = NSNumber(value: count)
                    self.currentStreakStartDate = currentDate
                    
            if (self.longestStreakLength == nil || count > self.longestStreakLength!.intValue) {
                        // if this is our new longest streak, update it
                        self.longestStreakLength = self.currentStreakLength
                        self.longestStreakStartDate = self.currentStreakStartDate
                    }
                    
                    CoreDataManager.shared.saveContext()
                    return
                }
        if (currentStreakDate.daysFrom(currentStreakLength.intValue).isToday()) {
                    // if the streak counts up to today, the count is current
        } else if (currentStreakDate.daysFrom(currentStreakLength.intValue + 1).isToday()) {
                    // if the streak counts up to yesterday, see if we have a ride today
                    if (Trip.bikeTripsToday() != nil) {
                        self.currentStreakLength = NSNumber(value: Int32(currentStreakLength.intValue + 1))
                    }
                } else {
                    if (Trip.bikeTripsToday() != nil) {
                        // the last streak expired but it is time to start a new one
                        self.currentStreakLength = NSNumber(value: Int32(currentStreakLength.intValue + 1))
                        self.currentStreakStartDate = Date()
                    } else {
                        // no streak
                        self.currentStreakLength = NSNumber(value: 0)
                    }
                }
                
        if (self.longestStreakLength == nil || currentStreakLength.intValue > self.longestStreakLength!.intValue) {
                    // if this is our new longest streak, update it
                    self.longestStreakLength = self.currentStreakLength
                    self.longestStreakStartDate = self.currentStreakStartDate
                }
                
                CoreDataManager.shared.saveContext()
    }
    
    
    private var featureFlagObservation: NSKeyValueObservation?
    
    class func profile() -> Profile {
        if (Static.profile == nil) {
            let context = CoreDataManager.shared.currentManagedObjectContext()
            let fetchedRequest = NSFetchRequest<NSFetchRequestResult>(entityName: "Profile")
            fetchedRequest.fetchLimit = 1
            
            let results: [AnyObject]?
            do {
                results = try context.fetch(fetchedRequest)
            } catch let error {
                DDLogWarn(String(format: "Error finding profile: %@", error as NSError))
                results = nil
            }
            
            if let results = results, let profileResult = results.first as? Profile {
                Static.profile = profileResult

                
            } else {
                let context = CoreDataManager.shared.currentManagedObjectContext()
                Static.profile = Profile(entity: NSEntityDescription.entity(forEntityName: "Profile", in: context)!, insertInto:context)
                CoreDataManager.shared.saveContext()
            }
        }
        
        return Static.profile
    }
    
}
