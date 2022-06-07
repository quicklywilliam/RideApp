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


class SetupEbikeViewController: SetupChildViewController {
    @IBOutlet weak var bikeLabel: UILabel!
    
    @IBOutlet weak var yesButton: UIButton!
    @IBOutlet weak var noButton: UIButton!
    @IBOutlet weak var continueButton: UIButton!
    
    var isProgramMember: Bool = true
    
    override func viewDidLoad() {
        super.viewDidLoad()
        
        self.yesButton.layer.borderColor = ColorPallete.shared.primary.cgColor
        self.yesButton.setTitleColor(.black, for: .normal)
        self.yesButton.layer.cornerRadius = 10.0
        self.yesButton.layer.borderWidth = 2.0
        self.yesButton.titleLabel?.lineBreakMode = .byWordWrapping
        self.yesButton.imageView?.image = UIImage(named: "pinGreen")

        
        self.noButton.layer.borderColor = UIColor.lightGray.cgColor
        self.noButton.layer.borderWidth = 2.0
        self.noButton.setTitleColor(.black, for: .normal)
        self.noButton.layer.cornerRadius = 10.0
        self.noButton.titleLabel?.lineBreakMode = .byWordWrapping
        self.noButton.imageView?.image = UIImage(named: "pinRed")
        
        self.continueButton.backgroundColor = ColorPallete.shared.primary
        self.continueButton.setTitleColor(.white, for: .normal)
        self.continueButton.layer.cornerRadius = 10.0
        
    }
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
    }
    
    @IBAction func yesButtonPressed(_ sender: Any) {
        isProgramMember = true
        self.yesButton.layer.borderColor = ColorPallete.shared.primary.cgColor
        self.noButton.layer.borderColor = UIColor.lightGray.cgColor
        
    }
    @IBAction func noButtonPressed(_ sender: Any) {
        isProgramMember = false
        self.yesButton.layer.borderColor = UIColor.lightGray.cgColor
        self.noButton.layer.borderColor = ColorPallete.shared.primary.cgColor
    }
    @IBAction func continueButtonPressed(_ sender: AnyObject) {
        self.next(sender)
    }
}
