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
    case askForLocations
    case askedForLocations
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
    
    private var currentPermissionsAsk: CurrentPermissionAsk = .askForLocations
    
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
                    let completionBlock = { [weak self] in
                        guard let strongSelf = self else {
                            return
                        }
                        Mixpanel.mainInstance().track(event: "Finished notifications permissions setup", properties:[
                            "notificationAuthorizationStatus":String(describing:NotificationManager.lastAuthorizationStatus)
                        ])
                        strongSelf.currentPermissionsAsk = .sayFinished
                        strongSelf.nextPermission()
                    }
                    
                    if (status == .denied) {
                        let alertController = UIAlertController(title: "Notifications are disabled", message: "Ride needs permission to send notifications to deliver trip reports to your lock screen.", preferredStyle: UIAlertController.Style.alert)
                        alertController.addAction(UIAlertAction(title: "Go to Notification Settings", style: UIAlertAction.Style.default) { (_) in
                            let url = URL(string: UIApplication.openSettingsURLString)
                            if url != nil && UIApplication.shared.canOpenURL(url!) {
                                UIApplication.shared.openURL(url!)
                            }
                            DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
                                completionBlock()
                            }
                        })
                        alertController.addAction(UIAlertAction(title: "Disable Lock Screen Reports", style: UIAlertAction.Style.destructive) { (_) in
                            completionBlock()
                        })
                        self.present(alertController, animated: true, completion: nil)
                    } else {
                        completionBlock()
                    }
                }
            }
        }
    }
    
    private func requestLocationsPermission() {
        let authStrValue = mixpanelAuthStatusMapping[Int(RouteManager.authorizationStatus().rawValue)]
        Mixpanel.mainInstance().track(event: "Started locations permissions setup", properties:[
            "locationAuthorizationStatus":authStrValue
        ])
        self.currentPermissionsAsk = .askedForLocations
        
        self.helperTextLabel.delay(1.5) {
            RouteRecorder.shared.routeManager.startup(false) {
                let completionBlock = { [weak self] in
                    guard let strongSelf = self else {
                        return
                    }
                    
                    let finalAuthStrValue = mixpanelAuthStatusMapping[Int(RouteManager.authorizationStatus().rawValue)]
                    Mixpanel.mainInstance().track(event: "Finished locations permissions setup", properties:[
                        "locationAuthorizationStatus":finalAuthStrValue
                    ])
                    strongSelf.currentPermissionsAsk = .askForNotifications
                    strongSelf.nextPermission()
                }
                
                if (RouteManager.authorizationStatus() == .denied || RouteManager.authorizationStatus() == .restricted) {
                    let alertController = UIAlertController(title: "Location Services are disabled", message: "In order to log your bike trips automatically, Ride needs permission to use your locations. We promise not to drain your battery!", preferredStyle: UIAlertController.Style.alert)
                    alertController.addAction(UIAlertAction(title: "Go to Location Settings", style: UIAlertAction.Style.default) { (_) in
                        let url = URL(string: UIApplication.openSettingsURLString)
                        if url != nil && UIApplication.shared.canOpenURL(url!) {
                            UIApplication.shared.openURL(url!)
                        }
                        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
                            completionBlock()
                        }
                    })
                    alertController.addAction(UIAlertAction(title: "Enable Ride Later", style: UIAlertAction.Style.destructive) { (_) in
                        completionBlock()
                    })
                    self.present(alertController, animated: true, completion: nil)
                } else if (RouteManager.authorizationStatus() == .authorizedWhenInUse ){
                    let alertController = UIAlertController(title: "Background Location Services are disabled", message: "In order to log your bike trips automatically, Ride needs permission to use your locations always. We promise not to drain your battery!", preferredStyle: UIAlertController.Style.alert)
                    alertController.addAction(UIAlertAction(title: "Go to Location Settings", style: UIAlertAction.Style.default) { (_) in
                        let url = URL(string: UIApplication.openSettingsURLString)
                        if url != nil && UIApplication.shared.canOpenURL(url!) {
                            UIApplication.shared.openURL(url!)
                        }
                        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
                            completionBlock()
                        }
                    })
                    alertController.addAction(UIAlertAction(title: "Enable Ride Later", style: UIAlertAction.Style.destructive) { (_) in
                        completionBlock()
                    })
                    self.present(alertController, animated: true, completion: nil)
                } else {
                    completionBlock()
                }
            }
        }
    }
    
    func nextPermission() {
        if self.currentPermissionsAsk == .askForLocations {
            
            self.notificationDetailsLabel.text = "We need you to tap ‘Allow While Using App’ now, and ‘Always Allow’ when your phone asks you later."
            self.emojiLabel.text = "🛰"
            
            let boldFontAttributes = [NSAttributedString.Key.font: UIFont.systemFont(ofSize: 16.0, weight: .bold)]
            let helperTextAttributedString = NSMutableAttributedString(string: "Ride App needs these location permissions so it can automatically log your ride ")
            let boldHelperString = NSAttributedString(string: "without you needing to launch the app.", attributes: boldFontAttributes)
            helperTextAttributedString.append(boldHelperString)
            helperTextAttributedString.append((NSAttributedString(string: " That's it.")))
            self.helperTextLabel.attributedText = helperTextAttributedString
            
            if RouteManager.authorizationStatus() != .authorizedAlways {
        
                self.requestLocationsPermission()
            } else {
                self.currentPermissionsAsk = .askForNotifications
                self.nextPermission()
                
                
            }
        }
        else if self.currentPermissionsAsk == .askForNotifications {
            self.notificationDetailsLabel.text = "Use your location during your ride"
            self.emojiLabel.text = "✅"
            
            NotificationManager.updateAuthorizationStatus() {
                DispatchQueue.main.async {
                    if NotificationManager.lastAuthorizationStatus != .authorized &&
                        NotificationManager.lastAuthorizationStatus != .authorizedAlertsDenied {
                        self.notificationDetailsLabel.delay(0.5) {
                            let boldFontAttributes = [NSAttributedString.Key.font: UIFont.systemFont(ofSize: 16.0, weight: .bold)]
                            let notificationAttributedString = NSMutableAttributedString(string: "When you end your ride, we’ll push an ")
                            let boldString = NSAttributedString(string: "automatic ride summary.", attributes: boldFontAttributes)
                            notificationAttributedString.append(boldString)
                            notificationAttributedString.append(NSAttributedString(string:" That's it."))
                            self.notificationDetailsLabel.attributedText = notificationAttributedString
                            
                            let helperTextAttributedString = NSMutableAttributedString(string: "p.s. we’ll ")
                            let boldHelperString = NSAttributedString(string: "never do that thing ", attributes: boldFontAttributes)
                            helperTextAttributedString.append(boldHelperString)
                            helperTextAttributedString.append((NSAttributedString(string: "thing apps do where they suddenly start sending other rando notifications.")))
                            self.helperTextLabel.attributedText = helperTextAttributedString
                            
                            self.emojiLabel.text = "🛎"
                            self.notificationDetailsLabel.popIn()
                            self.helperTextLabel.popIn()
                            self.requestNotificationsPermission()
                        }
                        
                    } else {
                        RouteRecorder.shared.routeManager.startup(false)
                        
                        self.currentPermissionsAsk = .sayFinished // location permission is not needed, for now
                        self.nextPermission()
                    }
                }
            }
        } else if self.currentPermissionsAsk == .sayFinished {
            self.currentPermissionsAsk = .finished
            
            self.notificationDetailsLabel.text = "Send notifications after your ride"
            self.emojiLabel.text = "✅"
            
            self.notificationDetailsLabel.delay(1.0) {
                self.notificationDetailsLabel.fadeOut()
                self.parentSetupViewController?.nextPage(sender: self, userInfo: nil, skipInterval: 0)
            }
        }
    }
    
    @IBAction func tappedDoneButton(_ sender: AnyObject) {
        var skipInterval = 0
        
        self.parentSetupViewController?.nextPage(sender: self, userInfo: nil, skipInterval: skipInterval)
    }
    
    @IBAction func tappedDoItButton(_ sender: AnyObject) {
        self.nextPermission()
    }
}
