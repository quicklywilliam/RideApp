//
//  File.swift
//  Ride Report
//
//  Created by Brad Leege on 2/21/19.
//  Copyright © 2019 Knock Softwae, Inc. All rights reserved.
//

import Foundation

// Wire data type for https://gbfs.citibikenyc.com/gbfs/en/station_information.json
struct NYCStationInformation: Codable {
    var last_updated: Int
    var ttl: Int
    var data: Dictionary<String, [NYCBikeStation]>
}

struct NYCBikeStation: Codable {
    
    var station_id: String
    var external_id: String
    var name: String
    var short_name: String
    var lat: Double
    var lon: Double
    var region_id: Int?
    var rental_methods: [String]
    var capacity: Int
    var rental_url: String
    var electric_bike_surcharge_waiver: Bool
    var eightd_has_key_dispenser: Bool
    var has_kiosk: Bool
    
}
