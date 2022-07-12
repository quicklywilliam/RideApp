//
//  TrophyCalculationRange.swift
//  Ride
//
//  Created by William Henderson on 7/11/22.
//  Copyright © 2022 Knock Softwae, Inc. All rights reserved.
//

import Foundation
import SwiftyJSON
import CoreLocation

public struct TrophyCalculationRange {
    var exactValue: Int?
    var recurringValue: Int?
    var maxValue: Int?
    var minValue: Int?
    
    var location: CLLocationCoordinate2D?
    var radius: Double?
    
    init?(_ dictionary: JSON) {
        self.exactValue = dictionary["exact_value"].int
        self.recurringValue = dictionary["recurring_value"].int
        self.maxValue = dictionary["max_value"].int
        self.minValue = dictionary["min_value"].int
        
        if let long = dictionary["longitude"].double, let lat = dictionary["latitude"].double {
            self.location = CLLocationCoordinate2D(latitude: lat, longitude: long)
            self.radius = dictionary["radius"].double
        }
    }
    
    func progress(_ value: Int) -> Double? {
        if let exactValue = exactValue {
            return Double(value) / Double(exactValue)
        }
        
        if let recurringValue = recurringValue {
            return Double(value) / Double(recurringValue)
        }
        
        if let minValue = minValue, value < minValue {
            return Double(value) / Double(minValue)
        }
        
        return nil
    }
    
    func evaluate(_ value: Int, valueLength: Int = 1) -> Bool {
        if let exactValue = exactValue {
            return value == exactValue
        }
        
        if let maxValue = maxValue, value > maxValue {
            return false
        }
        
        if let minValue = minValue, value < minValue {
            return false
        }
        
        if let recurringValue = recurringValue, value < recurringValue || // if the value isn't big enough
            floor(Float(value)/Float(recurringValue)) - floor(Float(value - valueLength)/Float(recurringValue)) == 0 // if the value and the last one have the same floored quotient
        {
            return false
        }
                
        return true
    }
    
    func evaluate(_ coordinate: CLLocationCoordinate2D) -> Bool {
        guard let coord = self.location, let radius = self.radius else {
            return false
        }
        
        let circle = CLCircularRegion(center: coord, radius: radius, identifier: "circle")
        
        return circle.contains(coordinate)
    }
}
