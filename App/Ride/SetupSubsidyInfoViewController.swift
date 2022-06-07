//
//  SetupSubsidyInfoViewController.swift
//  Ride
//
//  Created by Heather Buletti on 6/2/22.
//  Copyright © 2022 Knock Softwae, Inc. All rights reserved.
//

import Foundation
import UIImageColors
import UIKit
import Presentr

class SetupSubsidyInfoViewController: SetupChildViewController {
    
    @IBOutlet weak var selectStoreButton: UIButton!
    @IBOutlet weak var skipButton: UIButton!
    @IBOutlet weak var continueButton: UIButton!
    @IBOutlet weak var rebateIdTextField: UITextField!
    var bikeShopVC: BikeShopTableViewController?
    
    override func viewDidLoad() {
        super.viewDidLoad()
        
        self.skipButton.backgroundColor =  ColorPallete.shared.rrLightGray
        self.skipButton.setTitleColor(.black, for: .normal)
        self.skipButton.layer.cornerRadius = 10.0
        
        self.continueButton.backgroundColor = ColorPallete.shared.primary
        self.continueButton.setTitleColor(.white, for: .normal)
        self.continueButton.layer.cornerRadius = 10.0
        
        self.selectStoreButton.backgroundColor = ColorPallete.shared.rrLightGray
        self.selectStoreButton.setTitleColor(ColorPallete.shared.rrDarkGray, for: .normal)
        self.selectStoreButton.contentHorizontalAlignment = .left
        self.selectStoreButton.layer.cornerRadius = 10.0
        
        self.bikeShopVC = self.storyboard!.instantiateViewController(withIdentifier: "bikeShopVC") as! BikeShopTableViewController
    }
    
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
    }
    
    @IBAction func selectBikeShopButtonPressed(_ sender: Any) {
        self.customPresentViewController(Presentr(presentationType: .fullScreen), viewController: self.bikeShopVC!, animated: true, completion: nil)
    }
    @IBAction func skipButtonPressed(_ sender: Any) {
        
    }
    
    @IBAction func continueButtonPressed(_ sender: Any) {
        
        
    }
}
