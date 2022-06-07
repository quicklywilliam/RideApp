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

let IsDenverProgramMemberDefaultsKey = "IsDenverProgramMember"
let EbikeRebateIDDefaultsKey = "EbikeRebateID"
let SelectedBikeShopDefaultsKey = "VoucherBikeShop"

class SetupEbikeViewController: SetupChildViewController {
    @IBOutlet weak var bikeLabel: UILabel!
    
    @IBOutlet weak var yesButton: UIButton!
    @IBOutlet weak var noButton: UIButton!
    @IBOutlet weak var continueButton: UIButton!
    
    
    override func viewDidLoad() {
        super.viewDidLoad()
        
        self.yesButton.layer.borderColor = ColorPallete.shared.primary.cgColor
        self.yesButton.setTitleColor(.black, for: .normal)
        self.yesButton.setTitleColor(.black, for: .highlighted)
        self.yesButton.layer.cornerRadius = 10.0
        self.yesButton.layer.borderWidth = 2.0
        self.yesButton.titleLabel?.lineBreakMode = .byWordWrapping
        self.yesButton.imageView?.image = UIImage(named: "setup_yes_selected")

        
        self.noButton.layer.borderColor = UIColor.lightGray.cgColor
        self.noButton.layer.borderWidth = 2.0
        self.noButton.setTitleColor(.black, for: .normal)
        self.noButton.setTitleColor(.black, for: .highlighted)
        self.noButton.layer.cornerRadius = 10.0
        self.noButton.titleLabel?.lineBreakMode = .byWordWrapping
        self.noButton.imageView?.image = UIImage(named: "setup_no_selected")
        
        self.continueButton.backgroundColor = ColorPallete.shared.primary
        self.continueButton.setTitleColor(.white, for: .normal)
        self.continueButton.setTitleColor(.white, for: .highlighted)
        self.continueButton.layer.cornerRadius = 10.0
        
    }
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
    }
    
    @IBAction func yesButtonPressed(_ sender: Any) {
        UserDefaults.standard.setValue(true, forKey: IsDenverProgramMemberDefaultsKey)
        self.yesButton.layer.borderColor = ColorPallete.shared.primary.cgColor
        self.noButton.layer.borderColor = UIColor.lightGray.cgColor
        
    }
    @IBAction func noButtonPressed(_ sender: Any) {
        UserDefaults.standard.setValue(false, forKey: IsDenverProgramMemberDefaultsKey)
        self.yesButton.layer.borderColor = UIColor.lightGray.cgColor
        self.noButton.layer.borderColor = ColorPallete.shared.primary.cgColor
        
        self.parentSetupViewController?.nextPage(sender: self, userInfo: nil, skipInterval: 0)
    }
    @IBAction func continueButtonPressed(_ sender: AnyObject) {
        self.next(sender)
    }
}
