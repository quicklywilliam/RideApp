//
//  SetupPermissionsViewController.swift
//  Ride Report
//
//  Created by William Henderson on 1/19/15.
//  Copyright (c) 2015 Knock Softwae, Inc. All rights reserved.
//

import Foundation
import RouteRecorder
import Mixpanel
import UIImageColors

enum CurrentPermissionAsk {
    case askForNotifications
    case askedForNotifications
    case askForLocationWhenInUse
    case askedForLocationWhenInUse
    case askForLocationAlways
    case askedForLocationAlways
    case sayFinished
    case finished
}

var mixpanelAuthStatusMapping = [
    0: "notDetermined",
    1: "restricted",
    2: "denied",
    3: "authorizedAlways",
    4: "authorizedWhenInUse"
]


class SetupPermissionsViewController: SetupChildViewController {
    @IBOutlet weak var helperTextLabel : UILabel!
    @IBOutlet weak var notificationDetailsLabel: UILabel!
    @IBOutlet weak var emojiLabel: UILabel!
    
    private var currentPermissionsAsk: CurrentPermissionAsk = .askForLocationWhenInUse
    
    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        self.nextPermission()
    }
    
    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        
        NotificationCenter.default.removeObserver(self)
        
    }
    
    private func requestNotificationsPermission() {
        Mixpanel.mainInstance().track(event: "Started notifications permissions setup", properties:[
            "notificationAuthorizationStatus":String(describing:NotificationManager.lastAuthorizationStatus)
        ])
        self.helperTextLabel.delay(1.0) {
            NotificationManager.startup() { (status) in
                DispatchQueue.main.async {
                    Mixpanel.mainInstance().track(event: "Finished notifications permissions setup", properties:[
                        "notificationAuthorizationStatus":String(describing:NotificationManager.lastAuthorizationStatus)
                    ])
                    
                    if (status == .denied) {
                        let alertController = UIAlertController(title: "Notifications are disabled", message: "Ride App needs permission to send notifications to deliver trip reports to your lock screen.", preferredStyle: UIAlertController.Style.alert)
                        alertController.addAction(UIAlertAction(title: "Go to Notification Settings", style: UIAlertAction.Style.default) { (_) in
                            let url = URL(string: UIApplication.openSettingsURLString)
                            if url != nil && UIApplication.shared.canOpenURL(url!) {
                                NotificationCenter.default.addObserver(self, selector: #selector(SetupPermissionsViewController.appDidBecomeActiveAfterSendingUserToNotificationSettingsApp), name: UIApplication.didBecomeActiveNotification, object: nil)
                                UIApplication.shared.openURL(url!)
                            } else {
                                self.currentPermissionsAsk = .sayFinished
                                self.nextPermission()
                            }
                        })
                        alertController.addAction(UIAlertAction(title: "Disable Lock Screen Reports", style: UIAlertAction.Style.destructive) { (_) in
                            self.currentPermissionsAsk = .sayFinished
                            self.nextPermission()
                        })
                        self.present(alertController, animated: true, completion: nil)
                    } else {
                        self.currentPermissionsAsk = .sayFinished
                        self.nextPermission()
                    }
                }
            }
        }
    }
    
    private func requestWhenInUseLocationPermission() {
        let authStrValue = mixpanelAuthStatusMapping[Int(RouteManager.authorizationStatus().rawValue)]
        Mixpanel.mainInstance().track(event: "Started location when in use permissions setup", properties:[
            "locationAuthorizationStatus":authStrValue
        ])
        self.currentPermissionsAsk = .askedForLocationWhenInUse
        
        self.helperTextLabel.delay(0.5) {
            RouteRecorder.shared.routeManager.requestWhenInUseAuthorization() {
                let finalAuthStrValue = mixpanelAuthStatusMapping[Int(RouteManager.authorizationStatus().rawValue)]
                Mixpanel.mainInstance().track(event: "Finished location when in use permissions setup", properties:[
                    "locationAuthorizationStatus":finalAuthStrValue
                ])
                
                if (RouteManager.authorizationStatus() == .denied || RouteManager.authorizationStatus() == .restricted) {
                    self.askUserToCorrectLocationPermissions()
                } else {
                    self.currentPermissionsAsk = .askForLocationAlways
                    self.nextPermission()
                }
            }
        }
    }
    
    private func askUserToCorrectLocationPermissions() {
        let alertController = UIAlertController(title: "Ride App needs 'Always' location permssions", message: "Ride App uses your location in the background to automatically log your rides without you needing to launch the app. Your location is never shared.", preferredStyle: UIAlertController.Style.alert)
        alertController.addAction(UIAlertAction(title: "Change in Settings", style: UIAlertAction.Style.default) { (_) in
            let url = URL(string: UIApplication.openSettingsURLString)
            if url != nil && UIApplication.shared.canOpenURL(url!) {
                NotificationCenter.default.addObserver(self, selector: #selector(SetupPermissionsViewController.appDidBecomeActiveAfterSendingUserToLocationSettingsApp), name: UIApplication.didBecomeActiveNotification, object: nil)
                    UIApplication.shared.openURL(url!)
            } else {
                self.currentPermissionsAsk = .askForNotifications
                self.nextPermission()
            }
        })
        alertController.addAction(UIAlertAction(title: "Enable Ride Later", style: UIAlertAction.Style.destructive) { (_) in
            self.currentPermissionsAsk = .askForNotifications
            self.nextPermission()
        })
        self.present(alertController, animated: true, completion: nil)
    }
    
    @objc func appDidBecomeActiveAfterSendingUserToLocationSettingsApp() {
        NotificationCenter.default.removeObserver(self, name: UIApplication.didBecomeActiveNotification, object: nil)
        self.currentPermissionsAsk = .askForNotifications
        self.nextPermission()
    }
    
    @objc func appDidBecomeActiveAfterSendingUserToNotificationSettingsApp() {
        NotificationCenter.default.removeObserver(self, name: UIApplication.didBecomeActiveNotification, object: nil)
        self.currentPermissionsAsk = .sayFinished
        self.nextPermission()
    }
    
    private func requestAlwaysAllowLocationPermission() {
        let authStrValue = mixpanelAuthStatusMapping[Int(RouteManager.authorizationStatus().rawValue)]
        Mixpanel.mainInstance().track(event: "Started location always permissions setup", properties:[
            "locationAuthorizationStatus":authStrValue
        ])
        self.currentPermissionsAsk = .askedForLocationAlways
        
        self.helperTextLabel.delay(0.5) {
            RouteRecorder.shared.routeManager.requestAlwaysAllowAuthorization() {
                let finalAuthStrValue = mixpanelAuthStatusMapping[Int(RouteManager.authorizationStatus().rawValue)]
                Mixpanel.mainInstance().track(event: "Finished location always permissions setup", properties:[
                    "locationAuthorizationStatus":finalAuthStrValue
                ])
                
                if (RouteManager.authorizationStatus() == .denied || RouteManager.authorizationStatus() == .restricted || RouteManager.authorizationStatus() == .authorizedWhenInUse) {
                    self.askUserToCorrectLocationPermissions()
                } else {
                    self.currentPermissionsAsk = .askForNotifications
                    self.nextPermission()
                }
            }
        }
    }
    
    func nextPermission() {
        if self.currentPermissionsAsk == .askForLocationWhenInUse {
            let boldFontAttributes = [NSAttributedString.Key.font: UIFont.systemFont(ofSize: 16.0, weight: .bold)]
            let notificationAttributedString = NSMutableAttributedString(string: "We need you to tap ")
            let boldString = NSAttributedString(string: "‘Allow While Using App’", attributes: boldFontAttributes)
            notificationAttributedString.append(boldString)
            notificationAttributedString.append(NSAttributedString(string:"."))
            self.helperTextLabel.attributedText = notificationAttributedString
            self.notificationDetailsLabel.text = "Ride App uses your location to log your bike rides. Your precise location never leaves your phone."
            self.emojiLabel.text = "🛰"
            
            if RouteManager.authorizationStatus() != .authorizedWhenInUse {
                self.requestWhenInUseLocationPermission()
            } else {
                self.currentPermissionsAsk = .askForLocationAlways
                self.nextPermission()
            }
        }
        else if self.currentPermissionsAsk == .askForLocationAlways {
            let boldFontAttributes = [NSAttributedString.Key.font: UIFont.systemFont(ofSize: 16.0, weight: .bold)]
            let notificationAttributedString = NSMutableAttributedString(string: "We need you to tap ")
            let boldString = NSAttributedString(string: "‘Change to Always Allow’", attributes: boldFontAttributes)
            notificationAttributedString.append(boldString)
            notificationAttributedString.append(NSAttributedString(string:"."))
            self.helperTextLabel.attributedText = notificationAttributedString
            self.notificationDetailsLabel.text = "Ride App needs to access your location in the background to automatically detect your bike rides."
            self.emojiLabel.text = "🤖"
            
            if RouteManager.authorizationStatus() != .authorizedAlways {
                self.requestAlwaysAllowLocationPermission()
            } else {
                self.currentPermissionsAsk = .askForNotifications
                self.nextPermission()
            }
        }
        else if self.currentPermissionsAsk == .askForNotifications {
            NotificationManager.updateAuthorizationStatus() {
                DispatchQueue.main.async {
                    if NotificationManager.lastAuthorizationStatus != .authorized &&
                        NotificationManager.lastAuthorizationStatus != .authorizedAlertsDenied {
                        self.notificationDetailsLabel.delay(0.3) {
                            let boldFontAttributes = [NSAttributedString.Key.font: UIFont.systemFont(ofSize: 16.0, weight: .bold)]
                            let notificationAttributedString = NSMutableAttributedString(string: "When you end your ride, we’ll push an ")
                            let boldString = NSAttributedString(string: "automatic ride summary.", attributes: boldFontAttributes)
                            notificationAttributedString.append(boldString)
                            notificationAttributedString.append(NSAttributedString(string:" That's it."))
                            self.notificationDetailsLabel.attributedText = notificationAttributedString
                            
                            self.helperTextLabel.text = ""
                            
                            self.emojiLabel.text = "🛎"
                            self.notificationDetailsLabel.popIn()
                            self.helperTextLabel.popIn()
                            self.requestNotificationsPermission()
                        }
                        
                    } else {
                        self.currentPermissionsAsk = .sayFinished // location permission is not needed, for now
                        self.nextPermission()
                    }
                }
            }
        } else if self.currentPermissionsAsk == .sayFinished {
            self.currentPermissionsAsk = .finished
        
            
            self.notificationDetailsLabel.delay(1.0) {
                self.notificationDetailsLabel.fadeOut()
                self.parentSetupViewController?.nextPage(sender: self, userInfo: nil, skipInterval: 0)
            }
        }
    }
    
    @IBAction func tappedDoneButton(_ sender: AnyObject) {
        let skipInterval = 0
        
        self.parentSetupViewController?.nextPage(sender: self, userInfo: nil, skipInterval: skipInterval)
    }
    
    @IBAction func tappedDoItButton(_ sender: AnyObject) {
        self.nextPermission()
    }
}
