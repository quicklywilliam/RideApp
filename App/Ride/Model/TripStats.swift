//
//  TripStats.swift
//  Ride
//
//  Created by William Henderson on 7/8/22.
//  Copyright © 2022 Knock Softwae, Inc. All rights reserved.
//

import Foundation
import CoreData
import CocoaLumberjack
import RouteRecorder

struct TripStatsValue: Codable {
    public var calories: Int = 0
    public var meters: Float = 0.0
    public var moving_speed_rides: Int = 0
    public var mean_trip_moving_speed: Float?
    public var weather_emoji: String?
    public var mean_overall_moving_speed: Float?
    public var rides: Int = 0
    public var trips: Int? = nil
    public var date: String
    public var bucket_start_date: Date?
    public var bucket_end_date: Date?
    
    private enum CodingKeys : String, CodingKey {
        case calories, meters, moving_speed_rides, mean_trip_moving_speed, weather_emoji, mean_overall_moving_speed, rides, trips, date
    }
}

struct TripStats {
    private static var _stats: String? = nil
    static var stats: String {
        if _stats == nil {
            _stats = calculateStats()
        }
        
        return _stats!
    }
    
    static func invalidateStats() {
        _stats = nil
    }
    
    private static func calculateStats() -> String {
        // We're only showing bike trips in the stats graphs
        // So we won't fetch all trips or increment the count for all trips here.
        let trips = Trip.allBikeTrips()
        var statsDict: [String: [String:[Date: TripStatsValue]]] = [
            "series": [
                "month": [:],
                "week": [:],
                "day": [:]
                
            ]
        ]
        
        if (trips.count == 0) {
            return ""
        }
            
        guard let earliestTrip = trips.last, let latestTrip = trips.first else {
            //If we don't have a first and last trip, we have no trips
            return ""
        }
        
        let earliestDate = earliestTrip.startDate
        let latestDate = latestTrip.startDate
        
        //2022-04-01 00:00:00
        let dateFormatter = DateFormatter()
        dateFormatter.dateFormat = "y-MM-dd hh:mm:ss"
        
        // Iterate by 1 day over date range of trips
        let dayDurationInSeconds: TimeInterval = 60*60*24
        for date in stride(from: earliestDate, to: latestDate, by: dayDurationInSeconds) {
            let startOfDate = Calendar.current.startOfDay(for: date)
            let startOfMonth = startOfDate.startOfMonth()
            let startOfWeek = startOfDate.startOfWeek()
            
            statsDict["series"]!["month"]?[startOfMonth] = TripStatsValue(
                date: dateFormatter.string(for:startOfMonth)!,
                bucket_start_date: startOfMonth,
                bucket_end_date: startOfMonth.endOfMonth()
            )
            statsDict["series"]!["week"]?[startOfWeek] = TripStatsValue(
                date: dateFormatter.string(for:startOfWeek)!,
                bucket_start_date: startOfWeek,
                bucket_end_date: startOfWeek.endOfWeek()
            )
            statsDict["series"]!["day"]?[startOfDate] = TripStatsValue(
                date: dateFormatter.string(for:startOfDate)!,
                bucket_start_date: startOfDate,
                bucket_end_date: startOfDate.endOfDate()
            )
            
        }
        
        for trip in trips {
            for periodKey in ["month", "week", "day"] {
                for (periodStatsKey, periodStatsValue) in statsDict["series"]![periodKey]! {
                    if (trip.startDate > periodStatsValue.bucket_start_date! && trip.startDate < periodStatsValue.bucket_end_date!) {
                        statsDict["series"]![periodKey]![periodStatsKey]?.meters = periodStatsValue.meters + trip.length
                        statsDict["series"]![periodKey]![periodStatsKey]?.rides = periodStatsValue.rides + 1
                    }
                }
            }
        }
        
        
        
        var serializingStatsDict: [String: [String:[TripStatsValue]]] = [:]
        // "Series" key and dict of "day", "week", "month"
        for (seriesKey, periodDicts) in statsDict {
            serializingStatsDict[seriesKey] = [:]
            // "day", "week", "month" key and dict of start of period "date" values
            for (periodKey, periodDict) in periodDicts {
                // flatten the dict to an array of StatsValue struct values for serialization
                serializingStatsDict[seriesKey]?[periodKey] = Array(periodDict.values)
            }
        }
        
        guard let jsonData = try? JSONEncoder().encode(serializingStatsDict) else {
            return ""
        }
        let jsonString = String(data: jsonData, encoding: .utf8)!
        return jsonString
    }}
