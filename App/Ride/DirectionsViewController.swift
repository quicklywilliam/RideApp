//
//  DirectionsViewController.swift
//  Ride Report
//
//  Created by William Henderson on 12/16/14.
//  Copyright (c) 2014 Knock Softwae, Inc. All rights reserved.
//

import Foundation
import CoreData
import RouteRecorder
import CoreLocation

class PassthroughView: UIView {
    override func hitTest(_ point: CGPoint, with event: UIEvent?) -> UIView? {
        let view = super.hitTest(point, with: event)
        return view == self ? nil : view
    }
}

class DirectionsViewController: UIViewController, RideNotificationViewDelegate {
    @IBOutlet weak var counter: RCounter!
    @IBOutlet weak var mapInfoToolBar: UIView!
    @IBOutlet weak var legendContainerView: PassthroughView!

    @IBOutlet weak var mapInfoText: UILabel!
    @IBOutlet weak var counterText: UILabel!
    
    var mapInfoIsDismissed : Bool = false
    var targetLegendHeight: CGFloat = 0
    var panThreshold: CGFloat = 0
    
    private var timeFormatter : DateFormatter!
    private var dateFormatter : DateFormatter!
    private var counterTimer : Timer?
    
    weak var mapViewController: MapViewController! = nil
    weak var legendViewController: LegendViewController! = nil
    
