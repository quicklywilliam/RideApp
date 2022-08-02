//
//  TripSummaryViewController.swift
//  Ride Report
//
//  Created by William Henderson on 10/03/16.
//  Copyright (c) 2016 Knock Softwae, Inc. All rights reserved.
//

import Foundation
import CoreData
import RouteRecorder
import CocoaLumberjack
import Alamofire
import CoreLocation
import UIImageColors
import UIKit

class TripSummaryViewController: UIViewController, RideSummaryViewDelegate {
    @IBOutlet weak var stackView: UIStackView!
    
    @IBOutlet weak var grabberBarView: UIView!
    @IBOutlet weak var modeSelectorView: ModeSelectorView!
    @IBOutlet weak var rideSummaryView: RideSummaryView!
    
    @IBOutlet weak var changeModeLabel: UILabel!
    @IBOutlet weak var buttonsView: UIView!
    @IBOutlet weak var statsView: UIView!
    @IBOutlet weak var statsView2: UIView!
    
    @IBOutlet weak var weatherLabel: UILabel!
    @IBOutlet weak var carbonLabel: UILabel!
    @IBOutlet weak var durationLabel: UILabel!
    @IBOutlet weak var avgSpeedLabel: UILabel!
    
    private var blurEffect: UIBlurEffect!
    private var visualEffect: UIVisualEffectView!
    private var bluredView: UIVisualEffectView!
    
    private var timeFormatter : DateFormatter!
    private var dateFormatter : DateFormatter!
    
    var maxY: CGFloat {
        get {
            guard buttonsView != nil else {
                return 0
            }
            
            if let trip = self.selectedTrip, trip.activityType.isMicroMobilityVehicleMode {
                return statsView2.frame.maxY
            }
            
            return buttonsView.frame.maxY
        }
    }
    
    var minY: CGFloat {
        get {
            guard rideSummaryView != nil else {
                return 0
            }
            // The lowest we want this view to descend is just enough so the mode shift selection is visible
            return buttonsView.frame.maxY
        }
    }

    var peakY: CGFloat {
        get {
            guard rideSummaryView != nil else {
                return 0
            }
            
            if let trip = self.selectedTrip, trip.isInProgress {
                return rideSummaryView.frame.maxY
            }
            return buttonsView.frame.maxY
        }
    }
    
    var selectedTrip : Trip! {
        didSet {
            if (self.selectedTrip != nil) {
                reloadUI()
            }
        }
    }
    
    override func viewDidLoad() {
        super.viewDidLoad()
        
        self.rideSummaryView.delegate = self
        self.view.translatesAutoresizingMaskIntoConstraints = false
        
        grabberBarView.layer.cornerRadius = 3
        grabberBarView.clipsToBounds = true
        
        self.dateFormatter = DateFormatter()
        self.dateFormatter.locale = Locale.current
        self.dateFormatter.dateFormat = "MMM d"
        
        self.timeFormatter = DateFormatter()
        self.timeFormatter.locale = Locale.current
        self.timeFormatter.dateFormat = "h:mm a"
        
        self.modeSelectorView.isHidden = false
        
        self.view.backgroundColor = UIColor.white

    }
    
    override func viewDidLayoutSubviews() {
      super.viewDidLayoutSubviews()
        let targetSize = CGSize(width: self.stackView.frame.size.width, height: self.stackView.frame.size.height)
        self.preferredContentSize = self.stackView.systemLayoutSizeFitting(targetSize)
    }
    
