//
//  TrophyDex.swift
//  Ride
//
//  Created by William Henderson on 7/8/22.
//  Copyright © 2022 Knock Softwae, Inc. All rights reserved.
//

import Foundation
import SwiftyJSON

struct Trophydex {
    private static var _trophyDexJson: JSON? = nil
    static var trophyDexJson: JSON? {
        if _trophyDexJson == nil {
            let url = CoreDataManager.shared.applicationDocumentsDirectory.appendingPathComponent("trophydex.json")
            guard let jsonData = try? Data(contentsOf: url) else {
                return nil
            }
            
            _trophyDexJson = try? JSON(data: jsonData)
            
            DispatchQueue.main.async {
                if (Trophydex.currentVersionIsSupport && Profile.profile().lastTrophyMigrationVersionNumber < Trophydex.versionNumber) {
                    // TODO: at some point doing this for every ride will stop being a good idea =/
                    for trip in Trip.allBikeTrips() {
                        trip.generateTrophies()
                    }
                    
                    Profile.profile().lastTrophyMigrationVersionNumber = Trophydex.versionNumber
                    CoreDataManager.shared.saveContext()
                }
            }
        }
        
        return _trophyDexJson
    }
    
    static var versionNumber: Int16 {
        return trophyDexJson?["version_number"].int16 ?? 0
    }
    
    static var trophyCategoriesJSON: [JSON]? {
        return trophyDexJson?["content"].array
    }
    
    static func invalidateTrophyDexCache() {
        _trophyDexJson = nil
    }
    
    static var currentVersionIsSupport: Bool {
        guard let versionString = Bundle.main.infoDictionary?["CFBundleVersion"] as? String, let version = Int(versionString), let requiredVersion = trophyDexJson?["requiredIOSClientVersion"].int, version >= requiredVersion else {
            return false
        }
        
        return true
    }
}