    override func viewDidLoad() {
        super.viewDidLoad()
        
        for viewController in self.childViewControllers {
            if (viewController.isKind(of: MapViewController.self)) {
                self.mapViewController = viewController as! MapViewController
                if let loc = RouteRecorder.shared.locationManager.location {
                    self.mapViewController.mapView.setCenter(loc.coordinate, zoomLevel: 14, animated: false)
                } else {
                    self.mapViewController.mapView.setCenter(CLLocationCoordinate2DMake(45.5215907, -122.654937), zoomLevel: 14, animated: false)
                }
                self.mapViewController.mapView.userTrackingMode = .follow
                self.mapViewController.mapView.showsUserLocation = true
            }
            else if (viewController.isKind(of: LegendViewController.self)) {
                self.legendViewController = viewController as! LegendViewController
            }
        }
        
        self.dateFormatter = DateFormatter()
        self.dateFormatter.locale = Locale.current
        self.dateFormatter.dateFormat = "MMM d"
        
        self.timeFormatter = DateFormatter()
        self.timeFormatter.locale = Locale.current
        self.timeFormatter.dateFormat = "h:mm a"
        
        // not sure why this is needed
        self.mapInfoToolBar.removeFromSuperview()
        
        let gesture = UIPanGestureRecognizer.init(target: self, action: #selector(DirectionsViewController.panGesture))
        self.legendViewController.view.addGestureRecognizer(gesture)
    }
    
    
    @objc func panGesture(_ recognizer: UIPanGestureRecognizer) {
        guard let legendContainerView = self.legendContainerView else {
            return
        }
        
        let notCollapsedThreshold = self.legendViewController.expandedView.frame.height + self.legendViewController.grabberBarView.frame.size.height
        let partiallyCollapsedThreshold = self.legendViewController.collapsedView.frame.height + self.legendViewController.grabberBarView.frame.size.height
        let fullyCollapsedThreshold = self.legendViewController.grabberBarView.frame.size.height
        
        let translation = recognizer.translation(in: self.view)
        
        let velocity = recognizer.velocity(in: legendContainerView)
        let speedConst: CGFloat = 300
        var duration =  velocity.y < 0 ? Double(speedConst / -velocity.y) : Double(speedConst / velocity.y )
        duration = min(duration, 0.3)
        if recognizer.state == .began {
            if velocity.y < 0.0 && self.legendViewController.collapseLevel == .partiallyCollapsed {
                self.legendViewController.collapseLevel = .notCollapsed
                self.targetLegendHeight = notCollapsedThreshold
            }
            else if velocity.y < 0.0 && self.legendViewController.collapseLevel == .fullyCollapsed {
                self.legendViewController.collapseLevel = .partiallyCollapsed
                self.targetLegendHeight = partiallyCollapsedThreshold
            }
            else if velocity.y > 0.0 && self.legendViewController.collapseLevel == .notCollapsed {
                self.legendViewController.collapseLevel = .partiallyCollapsed
                self.targetLegendHeight = partiallyCollapsedThreshold
            }
            else if velocity.y > 0.0 && self.legendViewController.collapseLevel == .partiallyCollapsed {
                self.legendViewController.collapseLevel = .fullyCollapsed
                self.targetLegendHeight = fullyCollapsedThreshold
            }
            print("HEIGHT: \(self.targetLegendHeight), center: \(self.legendViewController.view.center)")
        }
        else if recognizer.state == .changed {
            // If we've passed the mid threshold in either direction and are still panning, continue expanding/collapsing the view 
            var minY = self.view.frame.maxY - self.targetLegendHeight - (self.tabBarController?.tabBar.frame.size.height ?? 0)
            if self.targetLegendHeight == partiallyCollapsedThreshold && self.legendViewController.view.frame.minY >=  minY && translation.y > 0 {
                self.legendViewController.collapseLevel = .fullyCollapsed
                self.targetLegendHeight = fullyCollapsedThreshold
            }
            else if self.targetLegendHeight == partiallyCollapsedThreshold && (self.legendViewController.view.frame.minY <=  minY && translation.y < 0) {
                self.legendViewController.collapseLevel = .notCollapsed
                self.targetLegendHeight = notCollapsedThreshold
            }
            minY = self.view.frame.maxY - self.targetLegendHeight - (self.tabBarController?.tabBar.frame.size.height ?? 0)
            if (self.legendViewController.view.frame.minY < minY && translation.y > 0.0) || (self.legendViewController.view.frame.minY > minY && translation.y < 0.0) {
                print("Translation: \(translation), minY: \(minY), view min y: \(self.legendViewController.view.frame.minY), center: \(self.legendViewController.view.center)")
                let currentCenter = self.legendViewController.view.center
                self.legendViewController.view.center = CGPoint(x: currentCenter.x, y: currentCenter.y + translation.y)
            }
            recognizer.setTranslation(CGPoint.zero, in: self.legendViewController.view)
        }
        else if recognizer.state == .ended {
            // If the user stopped the pan early, bring the legend up to the appropriate height
            let yPosition = self.view.frame.maxY - (self.tabBarController?.tabBar.frame.size.height ?? 0) - self.targetLegendHeight
            let currentCenter = self.legendViewController.view.center
            print("NEW CENTER: \(yPosition)")
            UIView.animate(withDuration: duration) {
                self.legendViewController.view.frame = CGRect(x: 0, y: yPosition, width: self.view.frame.size.width, height: self.legendViewController.view.frame.size.height)
            }
        }
        
    }
        
//        let minY = self.view.frame.size.height - legendContainerView.frame.maxY
//        let maxY = self.view.frame.size.height - legendContainerView.frame.minY
//
//        let locY = (legendContainerView.center.y + translation.y) - legendContainerView.frame.height/2.0
//        if (locY <= maxY) && (locY >= minY) {
//            let feedbackBufferHeight: CGFloat = 10
//            if (locY < maxY - feedbackBufferHeight && locY > minY + feedbackBufferHeight) {
//                //hasGivenFeedbackForReachedThreshold = false
//            }
//            legendContainerView.center = CGPoint(x: legendContainerView.center.x, y: legendContainerView.center.y + translation.y)
//            recognizer.setTranslation(CGPoint.zero, in: self.view)
//        } else {
////            if (!hasGivenFeedbackForReachedThreshold) {
////                hasGivenFeedbackForReachedThreshold = true
////                if #available(iOS 10.0, *) {
////                    if let feedbackGenerator = self.feedbackGenerator as? UIImpactFeedbackGenerator {
////                        feedbackGenerator.impactOccurred()
////                    }
////                }
////            }
//        }
//
//        if recognizer.state == .ended {
//            let speedConst: CGFloat = 300
//            var duration =  velocity.y < 0 ? Double(speedConst / -velocity.y) : Double(speedConst / velocity.y )
//
//            duration = min(duration, 0.3)
//
//            UIView.animate(withDuration: duration, animations: {
//                if  velocity.y >= 0 {
//                    legendContainerView.frame = CGRect(x: 0, y: maxY, width: legendContainerView.frame.width, height: legendContainerView.frame.height)
//                } else {
//                    legendContainerView.frame = CGRect(x: 0, y: minY, width: legendContainerView.frame.width, height: legendContainerView.frame.height)
//                }
//            }, completion: { (didComplete) in
//
////                if (didComplete && !self.hasGivenFeedbackForReachedThreshold) {
////                    self.hasGivenFeedbackForReachedThreshold = true
////                    if #available(iOS 10.0, *) {
////                        if let feedbackGenerator = self.feedbackGenerator as? UIImpactFeedbackGenerator {
////                            feedbackGenerator.impactOccurred()
////                        }
////                    }
////                }
////                self.hasGivenFeedbackForReachedThreshold = true
//            })
//        }
//    }
    
    //
    // MARK: - UIVIewController
    //
    
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        
        self.reloadMapInfoToolBar()

        NotificationCenter.default.addObserver(forName: NSNotification.Name(rawValue: "RideReportAPIClientAccountStatusDidGetArea"), object: nil, queue: nil) {[weak self] (notif) -> Void in
            guard let strongSelf = self else {
                return
            }
            strongSelf.reloadMapInfoToolBar()
        }
        
        let legendHeight = self.legendViewController.collapsedView.frame.size.height + self.legendViewController.grabberBarView.frame.size.height
        self.legendContainerView.frame = CGRect(x: 0, y: self.view.frame.maxY - 44 - legendHeight, width: self.legendContainerView.frame.size.width, height: legendHeight)
    }

