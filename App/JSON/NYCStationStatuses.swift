//
//  NYCStationStatus.swift
//  Ride Report
//
//  Created by Brad Leege on 2/24/19.
//  Copyright © 2019 Knock Softwae, Inc. All rights reserved.
//

import Foundation

// Wire data type for https://gbfs.citibikenyc.com/gbfs/en/station_status.json
struct NYCStationStatuses: Codable {
    var last_updated: Int
    var ttl: Int
    var data: Dictionary<String, [NYCStationStatus]>
}

struct NYCStationStatus: Codable {
    var station_id: String
    var num_bikes_available: Int
    var num_ebikes_available: Int
    var num_bikes_disabled: Int
    var num_docks_available: Int
    var num_docks_disabled: Int
    var is_installed: Int
    var is_renting: Int
    var is_returning: Int
    var last_reported: Int
    var eightd_has_available_keys: Bool
}
