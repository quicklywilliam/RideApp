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

class DirectionsViewController: UIViewController, RideNotificationViewDelegate {
    @IBOutlet weak var counter: RCounter!
    @IBOutlet weak var mapInfoToolBar: UIView!
    @IBOutlet weak var mapContainerView: UIView!

    @IBOutlet weak var mapInfoText: UILabel!
    @IBOutlet weak var counterText: UILabel!
    
    var mapInfoIsDismissed : Bool = false
    
    private var timeFormatter : DateFormatter!
    private var dateFormatter : DateFormatter!
    private var counterTimer : Timer?
    
    weak var mapViewController: MapViewController! = nil
    
    override func viewDidLoad() {
        super.viewDidLoad()
        
        self.reloadMap()
        
        self.mapViewController.mapView.userTrackingMode = .follow
        self.mapViewController.mapView.showsUserLocation = true
        
        self.dateFormatter = DateFormatter()
        self.dateFormatter.locale = Locale.current
        self.dateFormatter.dateFormat = "MMM d"
        
        self.timeFormatter = DateFormatter()
        self.timeFormatter.locale = Locale.current
        self.timeFormatter.dateFormat = "h:mm a"
        
        let statusBarView = UIView(frame: CGRect(x:0, y:0, width:view.frame.size.width, height: UIApplication.shared.statusBarFrame.height))
        let blurEffect = UIBlurEffect(style: .light)
        let blurEffectView = UIVisualEffectView(effect: blurEffect)
        blurEffectView.frame = statusBarView.bounds
        blurEffectView.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        statusBarView.addSubview(blurEffectView)
        view.addSubview(statusBarView)
        
        NotificationCenter.default.addObserver(forName: NSNotification.Name(rawValue: NotificationConstants.ReloadMap), object: nil, queue: nil) {[weak self] (notif) -> Void in
            self?.reloadMap()
        }
    }
    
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
    
    private func reloadMap() {
        if self.mapViewController != nil && self.mapViewController.childViewControllers.contains(self.mapViewController) {
            self.mapViewController.removeFromParentViewController()
            self.mapViewController.view.removeFromSuperview()
        }
        
        var newMapViewController: MapViewController?
        let storyboard = UIStoryboard(name: "Maps", bundle: nil)
        var nycServiceAreaOverride = false
        if let serviceAreaOverride = UserDefaults.standard.value(forKey: UserDefaultsConstants.ServiceAreaOverride) as? String, serviceAreaOverride == "New York Metro" {
            nycServiceAreaOverride = true
        }
        if( Profile.profile().featureFlags.contains(FeatureFlagConstants.NYCMap) || nycServiceAreaOverride ) {
            newMapViewController = storyboard.instantiateViewController(withIdentifier: "nycMapViewController") as? NYCMapViewController
            self.mapInfoIsDismissed = true
            self.edgesForExtendedLayout = []
            
        }
        else {
            newMapViewController = storyboard.instantiateViewController(withIdentifier: "stressMapViewController") as? StressMapViewController
            self.mapInfoIsDismissed = false
        
            // not sure why this is needed
            self.view.bringSubview(toFront: self.mapInfoToolBar)
            self.edgesForExtendedLayout = .bottom
        }
        if let newMap = newMapViewController, (self.mapViewController == nil || newMap.classForCoder != self.mapViewController.classForCoder) {
            self.mapViewController = newMap
            self.addChildViewController(self.mapViewController)
            self.mapContainerView.addSubview(self.mapViewController.view)
            self.mapViewController.view.frame = self.mapContainerView.frame
            self.mapViewController.didMove(toParentViewController: self)
            self.reloadMapInfoToolBar()
        }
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
                
                self.mapInfoText.text = String(format: "Ride doesn't have enough trips to show a map in your area. Every ride you take get us closer!")
            case .area(let name, let count, _, let launched) where count < 1000 && !launched:
                self.counter.isHidden = true
                self.counterText.isHidden = true
                
                self.mapInfoText.text = String(format: "Ride doesn't have enough trips to show a map in %@. Every ride you take get us closer!", name)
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
                    self.mapInfoText.text = String(format: "Ride doesn't have enough trips to show a map in %@. Every ride you take get us closer!", name)
                }
            }
        } else {
            self.mapInfoToolBar.isHidden = true
        }
    }
}
