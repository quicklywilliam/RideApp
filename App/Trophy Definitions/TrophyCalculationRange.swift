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

public struct TrophyCalculationRange: Equatable, Encodable {
    var exactValue: Int?
    var recurringValue: Int?
    var maxValue: Int?
    var minValue: Int?
    
    
    private var longitude: Double?
    private var latitude: Double?
    var location: CLLocationCoordinate2D? {
        get {
            guard let long = longitude, let lat = latitude else {
                return nil
            }
            return CLLocationCoordinate2D(latitude: lat, longitude: long)
        }
        set {
            longitude = newValue?.longitude
            latitude = newValue?.latitude
        }
    }
    var radius: Double?
    
    var fromDate: Date?
    var toDate: Date?
    
    enum CodingKeys: String, CodingKey {
        case exactValue = "exact_value"
        case recurringValue = "recurring_value"
        case maxValue = "max_value"
        case minValue = "min_value"
        case longitude
        case latitude
        case radius = "radius"
        case fromDate = "from_date"
        case toDate = "to_date"
    }
    
    var description: String {
        if let exactValue = exactValue {
            return "== " + String(exactValue)
        }
        
        if let recurringValue = recurringValue {
            return "% " + String(recurringValue)
        }
        
        if let minValue = minValue, let maxValue = maxValue {
            return ">= " + String(minValue) + "," + ">= " + String(maxValue)
        } else if let minValue = minValue {
            return ">= " + String(minValue)
        } else if let maxValue = maxValue {
            return "<= " + String(maxValue)
        }
        
        if let coord = self.location, let radius = self.radius {
            return "is within " + String(Int(radius)) + "m of [" + String(coord.latitude) + "," + String(coord.longitude) + "]"
        }
        
        if let fromDate = self.fromDate, let toDate = self.toDate {
            return "is between " + fromDate.colloquialDate() + " and " + toDate.colloquialDate()
        }
        
        return "is anything"
    }
    
    init?() {
    }
    
    init?(_ dictionary: JSON) {
        if dictionary.isEmpty {
            return nil
        }
        
        self.exactValue = dictionary["exact_value"].int
        self.recurringValue = dictionary["recurring_value"].int
        self.maxValue = dictionary["max_value"].int
        self.minValue = dictionary["min_value"].int
        
        if let long = dictionary["longitude"].double, let lat = dictionary["latitude"].double {
            self.longitude = long
            self.latitude = lat
            self.radius = dictionary["radius"].double
        }
        
        if let fromDateString = dictionary["from_date"].string,
           let fromDate = Date.dateFromJSONString(fromDateString),
           let toDateString = dictionary["to_date"].string,
           let toDate = Date.dateFromJSONString(toDateString)
            {
            self.fromDate = fromDate
            self.toDate = toDate
        }
    }
    
    public static func == (lhs: TrophyCalculationRange, rhs: TrophyCalculationRange) -> Bool {
        return lhs.exactValue == rhs.exactValue &&
            lhs.recurringValue == rhs.recurringValue &&
            lhs.maxValue == rhs.maxValue &&
            lhs.minValue == rhs.minValue &&
            lhs.location?.latitude == rhs.location?.latitude &&
            lhs.location?.longitude == rhs.location?.longitude &&
            lhs.radius == rhs.radius &&
            lhs.fromDate == rhs.fromDate &&
            lhs.toDate == rhs.toDate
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
            return value >= exactValue && (value - valueLength) < exactValue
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
    
    func evaluate(_ date: Date)-> Bool {
        guard let fromDate = self.fromDate, let toDate = self.toDate else {
            return false
        }
        
        return date >= fromDate && date <= toDate
    }
}
