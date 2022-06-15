//
//  StatsViewController.swift
//  Ride
//
//  Created by William Henderson on 3/17/17.
//  Copyright © 2017 Knock Softwae, Inc. All rights reserved.
//

import Foundation
import Charts
import SwiftyJSON
import Alamofire
import RouteRecorder

import CocoaLumberjack
import CoreLocation
import CoreData
import UIImageColors
import Mixpanel

extension Date: Strideable {
    public func distance(to other: Date) -> TimeInterval {
        return other.timeIntervalSinceReferenceDate - self.timeIntervalSinceReferenceDate
    }

    public func advanced(by n: TimeInterval) -> Date {
        return self + n
    }
}




class StatsViewController: UIViewController, ChartViewDelegate {
    @IBOutlet weak var seriesSegment: UISegmentedControl!
    @IBOutlet weak var barChartView: BarChartView!
    @IBOutlet weak var lineChartView: LineChartView!
    
    //@IBOutlet weak var rollupsSegment: UISegmentedControl!
    @IBOutlet weak var rollupsLabel: UILabel!
    @IBOutlet weak var yaxisLabel: UILabel!
    
    @IBOutlet weak var piechart1: PieChartView!
    @IBOutlet weak var piechart2: PieChartView!
    
    var weatherLabel : UILabel!
    var daysBikedLabel : UILabel!
    
    @IBOutlet weak var emptyTripsView: UIView!
    @IBOutlet weak var bobbleChickView: UIView!
    @IBOutlet weak var emptyTripsLabel: UILabel!
    
    private var statsJson: JSON?
    
    private var reachabilityManager: NetworkReachabilityManager?
    