    override func viewDidDisappear(_ animated: Bool) {
        super.viewDidDisappear(animated)
        
        if let timer = self.counterTimer {
            timer.invalidate()
            self.counterTimer = nil
        }
        
        NotificationCenter.default.removeObserver(self)
    }
    
    func showMapInfo() {
        DispatchQueue.main.asyncAfter(deadline: DispatchTime.now() + Double(Int64(0.2 * Double(NSEC_PER_SEC))) / Double(NSEC_PER_SEC)) { [weak self] in
            guard let strongSelf = self else {
                return
            }
            
            strongSelf.mapViewController.mapView.attributionButton.sendActions(for: UIControlEvents.touchUpInside)
        }
    }
    
    //
    // MARK: - UI Actions
    //
    
    @IBAction func showHideMapInfo(_ sender: AnyObject) {
        self.mapInfoIsDismissed = !self.mapInfoIsDismissed
        self.reloadMapInfoToolBar()
    }
    
    @IBAction func showRides(_ sender: AnyObject) {
        self.navigationController?.dismiss(animated: true, completion: nil)
    }
    
    
    private func reloadMapInfoToolBar() {
        if let timer = self.counterTimer {
            timer.invalidate()
            self.counterTimer = nil
        }
        
        if (!self.mapInfoIsDismissed) {
            self.mapInfoToolBar.isHidden = false
            
            switch RideReportAPIClient.shared.area {
            case .unknown:
                self.mapInfoToolBar.isHidden = true
            case .nonArea:
                self.counter.isHidden = true
                self.counterText.isHidden = true
                
                self.mapInfoText.text = String(format: "Ride Report doesn't have enough trips to show a map in your area. Every ride you take get us closer!")
            case .area(let name, let count, _, let launched) where count < 1000 && !launched:
                self.counter.isHidden = true
                self.counterText.isHidden = true
                
                self.mapInfoText.text = String(format: "Ride Report doesn't have enough trips to show a map in %@. Every ride you take get us closer!", name)
            case .area(let name, let meters, let metersPerHour, let launched):
                self.counter.isHidden = false
                self.counterText.isHidden = false
                
                let milesOrKm = Meters(meters).localizedMajorUnit
                let milesOrKmPerHour = Meters(metersPerHour).localizedMajorUnit
                let isMiles = (milesOrKm == Meters(meters).miles)
                let duration = 3600.0/Double(Int(milesOrKmPerHour))
                
                self.counter.update(UInt(milesOrKm) - 1, animate: false)
                self.counter.animationDuration = duration - 0.1
                
                DispatchQueue.main.asyncAfter(deadline: .now() + 1, execute: { [weak self] in
                    guard let strongSelf = self else {
                        return
                    }
                    strongSelf.counter.update(UInt(milesOrKm), animate: true) //animate in the first mile
                })
                
                self.counterTimer = Timer.scheduledTimer(timeInterval: duration, target: self.counter, selector: #selector(RCounter.incrementCounter as (RCounter) -> () -> Void), userInfo: nil, repeats: true)
                self.counterText.text = String(format: "%@ Biked in %@", isMiles ? "Miles" : "KM", name)

                if (launched) {
                    self.mapInfoText.text = String(format: "Map shows average ratings from %@ riders. Comfortable routes are green, stressful routes are red.", name)
                }  else {
                    self.mapInfoText.text = String(format: "Ride Report doesn't have enough trips to show a map in %@. Every ride you take get us closer!", name)
                }
            }
        } else {
            self.mapInfoToolBar.isHidden = true
        }
    }
}