    func reloadUI() {
        self.changeModeLabel.text = "This trip was a " + self.selectedTrip.activityType.noun.lowercased() + "."
//        if (!modeSelectorView.isHidden) {
//            // dont reload the UI if the user is currently picking a mode
//            return
//        }
//
        if self.selectedTrip.isInProgress {
            if (rideSummaryView.tripLength != self.selectedTrip.length) {
                rideSummaryView.setTripSummary(tripLength: self.selectedTrip.length, description: String(format: "Trip started at %@.", self.selectedTrip.timeString()))
                rideSummaryView.setTrophies([])
            }
        } else {
            var trophyDicts: [[String: Any]] = []
            for element in self.selectedTrip.tripTrophies {
                if let trophy = element as? TripTrophy {
                    var trophyDict: [String: Any] = [:]
                    trophyDict["object"] = trophy
                    trophyDict["trophy_uuid"] = trophy.trophyUUID
                    trophyDict["icon_url_string"] = trophy.iconURLString
                    trophyDict["emoji"] = trophy.displayEmoji
                    trophyDict["description"] = trophy.descriptionText
                    trophyDicts.append(trophyDict)
                }
            }
            rideSummaryView.setTripSummary(tripLength: self.selectedTrip.length, description: self.selectedTrip.displayStringWithTime())
            rideSummaryView.setTrophies(trophyDicts, animated: true)
        }
        
//        if (self.selectedTrip != nil) {
//            let trip = self.selectedTrip
//
//            self.changeModeLabel.isHidden = false
//
            if self.selectedTrip.activityType.isMicroMobilityVehicleMode {
                durationLabel.text = self.selectedTrip.duration().intervalString
                weatherLabel.text = self.selectedTrip.weatherString()

                if let movingSpeed = self.selectedTrip.movingSpeed {
                    avgSpeedLabel.text = CLLocationSpeed(movingSpeed.doubleValue).string
                } else {
                    avgSpeedLabel.text = "--"
                }

                carbonLabel.text = String(format: "%.1fkg", (self.selectedTrip.length.miles * 404)/1000)

                statsView.isHidden = false
                statsView2.isHidden = false
            } else {
                statsView.isHidden = true
                statsView2.isHidden = true
            }
            
//
//            let noun = (trip?.activityType.noun)! + "?"
//            let vowels: [Character] = ["a", "e", "i", "o", "u"]
//            let prefixString = vowels.contains(noun.lowercased().first ?? Character("")) ? "Not an " : "Not a "
//
//            self.changeModeButton.setTitle(prefixString + noun, for: UIControl.State())
 //       }
    }
    
    func createBackgroundViewIfNeeded(){
        guard self.bluredView == nil else {
            return
        }
        
        blurEffect = UIBlurEffect.init(style: .light)
        visualEffect = UIVisualEffectView.init(effect: blurEffect)
        bluredView = UIVisualEffectView.init(effect: blurEffect)
        bluredView.contentView.addSubview(visualEffect)
        
        visualEffect.frame = UIScreen.main.bounds
        bluredView.frame = UIScreen.main.bounds
        
        view.insertSubview(bluredView, at: 0)
    }
    
    //
    // MARK: - UIVIewController
    //

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        self.navigationController?.interactivePopGestureRecognizer?.isEnabled = false
        
        if let tabBarController = self.parent?.tabBarController as? RideReportTabBarController {
            if !tabBarController.popupView.isHidden {
                tabBarController.popupView.fadeOut()
            }
        }
        
        //createBackgroundViewIfNeeded()
    }
    
    override func viewDidAppear(_ animated: Bool) {
        NotificationCenter.default.addObserver(forName: NSNotification.Name.NSManagedObjectContextObjectsDidChange, object: CoreDataManager.shared.managedObjectContext, queue: nil) {[weak self] (notification) -> Void in
            guard let strongSelf = self else {
                return
            }
            
            guard strongSelf.selectedTrip != nil else {
                return
            }
            
            if let updatedObjects = notification.userInfo?[NSUpdatedObjectsKey] as? NSSet {
                if updatedObjects.contains(strongSelf.selectedTrip) {
                    let trip = strongSelf.selectedTrip
                    strongSelf.selectedTrip = trip
                }
            }
            
            if let deletedObjects = notification.userInfo?[NSDeletedObjectsKey] as? NSSet {
                if deletedObjects.contains(strongSelf.selectedTrip) {
                    strongSelf.selectedTrip = nil
                }
            }
        }
        for (index, mode) in self.modeSelectorView.shownModes.enumerated() {
            if mode == self.selectedTrip?.activityType {
                self.modeSelectorView.selectedSegmentIndex = index
            }
            
        }
    }
    
    override func viewDidDisappear(_ animated: Bool) {
        super.viewDidDisappear(animated)
        
        NotificationCenter.default.removeObserver(self)
        
    }
    
    
    //
    // MARK: - UI Actions
    //

    @IBAction func selectedNewMode(_: AnyObject) {
        self.didSelectMode()
    }
    
    private func didSelectMode() {
        let mode = self.modeSelectorView.selectedMode
        if let selectedTrip = self.selectedTrip {
            if mode != selectedTrip.activityType {
                self.selectedTrip.activityType = self.modeSelectorView.selectedMode
            }
            AppAPIClient.shared.reclassifyTrip(self.selectedTrip)
            CoreDataManager.shared.saveContext()
            self.changeModeLabel.text = "This trip was a " + self.selectedTrip.activityType.noun.lowercased() + "."
        }
    }
    
    func didTapTrophy(withAssociatedObject object: Any) {
        self.presentFailureAlert()
    }
    
    func presentFailureAlert(message: String = "Your reward could not be loaded. Please check that you are connected to the internet and try again.") {
        let alertController = UIAlertController(title: nil, message: message, preferredStyle: UIAlertController.Style.alert)
        alertController.addAction(UIAlertAction(title: "Darn", style: UIAlertAction.Style.cancel, handler: nil))
        self.present(alertController, animated: true, completion: nil)
    }

}
