//
//  TrophyDex.swift
//  Ride
//
//  Created by William Henderson on 7/8/22.
//  Copyright © 2022 Knock Softwae, Inc. All rights reserved.
//

import Foundation
import SwiftyJSON

struct Trophydex: Encodable {
    private static var _trophyDex: Trophydex? = nil
    
    let versionNumber: Int16
    let requiredIOClientVersion: Int16
    var trophyCategories: [TrophyCategory] = []
    var encouragedTrophies: [TrophyDefinition] = []
    
    enum CodingKeys: String, CodingKey {
        case versionNumber = "version_number"
        case requiredIOClientVersion = "requiredIOSClientVersion"
        case trophyCategories = "content"
    }
    
    static var trophyDex: Trophydex? {
        if _trophyDex == nil {
            let url = CoreDataManager.shared.applicationDocumentsDirectory.appendingPathComponent("trophydex.json")
            guard let jsonData = try? Data(contentsOf: url), let json = try? JSON(data: jsonData), let trophyDex = Trophydex(json) else {
                return nil
            }
            
            _trophyDex = trophyDex
            
            if (Trophydex.currentVersionIsSupport && Profile.profile().lastTrophyMigrationVersionNumber < _trophyDex!.versionNumber) {
                DispatchQueue.main.async {
                    for trip in Trip.allBikeTrips() {
                        trip.generateTrophies()
                    }
                    Profile.profile().lastTrophyMigrationVersionNumber = _trophyDex!.versionNumber
                    
                    _trophyDex!.encouragedTrophies = TripTrophy.generateEncouragedTrophies()
                    CoreDataManager.shared.saveContext()
                }
            } else {
                _trophyDex!.encouragedTrophies = TripTrophy.generateEncouragedTrophies()
            }
        }
        
        return _trophyDex
    }
    
    private init?(_ trophyDexJson: JSON) {
        self.versionNumber = trophyDexJson["version_number"].int16 ?? 0 // if we don't find this, don't run a migration
        self.requiredIOClientVersion = trophyDexJson["requiredIOSClientVersion"].int16 ?? Int16.max // if we don't find this, the client isn't compatible
        
        if let trophyCategoriesJson = trophyDexJson["content"].array{
            for trophyCategoryJson in trophyCategoriesJson {
                if let troph = TrophyCategory(trophyCategoryJson) {
                    trophyCategories.append(troph)
                }
            }
        }
    }
    
    static func invalidateTrophyDexCache() {
        _trophyDex = nil
    }
    
    static var currentVersionIsSupport: Bool {
        guard let versionString = Bundle.main.infoDictionary?["CFBundleVersion"] as? String, let version = Int16(versionString), let requiredVersion = Trophydex.trophyDex?.requiredIOClientVersion, version >= requiredVersion else {
            return false
        }
        
        return true
    }
}