    private func calculateStats() {
        let trips = Trip.allTrips() as! [Trip]
        //        stats_response = {"series": {"month": [], "week": [], "day": []}}  # type: ignore
        var statsDict = [
            "series": [
                "month": [:],
                "week": [:],
                "day": [:]
                
            ]
        ]
        
        if (trips.count == 0) {
            //break?
            
        } else {
            
            guard let earliestTrip = trips.first, let latestTrip = trips.last else {
                //If we don't have a first and last trip, we have no trips
                return
            }
            
            let earliestDate = earliestTrip.startDate
            let latestDate = latestTrip.startDate
            
            //2022-04-01 00:00:00
            let dateFormatter = DateFormatter()
            dateFormatter.dateFormat = "y-M-d hh:mm:ss"
            
            // Iterate by 1 day over date range of trips
            let dayDurationInSeconds: TimeInterval = 60*60*24
            for date in stride(from: earliestDate, to: latestDate, by: dayDurationInSeconds) {
                
                let startOfDate = Calendar.current.startOfDay(for: date)
                
                let startOfMonth = startOfDate.startOfMonth()
                let startOfWeek = startOfDate.startOfWeek()
                
                // Add item in each series for each date
                
                
                statsDict["series"]!["month"]![dateFormatter.string(from: startOfMonth)] = [
                    "calories": 0,
                    "meters": 0.0,
                    "moving_speed_rides": 0,
                    "mean_trip_moving_speed": NSNull(),
                    "weather_emoji": NSNull(),
                    "mean_overall_moving_speed": NSNull(),
                    "rides": 0,
                    "trips": 0,
                    "bucket_start_date": startOfMonth,
                    "bucket_end_date": startOfMonth.endOfMonth()
                ]
                statsDict["series"]!["week"]![dateFormatter.string(from: startOfWeek)] = [
                    "calories": 0,
                    "meters": 0.0,
                    "moving_speed_rides": 0,
                    "mean_trip_moving_speed": NSNull(),
                    "weather_emoji": NSNull(),
                    "mean_overall_moving_speed": NSNull(),
                    "rides": 0,
                    "trips": 0,
                    "bucket_start_date": startOfWeek,
                    "bucket_end_date": startOfWeek.endOfWeek()
                ]
                statsDict["series"]!["day"]![dateFormatter.string(from: startOfDate)] = [
                    "calories": 0,
                    "meters": 0.0,
                    "moving_speed_rides": 0,
                    "mean_trip_moving_speed": NSNull(),
                    "weather_emoji": NSNull(),
                    "mean_overall_moving_speed": NSNull(),
                    "rides": 0,
                    "trips": 0,
                    "bucket_start_date": startOfDate,
                    "bucket_end_date": startOfWeek.endOfWeek()
                ]
                
            }
            
            for trip in trips {
                for (monthString, monthBucketDict) in statsDict["series"]!["month"]! {
                    var thing = 0
//                    if (trip.startDate > monthBucketDict["bucket_start_date"] as! Date && trip.startDate < monthBucketDict["bucket_end_date"] as! Date) {
//                        statsDict["series"]!["month"]![monthString]!["meters"] as! Float += trip.length
//                        if (trip.activityType == .cycling) {
//                            statsDict["series"]!["month"]![monthString]!["rides"] as! Int += 1
//                        }
//                        statsDict["series"]!["month"]![monthString]!["trips"] as! Int += 1
//                    }
                }
            }
//
//        month_bucket_start_dates = _stats_month_iter(earliest_date, latest_date)
//        # Populate monthly buckets
//        for month_start_date in month_bucket_start_dates:
//            first_date_month = date(month_start_date[1], month_start_date[0], 1)
//            stats_response["series"]["month"].append(
//                {
//                    "calories": 0,
//                    "meters": 0,
//                    "moving_speed_rides": 0,
//                    "mean_trip_moving_speed": None,
//                    "weather_emoji": None,
//                    "date": datetime(
//                        first_date_month.year, first_date_month.month, 1
//                    ).strftime("%Y-%m-%d %H:%M:%S"),
//                    "mean_overall_moving_speed": None,
//                    "rides": 0,
//                    "trips": 0,
//                    "bucket_start_date": datetime(
//                        first_date_month.year, first_date_month.month, 1
//                    ).date(),
//                    "bucket_end_date": (first_date_month + timedelta(days=32)).replace(
//                        day=1
//                    ),
//                }
//            )
//
//        week_bucket_start_dates = _stats_week_iter(earliest_date, latest_date)
//        for week_start_date in week_bucket_start_dates:
//            stats_response["series"]["week"].append(
//                {
//                    "calories": 0,
//                    "meters": 0,
//                    "moving_speed_rides": 0,
//                    "mean_trip_moving_speed": None,
//                    "weather_emoji": None,
//                    "date": datetime(
//                        week_start_date.year, week_start_date.month, week_start_date.day
//                    ).strftime("%Y-%m-%d %H:%M:%S"),
//                    "mean_overall_moving_speed": None,
//                    "rides": 0,
//                    "trips": 0,
//                    "bucket_start_date": week_start_date,
//                    "bucket_end_date": week_start_date + timedelta(days=7),
//                }
//            )
//
//        day_bucket_start_dates = list(daterange(earliest_date, latest_date))
//        for day in day_bucket_start_dates:
//            stats_response["series"]["day"].append(
//                {
//                    "calories": 0,
//                    "meters": 0,
//                    "moving_speed_rides": 0,
//                    "mean_trip_moving_speed": None,
//                    "weather_emoji": None,
//                    "date": datetime(day.year, day.month, day.day).strftime(
//                        "%Y-%m-%d %H:%M:%S"
//                    ),
//                    "mean_overall_moving_speed": None,
//                    "rides": 0,
//                    "trips": 0,
//                    "bucket_start_date": day,
//                    "bucket_end_date": day + timedelta(days=1),
//                }
//            )
//
//        for trip in trips:  # type: ignore
//            trip_date = trip.start_time.astimezone(tz_for_stats).date()
//
//            for bucket in stats_response["series"]["month"]:
//                if (
//                    trip_date >= bucket["bucket_start_date"]
//                    and trip_date < bucket["bucket_end_date"]
//                ):
//                    # Add/update trip if it's in this bucket
//                    bucket["trips"] += 1
//                    if trip.mode and "bike" in trip.mode.lower():
//                        bucket["rides"] += 1
//                        if trip.distance:
//                            bucket["meters"] += trip.distance
//
//            for bucket in stats_response["series"]["week"]:
//                if (
//                    trip_date >= bucket["bucket_start_date"]
//                    and trip_date < bucket["bucket_end_date"]
//                ):
//                    # Add/update trip if it's in this bucket
//                    bucket["trips"] += 1
//                    if trip.mode and "bike" in trip.mode.lower():
//                        bucket["rides"] += 1
//                        if trip.distance:
//                            bucket["meters"] += trip.distance
//
//            for bucket in stats_response["series"]["day"]:
//                if (
//                    trip_date >= bucket["bucket_start_date"]
//                    and trip_date < bucket["bucket_end_date"]
//                ):
//                    # Add/update trip if it's in this bucket
//                    bucket["trips"] += 1
//                    if trip.mode and "bike" in trip.mode.lower():
//                        bucket["rides"] += 1
//                        if trip.distance:
//                            bucket["meters"] += trip.distance
        }
//
    }
    
