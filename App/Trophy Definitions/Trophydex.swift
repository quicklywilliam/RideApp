//
//  Trophydex.swift
//  Ride
//
//  Created by William Henderson on 7/8/22.
//  Copyright © 2022 Knock Softwae, Inc. All rights reserved.
//

import Foundation
import SwiftyJSON
import RouteRecorder

struct Trophydex: Encodable {
    static var trophyDex: Trophydex? = nil
    
    let versionNumber: Int16
    let requiredIOClientVersion: Int16
    var trophyCategories: [TrophyCategory] = []
    var encouragedTrophies: [TrophyDefinition] = []
    
    enum CodingKeys: String, CodingKey {
        case versionNumber = "version_number"
        case requiredIOClientVersion = "requiredIOSClientVersion"
        case trophyCategories = "content"
    }
    
    private init?(_ trophyDexJson: JSON) {
        self.versionNumber = trophyDexJson["version_number"].int16 ?? 0 // if we don't find this, don't run a migration
        self.requiredIOClientVersion = trophyDexJson["requiredIOSClientVersion"].int16 ?? Int16.max // if we don't find this, the client isn't compatible
        
        guard let trophyCategoriesJson = trophyDexJson["content"].array else {
            return
        }
        
        trophyCategoryLoop: for trophyCategoryJson in trophyCategoriesJson {
            guard let troph = TrophyCategory(trophyCategoryJson) else {
                continue trophyCategoryLoop
            }
            if let range = troph.range {
                if range.location != nil {
                    guard let currentLocation = RouteRecorder.shared.routeManager.currentLocation else {
                        continue trophyCategoryLoop
                    }
                    if !range.evaluate(currentLocation.coordinate) {
                        continue trophyCategoryLoop
                    }
                } else if range.fromDate != nil {
                    if !range.evaluate(Date()) {
                        continue trophyCategoryLoop
                    }
                } else {
                    // unsupported range type, ignore
                    continue trophyCategoryLoop
                }
            }
            trophyCategories.append(troph)
        }
    }
    
    @discardableResult static func reloadTrophydexCache(completionHandler: @escaping ()->Void  = {})->Bool {
        trophyDex = nil
        
        let url = CoreDataManager.shared.applicationDocumentsDirectory.appendingPathComponent("trophydex.json")
        guard let jsonData = try? Data(contentsOf: url), let json = try? JSON(data: jsonData), let newTrophyDex = Trophydex(json) else {
            completionHandler()
            return false
        }
        
        trophyDex = newTrophyDex
        
        if (Trophydex.currentVersionIsSupport && Profile.profile().lastTrophyMigrationVersionNumber < trophyDex!.versionNumber) {
            DispatchQueue.main.async {
                for trip in Trip.allBikeTrips() {
                    trip.generateTrophies()
                }
                Profile.profile().lastTrophyMigrationVersionNumber = trophyDex!.versionNumber
                
                trophyDex!.encouragedTrophies = TripTrophy.generateEncouragedTrophies()
                CoreDataManager.shared.saveContext()
                completionHandler()
            }
        } else {
            trophyDex!.encouragedTrophies = TripTrophy.generateEncouragedTrophies()
            completionHandler()
        }
        
        return true
    }
    
    static var hasLoadedTrophydex: Bool {
        guard Trophydex.trophyDex != nil else {
            return false
        }
        
        return true
    }
    
    static var currentVersionIsSupport: Bool {
        guard let versionString = Bundle.main.infoDictionary?["CFBundleVersion"] as? String, let version = Int16(versionString), let requiredVersion = Trophydex.trophyDex?.requiredIOClientVersion, version >= requiredVersion else {
            return false
        }
        
        return true
    }
}
