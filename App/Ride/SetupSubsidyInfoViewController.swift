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
        self.selectStoreButton.imageView?.image = UIImage(named: "forward-chevron")
        self.selectStoreButton.layer.cornerRadius = 10.0
        

        self.bikeShopVC = self.storyboard!.instantiateViewController(withIdentifier: "bikeShopVC") as? BikeShopTableViewController
        
        UserDefaults.standard.addObserver(self, forKeyPath: SelectedBikeShopDefaultsKey, options: NSKeyValueObservingOptions.new, context: nil)
    }
    
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        self.updateSelectShopButtonState()
    }
    
    override func observeValue(forKeyPath keyPath: String?, of object: Any?, change: [NSKeyValueChangeKey : Any]?, context: UnsafeMutableRawPointer?) {
        self.updateSelectShopButtonState()
    }
    
    func updateSelectShopButtonState() {
        let selectedBikeShop = UserDefaults.standard.string(forKey: SelectedBikeShopDefaultsKey)
        if selectedBikeShop != nil {
            self.selectStoreButton.setTitle(selectedBikeShop, for: .normal)
        }
        else {
            self.selectStoreButton.setTitle("Please select store", for: .normal)
        }
    }
    
    @IBAction func selectBikeShopButtonPressed(_ sender: Any) {
        self.customPresentViewController(Presentr(presentationType: .fullScreen), viewController: self.bikeShopVC!, animated: true, completion: nil)
    }
    @IBAction func skipButtonPressed(_ sender: Any) {
        self.parentSetupViewController?.nextPage(sender: self, userInfo: nil, skipInterval: 0)
    }
    
    @IBAction func continueButtonPressed(_ sender: Any) {
        // We have already saved the bike shop info if the user entered it,
        // save the voucher ID before continuing
        UserDefaults.standard.setValue(self.rebateIdTextField.text, forKey: EbikeRebateIDDefaultsKey)
        
        self.parentSetupViewController?.nextPage(sender: self, userInfo: nil, skipInterval: 0)
        
    }
}
