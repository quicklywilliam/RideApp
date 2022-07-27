//
//  SetupSelectBikeTypeViewController.swift
//  Ride
//
//  Created by Heather Buletti on 6/2/22.
//  Copyright © 2022 Knock Softwae, Inc. All rights reserved.
//

import Foundation
import UIImageColors
import UIKit
import Mixpanel

class SetupSelectBikeTypeViewController: SetupChildViewController {
    @IBOutlet weak var bikeLabel: UILabel!
    
    @IBOutlet weak var ebikeButton: UIButton!
    @IBOutlet weak var pedalBikeButton: UIButton!
    @IBOutlet weak var continueButton: UIButton!
    @IBOutlet weak var skipButton: UIButton!
    let no_image = UIImage(named: "setup_no_selected")?.withRenderingMode(.alwaysOriginal)
    let yes_image = UIImage(named: "setup_yes_selected")?.withRenderingMode(.alwaysOriginal)
    
    
    override func viewDidLoad() {
        super.viewDidLoad()
        
        self.ebikeButton.layer.borderColor = UIColor.lightGray.cgColor
        self.ebikeButton.layer.cornerRadius = 10.0
        self.ebikeButton.layer.borderWidth = 2.0
        self.ebikeButton.titleLabel?.lineBreakMode = .byWordWrapping
        self.ebikeButton.setImage(no_image, for: .normal)
        self.ebikeButton.setImage(yes_image, for: .selected)
        self.ebikeButton.contentHorizontalAlignment = .left

        
        self.pedalBikeButton.layer.borderColor = UIColor.lightGray.cgColor
        self.pedalBikeButton.layer.borderWidth = 2.0
        self.pedalBikeButton.layer.cornerRadius = 10.0
        self.pedalBikeButton.titleLabel?.lineBreakMode = .byWordWrapping
        self.pedalBikeButton.setImage(no_image, for: .normal)
        self.pedalBikeButton.setImage(yes_image, for: .selected)
        self.pedalBikeButton.contentHorizontalAlignment = .left
        
        self.continueButton.tintColor = ColorPallete.shared.rrLightGray
        self.continueButton.backgroundColor = ColorPallete.shared.rrLightGray
        self.continueButton.setTitleColor(.white, for: .normal)
        self.continueButton.layer.cornerRadius = 10.0
        self.continueButton.isEnabled = false
        
        self.skipButton.tintColor =  ColorPallete.shared.rrLightGray
        self.skipButton.backgroundColor =  ColorPallete.shared.rrLightGray
        self.skipButton.setTitleColor(.black, for: .normal)
        self.skipButton.layer.cornerRadius = 10.0
        self.skipButton.isEnabled = true
        
        Mixpanel.mainInstance().track(event: "Started select bike type form")
    }
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
    }
    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        Mixpanel.mainInstance().track(event: "Finished select bike type form", properties:["selectedBikeTypeOption":Int(Profile.profile().bikeType.rawValue)])
    }
    
    @IBAction func ebikeButtonPressed(_ sender: Any) {
        self.ebikeButton.isSelected = !self.ebikeButton.isSelected
        
        if (self.ebikeButton.isSelected) {
            self.pedalBikeButton.isSelected = false
            self.pedalBikeButton.layer.borderColor = UIColor.lightGray.cgColor
            self.ebikeButton.layer.borderColor = ColorPallete.shared.primary.cgColor
            
            self.continueButton.isEnabled = true
            self.continueButton.tintColor = ColorPallete.shared.primary
            self.continueButton.backgroundColor = ColorPallete.shared.primary
        } else {
            // the control was deselected
            
            self.ebikeButton.layer.borderColor = UIColor.lightGray.cgColor
            self.continueButton.isEnabled = false
            self.continueButton.tintColor = ColorPallete.shared.rrLightGray
            self.continueButton.backgroundColor = ColorPallete.shared.rrLightGray
        }
    }
    
    @IBAction func pedalBikeButtonPressed(_ sender: Any) {
        self.pedalBikeButton.isSelected = !self.pedalBikeButton.isSelected
        
        if (self.pedalBikeButton.isSelected) {
            self.ebikeButton.isSelected = false
            self.ebikeButton.layer.borderColor = UIColor.lightGray.cgColor
            self.pedalBikeButton.layer.borderColor = ColorPallete.shared.primary.cgColor
            
            self.continueButton.isEnabled = true
            self.continueButton.tintColor = ColorPallete.shared.primary
            self.continueButton.backgroundColor = ColorPallete.shared.primary
        } else {
            // the control was deselected
            
            self.pedalBikeButton.layer.borderColor = UIColor.lightGray.cgColor
            self.continueButton.isEnabled = false
            self.continueButton.tintColor = ColorPallete.shared.rrLightGray
            self.continueButton.backgroundColor = ColorPallete.shared.rrLightGray
        }
    }
    
    @IBAction func continueButtonPressed(_ sender: AnyObject) {
        if (self.ebikeButton.isSelected) {
            Profile.profile().bikeType = .eBike
        } else if (self.pedalBikeButton.isSelected) {
            Profile.profile().bikeType = .pedalBike
        } else {
            Profile.profile().bikeType = .unknown
        }
        CoreDataManager.shared.saveContext()
        
        self.next(sender)
    }
    
    @IBAction func skipButtonPressed(_ sender: AnyObject) {
        Profile.profile().bikeType = .unknown
        CoreDataManager.shared.saveContext()
        
        self.next(sender)
        
    }
}