    override func viewDidLoad() {
        self.navigationItem.title = "Achievements"
        calculateStats()
        
        seriesSegment.selectedSegmentIndex = 2
        
        lineChartView.drawBordersEnabled = false
        lineChartView.legend.enabled = false
        lineChartView.chartDescription = nil
        lineChartView.pinchZoomEnabled = false
        lineChartView.dragEnabled = true
        lineChartView.gridBackgroundColor = UIColor.white
        lineChartView.noDataText = ""
        
        barChartView.drawBordersEnabled = false
        barChartView.legend.enabled = false
        barChartView.chartDescription = nil
        barChartView.pinchZoomEnabled = false
        barChartView.dragEnabled = true
        barChartView.gridBackgroundColor = UIColor.white
        barChartView.noDataText = ""
        
        rollupsLabel.text = ""
        yaxisLabel.transform = CGAffineTransform(rotationAngle: .pi/2)
        
        for axis in [lineChartView.xAxis, barChartView.xAxis] {
            axis.drawAxisLineEnabled = false
            axis.drawGridLinesEnabled = false
            axis.drawLabelsEnabled = true
            axis.labelFont = UIFont.systemFont(ofSize: 12)
            axis.labelPosition = .bottom
            axis.labelTextColor = ColorPallete.shared.rrDark
        }
        for axis in [lineChartView.leftAxis, barChartView.leftAxis] {
            axis.enabled = false
            axis.drawAxisLineEnabled = false
            axis.drawGridLinesEnabled = false
            axis.drawLabelsEnabled = false
            axis.spaceBottom = 0
        }
        for axis in [lineChartView.rightAxis, barChartView.rightAxis] {
            axis.drawAxisLineEnabled = false
            axis.drawGridLinesEnabled = true
            axis.spaceBottom = 0
            
            axis.gridColor = ColorPallete.shared.rrDark
            axis.gridLineDashLengths = [3, 2]
            axis.drawLabelsEnabled = true
            axis.labelCount = 5
            axis.labelFont = UIFont.boldSystemFont(ofSize: 12)
            axis.labelTextColor = ColorPallete.shared.rrDark
        }
        
        for pieChart in [piechart1!, piechart2!] {
            pieChart.delegate = self
            pieChart.legend.enabled = false
            pieChart.chartDescription = nil
            pieChart.holeRadiusPercent = 0.4
            pieChart.transparentCircleRadiusPercent = 0.54
            pieChart.noDataText = ""
            pieChart.drawEntryLabelsEnabled = true
            pieChart.drawCenterTextEnabled = true
        }
        
        piechart1.extraLeftOffset = 0
        piechart1.extraRightOffset = 14
        piechart2.extraLeftOffset = 14
        piechart2.extraRightOffset = 0
        
        reachabilityManager = NetworkReachabilityManager()
        
        let tapRecognizer = UITapGestureRecognizer(target: self, action: #selector(StatsViewController.bobbleChick))
        self.bobbleChickView.addGestureRecognizer(tapRecognizer)
        
        seriesSegment.selectedSegmentIndex = 0
        
        
        

        // This is all copied from fetchStats from the TripManager. Refactor this when there's time because this is copy pasta'ed to the extreme.
        let queryItems = [URLQueryItem(name: "user_id", value: UserDefaults.standard.string(forKey: "userId"))]
        let headers = ["Authorization": "5f42226a-a103-4c6b-9cc9-9def80e60b7c", "Content-Type": "application/json"]
        
        var urlComps = URLComponents(string: "https://api.ridereport.com/v2/rideapp/stats")!
        urlComps.queryItems = queryItems
        let statsURL = urlComps.url!
        print(statsURL)
        
        Alamofire.request(statsURL, method:.get, headers: headers)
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
                        // Reload data once we have a successful response
                        self.reloadData()
                        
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
        
        Mixpanel.mainInstance().track(event: "Opened stats view")
        
    }
    
    
    override func viewWillAppear(_ animated: Bool) {
        barChartView.clear()
        piechart1.clear()
        piechart2.clear()
        
        DispatchQueue.main.asyncAfter(deadline: DispatchTime.now() + Double(Int64(0.1 * Double(NSEC_PER_SEC))) / Double(NSEC_PER_SEC), execute: { () -> Void in
            // avoid a bug that could have this called twice on app launch
            NotificationCenter.default.addObserver(self, selector: #selector(StatsViewController.updateData), name: UIApplication.didBecomeActiveNotification, object: nil)
        })
        
        updateData()
    }
    
    @objc fileprivate func updateData() {
        self.reloadData()
    }
    
    override func viewWillDisappear(_ animated: Bool) {
        NotificationCenter.default.removeObserver(self)
    }
    
    private func reloadData() {
        let url = CoreDataManager.shared.applicationDocumentsDirectory.appendingPathComponent("stats.json")
        //let path = Bundle.main.url(forResource: "stats", withExtension: "json")!
        guard let jsonData = try? Data(contentsOf: url) else {
            return
        }
        statsJson = try? JSON(data: jsonData)
        
        
        
        self.reloadSeriesChartData()
        self.reloadRollups()
        self.reloadPieChartData()
        self.calculatePieChartPieces()
        
        do {
            if statsJson == nil {
                self.seriesSegment.isHidden = true
            } else {
                self.seriesSegment.isHidden = false
            }
        }
    }
    
    @IBAction func changeSeries(_ sender: Any) {
        reloadSeriesChartData()
    }
    
    @IBAction func changeRollups(_ sender: Any) {
        reloadRollups()
        reloadPieChartData()
    }
    
    func reloadSeriesChartData() {
        var seriesKey = ""
        var timePeriod: Double = 0
        var timeInterval: Double = 0
        switch seriesSegment.selectedSegmentIndex {
        case 0:
            seriesKey = "day"
            timePeriod = Double(20)
            timeInterval = Double(24*3600.0)
        case 1:
            seriesKey = "week"
            timePeriod = Double(20)
            timeInterval = Double(7*24*3600.0)
        case 2:
            seriesKey = "month"
            timePeriod = Double(12)
            timeInterval = Double(30*24*3600.0)
        default:
            seriesKey = "day"
            timePeriod = Double(30)
            timeInterval = Double(24*3600.0)
        }
        
        guard let json = statsJson, let seriesJson = json["series"].dictionary, let period = seriesJson[seriesKey]?.array else {
            barChartView.data = nil
            lineChartView.data = nil
            self.yaxisLabel.isHidden = true
            
            return
        }
        self.yaxisLabel.isHidden = false
        seriesSegment.setEnabled(true, forSegmentAt: 0)
        seriesSegment.setEnabled(true, forSegmentAt: 1)
        
        if seriesKey == "month" {
            var entryData: [ChartDataEntry] = []
            var colors: [UIColor] = []
            
            for entry in period {
                if let entryDict = entry.dictionary, let meters = entry["meters"].float,
                   let dateString = entry["date"].string, let date = Date.dateFromJSONString(dateString) {
                    colors.append(meters > 0 ? ColorPallete.shared.turquoise : ColorPallete.shared.rrDark)
                    entryData.append(ChartDataEntry(x: date.timeIntervalSinceReferenceDate/timeInterval, y: Double(meters.localizedMajorUnit), data: entryDict as NSDictionary))
                }
            }
            
            let data = LineChartData()
            
            // a dotted line to the last value
            if entryData.count >= 2 {
                if let lastEntry = entryData.popLast(), let secondToLastEntry = entryData.last {
                    // include the second to last entry in both data sets
                    let dsLastValue = LineChartDataSet(values: [secondToLastEntry, lastEntry], label: "Last Ride")
                    dsLastValue.colors = [ColorPallete.shared.turquoise]
                    dsLastValue.circleColors = [lastEntry.y > 0 ? ColorPallete.shared.turquoise : ColorPallete.shared.rrDark]
                    dsLastValue.drawValuesEnabled = false
                    dsLastValue.drawVerticalHighlightIndicatorEnabled = false
                    dsLastValue.highlightColor = ColorPallete.shared.turquoise
                    dsLastValue.highlightLineWidth = 2.0
                    dsLastValue.lineDashLengths = [4, 3]
                    data.addDataSet(dsLastValue)
                }
            }
            
            let ds1 = LineChartDataSet(values: entryData, label: "Rides")
            ds1.colors = [ColorPallete.shared.turquoise]
            ds1.circleColors = colors
            ds1.drawValuesEnabled = false
            ds1.drawVerticalHighlightIndicatorEnabled = false
            ds1.highlightColor = ColorPallete.shared.primary
            ds1.highlightLineWidth = 2.0
            data.addDataSet(ds1)
            
            
            if (entryData.count == 0 || (entryData.count == 1 && entryData.first?.y == 0)) {
                lineChartView.xAxis.axisMinimum = Date().addingTimeInterval(-1 * timeInterval*timePeriod).timeIntervalSinceReferenceDate/timeInterval
                lineChartView.xAxis.axisMaximum = Date().timeIntervalSinceReferenceDate/timeInterval
                
                lineChartView.leftAxis.axisMinimum = 0
                lineChartView.leftAxis.axisMaximum = 10
                lineChartView.rightAxis.axisMinimum = 0
                lineChartView.rightAxis.axisMaximum = 10
            }
            
            lineChartView.data = data
            lineChartView.setVisibleXRange(minXRange: timePeriod, maxXRange: timePeriod)
            lineChartView.moveViewToX(entryData.last?.x ?? 0)
            lineChartView.animate(xAxisDuration: 0.5, yAxisDuration: 0.0)
            lineChartView.isHidden = false
            barChartView.isHidden = true
            
            lineChartView.xAxis.valueFormatter = DateValueFormatter(timeInterval: timeInterval, dateFormat: "MMM")
            lineChartView.xAxis.granularityEnabled = true
            lineChartView.marker = BalloonMarker(chartView: lineChartView, period: .month, color: ColorPallete.shared.darkGrey, font: UIFont.systemFont(ofSize: 18), textColor: ColorPallete.shared.almostWhite, insets: UIEdgeInsets(top: 8.0, left: 8.0, bottom: 8.0, right: 8.0))
        } else {
            var entryData: [BarChartDataEntry] = []
            
            for entry in period {
                if let entryDict = entry.dictionary, let meters = entry["meters"].float,
                   let dateString = entry["date"].string, let date = Date.dateFromJSONString(dateString) {
                    entryData.append(BarChartDataEntry(x: date.timeIntervalSinceReferenceDate/timeInterval, y: Double(meters.localizedMajorUnit), data: entryDict as NSDictionary))
                }
            }
            
            let ds1 = BarChartDataSet(values: entryData, label: "Rides")
            ds1.colors = [ColorPallete.shared.turquoise]
            ds1.drawValuesEnabled = false
            ds1.highlightColor = ColorPallete.shared.turquoise
            ds1.highlightLineWidth = 2.0
            let data = BarChartData(dataSet: ds1)
            
            if (entryData.count == 0 || (entryData.count == 1 && entryData.first?.y == 0)) {
                barChartView.xAxis.axisMinimum = Date().addingTimeInterval(-1 * timeInterval*timePeriod).timeIntervalSinceReferenceDate/timeInterval
                barChartView.xAxis.axisMaximum = Date().timeIntervalSinceReferenceDate/timeInterval
                
                barChartView.leftAxis.axisMinimum = 0
                barChartView.leftAxis.axisMaximum = 10
                barChartView.rightAxis.axisMinimum = 0
                barChartView.rightAxis.axisMaximum = 10
                
                seriesSegment.setEnabled(false, forSegmentAt: 0)
                seriesSegment.setEnabled(false, forSegmentAt: 1)
            }
            
            barChartView.data = data
            barChartView.setVisibleXRange(minXRange: timePeriod, maxXRange: timePeriod)
            barChartView.moveViewToX(entryData.last?.x ?? 0)
            barChartView.animate(xAxisDuration: 0.0, yAxisDuration: 0.5)
            barChartView.isHidden = false
            lineChartView.isHidden = true
            if seriesKey == "week" {
                barChartView.xAxis.granularityEnabled = true
                barChartView.xAxis.granularity = 4 // at most a label every 4 weeks
                barChartView.xAxis.valueFormatter = DateValueFormatter(timeInterval: timeInterval, dateFormat: "MMM")
                barChartView.marker = BalloonMarker(chartView: barChartView, period: .week, color: ColorPallete.shared.darkGrey, font: UIFont.systemFont(ofSize: 18), textColor: ColorPallete.shared.almostWhite, insets: UIEdgeInsets(top: 8.0, left: 12.0, bottom: 14.0, right: 12.0))
            } else {
                barChartView.xAxis.granularityEnabled = true
                barChartView.xAxis.granularity = 5 // at most a label every 5 days. For some reason >5 rounds up to 10 =/.
                barChartView.xAxis.valueFormatter = DateValueFormatter(timeInterval: timeInterval, dateFormat: "MMM d")
                barChartView.marker = BalloonMarker(chartView: barChartView, period: .day, color: ColorPallete.shared.darkGrey, font: UIFont.systemFont(ofSize: 18), textColor: ColorPallete.shared.almostWhite, insets: UIEdgeInsets(top: 8.0, left: 8.0, bottom: 8.0, right: 8.0))
            }
            
            
        }
    }
    
    @objc func bobbleChick() {
        CATransaction.begin()
        
        let shakeAnimation = CAKeyframeAnimation(keyPath: "transform")
        
        //let rotationOffsets = [CGFloat.pi, -CGFloat.pi_2, -0.2, 0.2, -0.2, 0.2, -0.2, 0.2, 0.0]
        shakeAnimation.values = [
            NSValue(caTransform3D:CATransform3DMakeRotation(10 * CGFloat(CGFloat.pi/180), 0, 0, -1)),
            NSValue(caTransform3D: CATransform3DMakeRotation(-10 * CGFloat(CGFloat.pi/180), 0, 0, 1)),
            NSValue(caTransform3D: CATransform3DMakeRotation(6 * CGFloat(CGFloat.pi/180), 0, 0, 1)),
            NSValue(caTransform3D: CATransform3DMakeRotation(-6 * CGFloat(CGFloat.pi/180), 0, 0, 1)),
            NSValue(caTransform3D: CATransform3DMakeRotation(2 * CGFloat(CGFloat.pi/180), 0, 0, 1)),
            NSValue(caTransform3D: CATransform3DMakeRotation(-2 * CGFloat(CGFloat.pi/180), 0, 0, 1))
        ]
        shakeAnimation.keyTimes = [0, 0.2, 0.4, 0.65, 0.8, 1]
        shakeAnimation.isAdditive = true
        shakeAnimation.duration = 0.6
        
        
        self.bobbleChickView.layer.add(shakeAnimation, forKey:"transform")
        
        CATransaction.commit()
    }
    
    func reloadRollups() {
        //        var rollupsKey = ""
        //        switch rollupsSegment.selectedSegmentIndex {
        //        case 0:
        //            rollupsKey = "thisyear"
        //        case 1:
        //            rollupsKey = "lastyear"
        //        case 2:
        //            rollupsKey = "lifetime"
        //        default:
        //            rollupsKey = "thisyear"
        //        }
        //
        if Trip.tripCount() == 0 {
            self.bobbleChickView.delay(0.2) {
                self.bobbleChick()
            }
            emptyTripsView.isHidden = false
            emptyTripsLabel.text = "Come back and check this out after your first ride!"
            
            return
        }
        
        emptyTripsView.isHidden = true
        //        rollupsSegment.setEnabled(true, forSegmentAt: 1)
        //        rollupsSegment.setEnabled(true, forSegmentAt: 2)
        
        //        if let lastyearStatsDict = rollupsJson["lastyear"]?.dictionary, let lastYearRides = lastyearStatsDict["rides"]?.int, lastYearRides == 0 {
        //            rollupsSegment.setEnabled(false, forSegmentAt: 1)
        //        }
        //
        //        let rollupsString = NSMutableAttributedString(string: "")
        //
        //        let paragraphStyle = NSMutableParagraphStyle()
        //        paragraphStyle.lineHeightMultiple = 1.2
        //        paragraphStyle.alignment = .left
        //
        //        let integerFormatter = NumberFormatter()
        //        integerFormatter.locale = Locale.current
        //        integerFormatter.numberStyle = .decimal
        //        integerFormatter.usesGroupingSeparator = true
        //        integerFormatter.maximumFractionDigits = 0
        //
        //        let font: UIFont = UIFont.boldSystemFont(ofSize: 18)
        //        let unitsFont: UIFont = UIFont.systemFont(ofSize: 18)
        //
        //        let valueAttributes: [NSAttributedString.Key: Any] = [NSAttributedString.Key.foregroundColor: ColorPallete.shared.darkGrey, NSAttributedString.Key.font: font, NSAttributedString.Key.paragraphStyle: paragraphStyle]
        //        let unitAttributes: [NSAttributedString.Key: Any] = [NSAttributedString.Key.foregroundColor: ColorPallete.shared.darkGrey, NSAttributedString.Key.font: unitsFont, NSAttributedString.Key.paragraphStyle: paragraphStyle]
        
        //        if let impressiveArray = statsDict["impressive"]?.array, impressiveArray.count == 2 {
        //            if let emoji = impressiveArray[0].string, let stat = impressiveArray[1].string {
        //                rollupsString.append(NSAttributedString(string: emoji, attributes: unitAttributes))
        //                rollupsString.append(NSAttributedString(string: " ", attributes: valueAttributes))
        //                rollupsString.append(NSAttributedString(string: stat, attributes: unitAttributes))
        //                rollupsString.append(NSAttributedString(string: "\n", attributes: unitAttributes))
        //            }
        //        }
        //
        //        if let longestRideStreakArray = statsDict["longest_ride_streak"]?.array, longestRideStreakArray.count == 2 {
        //            if let emoji = longestRideStreakArray[0].string, let stat = longestRideStreakArray[1].string {
        //                rollupsString.append(NSAttributedString(string: emoji, attributes: unitAttributes))
        //                rollupsString.append(NSAttributedString(string: " ", attributes: valueAttributes))
        //                rollupsString.append(NSAttributedString(string: stat, attributes: unitAttributes))
        //                rollupsString.append(NSAttributedString(string: "\n", attributes: unitAttributes))
        //            }
        //        }
        //
        //        if let rides = statsDict["rides"]?.int, let ridesString = integerFormatter.string(from: NSNumber(value: rides)) {
        //            rollupsString.append(NSAttributedString(string: ridesString, attributes: valueAttributes))
        //            rollupsString.append(NSAttributedString(string: " ", attributes: valueAttributes))
        //            rollupsString.append(NSAttributedString(string: rides == 1 ? "ride" : "rides", attributes: unitAttributes))
        //            rollupsString.append(NSAttributedString(string: "\n", attributes: unitAttributes))
        //        }
        
        //        if let meters = statsDict["meters"]?.float {
        //            let (distanceString, longUnits, _) = meters.distanceStrings(suppressFractionalUnits: true)
        //            rollupsString.append(NSAttributedString(string: distanceString, attributes: valueAttributes))
        //            rollupsString.append(NSAttributedString(string: " ", attributes: valueAttributes))
        //            rollupsString.append(NSAttributedString(string: longUnits, attributes: unitAttributes))
        //            rollupsString.append(NSAttributedString(string: "\n", attributes: unitAttributes))
        //        }
        //
        //        if let trophiesCount = statsDict["trophies"]?.int, let trophiesString = integerFormatter.string(from: NSNumber(value: trophiesCount)) {
        //            rollupsString.append(NSAttributedString(string: trophiesString, attributes: valueAttributes))
        //            rollupsString.append(NSAttributedString(string: " ", attributes: valueAttributes))
        //            rollupsString.append(NSAttributedString(string: trophiesCount == 1 ? "trophy" : "trophies", attributes: unitAttributes))
        //            rollupsString.append(NSAttributedString(string: "\n", attributes: unitAttributes))
        //
        //        }
        //
        //        if let grams = statsDict["co2_saved_grams"]?.float, let co2String = integerFormatter.string(from: NSNumber(value: grams/1000.0)) {
        //            rollupsString.append(NSAttributedString(string: co2String, attributes: valueAttributes))
        //            rollupsString.append(NSAttributedString(string: " ", attributes: valueAttributes))
        //            rollupsString.append(NSAttributedString(string: "kg CO2 saved", attributes: unitAttributes))
        //        }
        //
        //        rollupsLabel.attributedText = rollupsString
    }
    
    func calculatePieChartPieces() {
        let count = Trip.numberOfCycledTrips
        if (count >= 1) {
            let numCharts = 4
            let margin: CGFloat = 16
            let chartWidth = (self.view.frame.size.width - (CGFloat(numCharts + 1)) * margin)/CGFloat(numCharts)
            
            Profile.profile().updateCurrentRideStreakLength()
            
            if let currentStreakLength = Profile.profile().currentStreakLength?.intValue, currentStreakLength > 0 {
                if (Trip.bikeTripsToday() == nil) {
                    if (Date().isBeforeNoon()) {
                        self.rollupsLabel.text = String(format: "💗  Keep your %i day streak rolling", currentStreakLength)
                    } else {
                        self.rollupsLabel.text = String(format: "💔  Don't end your %i day streak!", currentStreakLength)
                    }
                } else {
                    if currentStreakLength == 1 {
                        if (Trip.bikeTripsToday() == nil) {
                            self.rollupsLabel.text = "🐣  You rode yesterday"
                        } else {
                            self.rollupsLabel.text = "🐣  You rode today"
                        }
                    } else if currentStreakLength == 2 {
                        if (Trip.bikeTripsToday() == nil) {
                            self.rollupsLabel.text = "💗  Ride today to start a ride streak!"
                        } else {
                            self.rollupsLabel.text = "💗  Ride tomorrow to start a ride streak"
                        }
                    } else {
                        self.rollupsLabel.text = String(format: "%@  %i day ride streak", Profile.profile().currentStreakJewel, currentStreakLength)
                    }
                }
            } else {
                self.rollupsLabel.text = "🐣  No rides today"
            }
        }
        
        
        let modeShareActivitiesDisplay: [ActivityType: [String: Any]] = [
            ActivityType.cycling: ["emoji":ActivityType.cycling.emoji, "color":ColorPallete.shared.turquoise],
            ActivityType.walking: ["emoji":ActivityType.walking.emoji, "color":ColorPallete.shared.burntSienna],
            ActivityType.automotive: ["emoji":ActivityType.automotive.emoji, "color":ColorPallete.shared.maximumYellowRed],
            ActivityType.running: ["emoji":ActivityType.running.emoji, "color":ColorPallete.shared.cardinal],
            ActivityType.rail: ["emoji":ActivityType.rail.emoji, "color":ColorPallete.shared.indigo],
            ActivityType.bus: ["emoji": ActivityType.bus.emoji, "color":ColorPallete.shared.deepBlue]
        ]
        var chartColors:[UIColor] = []
        
        var modeShareDataEntries: [PieChartDataEntry] = []
        let numAllTripsAllTime = CGFloat(Trip.tripCount())
        var smallModesFraction = CGFloat(0);
        // Add mode fractions only if they're greater than zero
        for (mode, displayDict) in modeShareActivitiesDisplay {
            
            let fraction = CGFloat(Trip.numberOfTripsForActivity(activity:mode))/numAllTripsAllTime
            if fraction > 0.06 {
                modeShareDataEntries.append(PieChartDataEntry(value:fraction, label:displayDict["emoji"] as! String))
                chartColors.append(displayDict["color"] as! UIColor)
            } else {
                smallModesFraction += fraction
            }
        }
        if smallModesFraction > 0 {
            // Add a slice of pie for everything that was less than 6%
            modeShareDataEntries.append(PieChartDataEntry(value:smallModesFraction, label:""))
            chartColors.append(ColorPallete.shared.rrPurple)
        }
        
        let modeShareDataSet = PieChartDataSet(values: modeShareDataEntries, label: "Mode Share")
        modeShareDataSet.sliceSpace = 2.0
        modeShareDataSet.selectionShift = 8
        modeShareDataSet.automaticallyDisableSliceSpacing = true
        modeShareDataSet.colors = chartColors
        modeShareDataSet.drawValuesEnabled = false
        let modeShareData = PieChartData(dataSet: modeShareDataSet)
        piechart1.data = modeShareData
    }
    
    func reloadPieChartData() {
        //        var rollupsKey = ""
        //        switch rollupsSegment.selectedSegmentIndex {
        //        case 0:
        //            rollupsKey = "thisyear"
        //        case 1:
        //            rollupsKey = "lastyear"
        //        case 2:
        //            rollupsKey = "lifetime"
        //        default:
        //            rollupsKey = "thisyear"
        //        }
        
        piechart1.highlightValue(x: -1, dataSetIndex: -1)
        piechart2.highlightValue(x: -1, dataSetIndex: -1)
        
        var entryData1: [PieChartDataEntry] = []
        let colors1: [UIColor] = [ColorPallete.shared.turquoise, ColorPallete.shared.burntSienna, ColorPallete.shared.maximumYellowRed, ColorPallete.shared.cardinal, ColorPallete.shared.indigo]
        
        var otherConditionsEntry: Double = 0
        //        if let conditionsJson = statsDict["conditions"]?.array {
        //            for entry in conditionsJson {
        //                if let fraction = entry["fraction"].double, let label = entry["label"].string, fraction > 0 {
        //                    if fraction > 0.06 {
        //                        let data = PieChartDataEntry(value: fraction, label: label)
        //                        entryData1.append(data)
        //                    } else {
        //                        otherConditionsEntry += fraction
        //                    }
        //                }
        //            }
        //        }
        
        if (otherConditionsEntry > 0) {
            let data = PieChartDataEntry(value: otherConditionsEntry, label: "")
            entryData1.append(data)
        }
        
        if (entryData1.count > 0) {
            let dataSet1 = PieChartDataSet(values: entryData1, label: "Weather")
            dataSet1.sliceSpace = 2.0
            dataSet1.selectionShift = 8
            dataSet1.automaticallyDisableSliceSpacing = true
            dataSet1.colors = colors1
            dataSet1.drawValuesEnabled = false
            
            let data1 = PieChartData(dataSet: dataSet1)
            piechart1.data = data1
        }
        
        var entryData2: [PieChartDataEntry] = []
        let colors2: [UIColor] = [ColorPallete.shared.turquoise, ColorPallete.shared.burntSienna, ColorPallete.shared.maximumYellowRed, ColorPallete.shared.cardinal, ColorPallete.shared.indigo]
        
        var otherModesEntry: Double = 0
        //        if let modeJson = statsDict["mode"]?.array {
        //            for entry in modeJson {
        //                if let fraction = entry["fraction"].double, let label = entry["label"].string, fraction > 0 {
        //                    if fraction > 0.06 {
        //                        let data = PieChartDataEntry(value: fraction, label: label)
        //                        entryData2.append(data)
        //                    } else {
        //                        otherModesEntry += fraction
        //                    }
        //                }
        //            }
        //        }
        
        if (otherModesEntry > 0) {
            let data = PieChartDataEntry(value: otherModesEntry, label: "")
            entryData2.append(data)
        }
        
        if (entryData2.count > 0) {
            let dataSet2 = PieChartDataSet(values: entryData2, label: "Mode-Share")
            dataSet2.sliceSpace = 2.0
            dataSet2.selectionShift = 8
            dataSet2.automaticallyDisableSliceSpacing = true
            dataSet2.colors = colors2
            dataSet2.drawValuesEnabled = false
            
            let data2 = PieChartData(dataSet: dataSet2)
            piechart2.data = data2
            
            piechart1.animate(xAxisDuration: 0.5, easingOption: .easeOutCirc)
            piechart2.animate(xAxisDuration: 0.5, easingOption: .easeOutCirc)
        }
    }
    
    private var selectedPieChart: PieChartView? = nil
    private var selectedEntry: ChartDataEntry? = nil
    
    @objc func chartValueSelected(_ chartView: ChartViewBase, entry: ChartDataEntry, highlight: Highlight) {
        if let pieView = chartView as? PieChartView, let fraction = entry.value(forKey:"value") as? Double {
            if let pieChart = self.selectedPieChart {
                // deselect any already selected piechart entries
                let previouslySelectedEntry = selectedEntry
                
                if (entry == previouslySelectedEntry) {
                    // tapping the already selected entry unselects it
                    pieChart.highlightValue(x: -1, dataSetIndex: -1)
                    return
                } else if (selectedPieChart != pieView) {
                    // tapping a different piechart clears the selection on the other one
                    pieChart.highlightValue(x: -1, dataSetIndex: -1)
                }
            }
            
            selectedPieChart = pieView
            selectedEntry = entry
            
            let percentFormatter = NumberFormatter()
            percentFormatter.numberStyle = .percent
            percentFormatter.maximumFractionDigits = 0
            percentFormatter.roundingMode = .up
            percentFormatter.multiplier = 100.0
            percentFormatter.percentSymbol = "% \nof trips"
            
            if let string = percentFormatter.string(from: NSNumber(value: fraction)) {
                let paragraphStyle = NSMutableParagraphStyle()
                paragraphStyle.alignment = .center
                
                let magicalScalingFactor: CGFloat = 0.063
                pieView.centerAttributedText = NSAttributedString(string: string, attributes: [NSAttributedString.Key.foregroundColor: ColorPallete.shared.darkGrey, NSAttributedString.Key.font: UIFont.boldSystemFont(ofSize: pieView.frame.width * magicalScalingFactor), NSAttributedString.Key.paragraphStyle: paragraphStyle])
            } else {
                pieView.centerText = nil
            }
        }
    }
    
    @objc func chartValueNothingSelected(_ chartView: ChartViewBase) {
        if let pieView = chartView as? PieChartView {
            if let pieChart = self.selectedPieChart {
                pieChart.highlightValue(nil)
                selectedEntry = nil
                selectedPieChart = nil
            }
            pieView.centerText = nil
        }
    }
}
