//
//  SetupEbikeViewController.swift
//  Ride
//
//  Created by Heather Buletti on 6/2/22.
//  Copyright © 2022 Knock Softwae, Inc. All rights reserved.
//

import Foundation
import UIImageColors
import UIKit
import Mixpanel

class SetupEbikeViewController: SetupChildViewController {
    @IBOutlet weak var bikeLabel: UILabel!
    
    @IBOutlet weak var yesButton: UIButton!
    @IBOutlet weak var noButton: UIButton!
    @IBOutlet weak var continueButton: UIButton!
    let no_image = UIImage(named: "setup_no_selected")?.withRenderingMode(.alwaysOriginal)
    let yes_image = UIImage(named: "setup_yes_selected")?.withRenderingMode(.alwaysOriginal)
    
    
    override func viewDidLoad() {
        super.viewDidLoad()
        
        self.yesButton.layer.borderColor = UIColor.lightGray.cgColor
        self.yesButton.layer.cornerRadius = 10.0
        self.yesButton.layer.borderWidth = 2.0
        self.yesButton.titleLabel?.lineBreakMode = .byWordWrapping
        self.yesButton.setImage(no_image, for: .normal)
        self.yesButton.contentHorizontalAlignment = .left

        
        self.noButton.layer.borderColor = UIColor.lightGray.cgColor
        self.noButton.layer.borderWidth = 2.0
        self.noButton.layer.cornerRadius = 10.0
        self.noButton.titleLabel?.lineBreakMode = .byWordWrapping
        self.noButton.setImage(no_image, for: .normal)
        self.noButton.contentHorizontalAlignment = .left
        
        self.continueButton.tintColor = ColorPallete.shared.primary
        self.continueButton.backgroundColor = ColorPallete.shared.primary
        self.continueButton.setTitleColor(.white, for: .normal)
        self.continueButton.layer.cornerRadius = 10.0
        self.continueButton.isEnabled = false
        
        Profile.profile().denverSubsidyProgramMember = true
        Mixpanel.mainInstance().track(event: "Started ebike rebate survey form")
    }
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
    }
    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        Mixpanel.mainInstance().track(event: "Finished ebike rebate survey form", properties:["selectedSubsidyProgramOption":Profile.profile().denverSubsidyProgramMember])
    }
    
    @IBAction func yesButtonPressed(_ sender: Any) {
        Profile.profile().denverSubsidyProgramMember = true

        self.yesButton.layer.borderColor = ColorPallete.shared.primary.cgColor
        self.noButton.layer.borderColor = UIColor.lightGray.cgColor
        self.noButton.setImage(no_image, for: .normal)
        self.yesButton.setImage(yes_image, for: .normal)
        self.continueButton.isEnabled = true
        
    }
    @IBAction func noButtonPressed(_ sender: Any) {
        Profile.profile().denverSubsidyProgramMember = false
        self.yesButton.layer.borderColor = UIColor.lightGray.cgColor
        self.noButton.layer.borderColor = ColorPallete.shared.primary.cgColor
        self.noButton.setImage(yes_image, for: .normal)
        self.yesButton.setImage(no_image, for: .normal)
        self.continueButton.isEnabled = true
    }
    @IBAction func continueButtonPressed(_ sender: AnyObject) {
        if Profile.profile().denverSubsidyProgramMember == false {
            if let setupFinishedVC = self.parentSetupViewController?.myViewControllers.last {
                self.parentSetupViewController?.myViewControllers.removeAll()
                self.parentSetupViewController?.myViewControllers.append(setupFinishedVC)
            }
        }
        self.next(sender)
        
    }
}
