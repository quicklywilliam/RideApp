//
//  AppAPIClient.swift
//  Ride
//
//  Created by Taylor Boudreau on 6/7/22.
//  Copyright © 2022 Knock Softwae, Inc. All rights reserved.
//

import Foundation
import CocoaLumberjack
import Alamofire
import CoreData
import Mixpanel
import SwiftyJSON

public class AppAPIClient {
    public static let shared = AppAPIClient()
    
    public func reclassifyTrip(_ trip: Trip) {
        let trip_dict: [String: Any] = [
            "id": trip.uuid,
            "mode": trip.activityType.noun,
        ]
        
        let headers = ["Authorization": "5f42226a-a103-4c6b-9cc9-9def80e60b7c", "Content-Type": "application/json"]
        DDLogInfo("Reclassifying trip with id " + trip.uuid)
        let url = URL.init(string: "https://api.ridereport.com/v2/rideapp/trips")!.appendingPathComponent(trip.uuid)
        
        
        Alamofire.request(url, method:.put, parameters: trip_dict,encoding: JSONEncoding.default, headers: headers) .responseString { (response) in
            switch response.result {
            case .success(_):
                DDLogInfo("Trip reclassified")
                
            case .failure(let error):
                DDLogWarn(String(format: "Error syncing route: %@", error as CVarArg))
            }
        }
    }
    
    public func syncProfile(_ profile: Profile) {

        let profileDict: [String: Any] = [
            "user_id": profile.userId.uuidString,
            "voucher_code": profile.voucherCode ?? "",
            "purchase_store": profile.purchaseStore ?? "",
            "denver_subsidy_program_member": profile.denverSubsidyProgramMember,
            "bike_type": profile.bikeType.rawValue
        ]
        
        let headers = ["Authorization": "5f42226a-a103-4c6b-9cc9-9def80e60b7c", "Content-Type": "application/json"]
        let url = URL.init(string: "https://api.ridereport.com/v2/rideapp/profiles")!


        Alamofire.request(url, method:.post, parameters: profileDict,encoding: JSONEncoding.default, headers: headers) .responseString { (response) in
            switch response.result {
            case .success(_):
                DDLogInfo("Updating profile")
                // Set properties on mixpanel user after we save the profile
                Mixpanel.mainInstance().people.set(properties: [
                    "user_id":profile.userId.uuidString,
                    "purchase_store":profile.purchaseStore,
                    "denver_subsidy_program_member": profile.denverSubsidyProgramMember,
                    "bike_type": Int(profile.bikeType.rawValue)
                ])

            case .failure(let error):
                DDLogWarn(String(format: "Error syncing profile: %@", error as CVarArg))
            }
        }


    }
    
    public func fileDataDeletionRequest() {
        let uidToken = Profile.profile().userId.uuidString
        let body = String(format: "*Data Deletion Request*\n\n\n\n\n=====================\n User Identifier Token:%@", uidToken)
        
        
        let payload: [String: Any] = [
            "text": body
        ]
        
        let headers = ["Content-Type": "application/json"]
        let url = URL.init(string: "https://hooks.slack.com/services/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")!


        Alamofire.request(url, method:.post, parameters: payload,encoding: JSONEncoding.default, headers: headers) .responseString { (response) in
            switch response.result {
            case .success(_):
                DDLogInfo("Sent data deletion request")

            case .failure(let error):
                DDLogWarn(String(format: "Error sending data deletion request: %@", error as CVarArg))
            }
        }


    }
    
    func getTrophydex(completionHandler: @escaping ()->Void = {}) {
        Alamofire.request("https://raw.githubusercontent.com/RideReport/TrophyDataSpecification/main/trophy_categories.json", method:.get) .responseString { (response) in
                switch response.result {
                case .success(let json):
                    let url = CoreDataManager.shared.applicationDocumentsDirectory.appendingPathComponent("trophydex.json")
                    try? json.write(to: url, atomically: true, encoding: .utf8)
                    Trophydex.reloadTrophydexCache() {
                        completionHandler()
                    }
                case .failure(let error):
                    DDLogWarn(String(format: "Error retriving getting trophy data: %@", error as CVarArg))
                    completionHandler()
                }
            }
        }
}
