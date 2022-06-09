//
//  APICLient.swift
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



public class AnotherAPIClient {
    public static let shared = AnotherAPIClient()
    
    public var userIdentificationToken: String {
        get {
            return UIDevice.current.identifierForVendor!.uuidString
        }
    }
    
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
    
    public func fetchStats() {
        let queryItems = [URLQueryItem(name: "user_id", value: UserDefaults.standard.string(forKey: "userId"))]
        let headers = ["Authorization": "5f42226a-a103-4c6b-9cc9-9def80e60b7c", "Content-Type": "application/json"]
        
        var urlComps = URLComponents(string: "https://api.ridereport.com/v2/rideapp/stats")!
        urlComps.queryItems = queryItems
        let statsURL = urlComps.url!
        print(statsURL)
        
        Alamofire.request(statsURL, method:.get, encoding: JSONEncoding.default, headers: headers)
            .responseString { response in
                DDLogInfo("Response successful?: \(response.result.isSuccess)")
                DDLogInfo("Response String: \(String(describing: response.result.value))")
                
                var statusCode = response.response?.statusCode
                if response.result.isSuccess {
                    // Write the stats from the server to our documents directory
                    let pathWithFilename = CoreDataManager.shared.applicationDocumentsDirectory.appendingPathComponent("stats.json")
                    do {
                        if let response_string = response.result.value {
                            try response_string.write(to: pathWithFilename,
                                                      atomically: true,
                                                      encoding: .utf8)
                        }
                        
                    } catch {
                        DDLogError("Failed to write stats json to disk")
                    }
                }
                else if let error = response.result.error as? AFError {
                    statusCode = error._code // statusCode private
                    DDLogError("Request Error: \(String(describing: error.underlyingError))")
                } else if let error = response.result.error as? URLError {
                    DDLogError("URLError occurred: \(error)")
                } else {
                    DDLogError("Unknown error: \(String(describing: response.result.error))")
                }
                
                DDLogError("Status Code: \(String(describing: statusCode))") // the status code
            }
        
    }
    
    public func syncProfile(_ profile: Profile) {

        let profileDict: [String: Any] = [
            "user_id": profile.userId.uuidString,
            "voucher_code": profile.voucherCode,
            "purchase_store": profile.purchaseStore,
            "denver_subsidy_program_member": profile.denverSubsidyProgramMember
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
                    "denver_subsidy_program_member": profile.denverSubsidyProgramMember
                ])

            case .failure(let error):
                DDLogWarn(String(format: "Error syncing profile: %@", error as CVarArg))
            }
        }


    }
}
