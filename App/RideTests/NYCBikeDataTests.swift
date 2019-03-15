//
//  NYCBikeDataTests.swift
//  Ride Report Tests
//
//  Created by Brad Leege on 2/23/19.
//  Copyright © 2019 Knock Softwae, Inc. All rights reserved.
//

import XCTest

class NYCBikeDataTests: XCTestCase {

    func testNYCBikeStationData() {
        
        if let path = Bundle.init(for: type(of: self)).path(forResource: "station_information", ofType: "json") {
            do {
                let fileUrl = URL(fileURLWithPath: path)
                let data = try Data(contentsOf: fileUrl)
                let decoder = JSONDecoder()
                let stationInfo = try decoder.decode(NYCStationInformation.self, from: data)
                XCTAssertNotNil(stationInfo)
                let stations = stationInfo.data["stations"]
                XCTAssertNotNil(stations)
                XCTAssertTrue(stations!.count == 816)
                let station = stations?[0]
                XCTAssertNotNil(station)
                XCTAssertTrue(station?.station_id == "72")
                XCTAssertTrue(station?.external_id == "66db237e-0aca-11e7-82f6-3863bb44ef7c")
                XCTAssertTrue(station?.name == "W 52 St & 11 Ave")
                XCTAssertTrue(station?.short_name == "6926.01")
                XCTAssertTrue(station?.lat == 40.76727216)
                XCTAssertTrue(station?.lon == -73.99392888)
                XCTAssertTrue(station?.region_id == 71)
                XCTAssertTrue(station?.rental_methods.count == 2)
                XCTAssertTrue(station?.rental_methods[0] == "CREDITCARD")
                XCTAssertTrue(station?.rental_methods[1] == "KEY")
                XCTAssertTrue(station?.capacity == 55)
                XCTAssertTrue(station?.rental_url == "http://app.citibikenyc.com/S6Lr/IBV092JufD?station_id=72")
                XCTAssertTrue(!station!.electric_bike_surcharge_waiver)
                XCTAssertTrue(!station!.eightd_has_key_dispenser)
                XCTAssertTrue(station!.has_kiosk)
            } catch let error {
                XCTFail("Error testing Bike Station Data: \(error)")
            }
        } else {
            XCTFail("Bike Station Data File path not found")
        }
    }
    
    func testNYCBikeStationStatusData() {
        if let path = Bundle.init(for: type(of: self)).path(forResource: "station_status", ofType: "json") {
            do {
                let fileUrl = URL(fileURLWithPath: path)
                let data = try Data(contentsOf: fileUrl)
                let decoder = JSONDecoder()
                let statuses = try decoder.decode(NYCStationStatuses.self, from: data)
                XCTAssertNotNil(statuses)
                let stations = statuses.data["stations"]
                XCTAssertNotNil(stations)
                XCTAssertTrue(stations!.count == 816)
                let station = stations?[0]
                XCTAssertNotNil(station)
                XCTAssertTrue(station?.station_id == "72")
                XCTAssertTrue(station?.num_bikes_available  == 14)
                XCTAssertTrue(station?.num_ebikes_available == 0)
                XCTAssertTrue(station?.num_bikes_disabled  == 1)
                XCTAssertTrue(station?.num_docks_available == 40)
                XCTAssertTrue(station?.num_docks_disabled == 0)
                XCTAssertTrue(station?.is_installed == 1)
                XCTAssertTrue(station?.is_renting == 1)
                XCTAssertTrue(station?.is_returning == 1)
                XCTAssertTrue(station?.last_reported == 1551041224)
                XCTAssertTrue(!station!.eightd_has_available_keys)
            } catch let error {
                XCTFail("Error testing Bike Station Status Data: \(error)")
            }
        } else {
            XCTFail("Bike Station Status File path not found")
        }
    }
    
}
