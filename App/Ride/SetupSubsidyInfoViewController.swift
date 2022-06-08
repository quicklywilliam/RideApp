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
import Mixpanel


class SetupSubsidyInfoViewController: SetupChildViewController, UITextFieldDelegate {
    
    @IBOutlet weak var selectStoreButton: UIButton!
    @IBOutlet weak var skipButton: UIButton!
    @IBOutlet weak var continueButton: UIButton!
    @IBOutlet weak var rebateIdTextField: UITextField!
    @IBOutlet weak var scrollView: UIScrollView!
    var bikeShopVC: BikeShopTableViewController?
    
    override func viewDidLoad() {
        super.viewDidLoad()
        
        
        self.skipButton.tintColor =  ColorPallete.shared.rrLightGray
        self.skipButton.setTitleColor(.black, for: .normal)
        self.skipButton.layer.cornerRadius = 10.0
        
        self.continueButton.tintColor = ColorPallete.shared.primary
        self.continueButton.setTitleColor(.white, for: .normal)
        self.continueButton.layer.cornerRadius = 10.0
        
        self.selectStoreButton.backgroundColor = ColorPallete.shared.rrLightGray
        self.selectStoreButton.setTitleColor(ColorPallete.shared.rrDarkGray, for: .normal)
        self.selectStoreButton.contentHorizontalAlignment = .left
        self.selectStoreButton.imageView?.image = UIImage(named: "forward-chevron")
        self.selectStoreButton.layer.cornerRadius = 10.0
        
        self.rebateIdTextField.delegate = self
        
        
        self.bikeShopVC = self.storyboard!.instantiateViewController(withIdentifier: "bikeShopVC") as? BikeShopTableViewController
        Profile.profile().addObserver(self, forKeyPath: "purchaseStore", options: NSKeyValueObservingOptions.new, context: nil)

        let notificationCenter = NotificationCenter.default
        notificationCenter.addObserver(self, selector: #selector(adjustForKeyboard), name: UIResponder.keyboardWillHideNotification, object: nil)
        notificationCenter.addObserver(self, selector: #selector(adjustForKeyboard), name: UIResponder.keyboardWillChangeFrameNotification, object: nil)
        
        Mixpanel.mainInstance().track(event: "Started subsidy info setup form")
    }
    
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        self.updateSelectShopButtonState()
    }
    
    @objc func adjustForKeyboard(notification: Notification) {
        guard let keyboardValue = notification.userInfo?[UIResponder.keyboardFrameEndUserInfoKey] as? NSValue else { return }

        let keyboardScreenEndFrame = keyboardValue.cgRectValue
        let keyboardViewEndFrame = view.convert(keyboardScreenEndFrame, from: view.window)

        if notification.name == UIResponder.keyboardWillHideNotification {
            self.scrollView.contentInset = .zero
            self.scrollView.contentOffset = CGPoint.zero
        } else {
            self.scrollView.contentInset = UIEdgeInsets(top: 0, left: 0, bottom: keyboardViewEndFrame.height - view.safeAreaInsets.bottom + 20, right: 0)
        }

        self.scrollView.scrollIndicatorInsets = self.scrollView.contentInset
       

    }
    
    func textFieldShouldReturn(_ textField: UITextField) -> Bool {
        textField.resignFirstResponder()
        return true
    }
    
    override func observeValue(forKeyPath keyPath: String?, of object: Any?, change: [NSKeyValueChangeKey : Any]?, context: UnsafeMutableRawPointer?) {
        self.updateSelectShopButtonState()
    }
    
    func updateSelectShopButtonState() {
        let selectedBikeShop = Profile.profile().purchaseStore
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
        Mixpanel.mainInstance().track(event: "Skipped subsidy info form")
    }
    
    @IBAction func continueButtonPressed(_ sender: Any) {
        // We have already saved the bike shop info if the user entered it,
        // save the voucher ID before continuing
        Profile.profile().voucherCode = self.rebateIdTextField.text
        
        self.parentSetupViewController?.nextPage(sender: self, userInfo: nil, skipInterval: 0)
        Mixpanel.mainInstance().track(event: "Finished subsidy info form", properties:["purchaseStore":Profile.profile().purchaseStore])
    }
}
