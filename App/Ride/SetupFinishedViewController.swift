//
//  SetupFinishedViewController.swift
//  Ride Report
//
//  Created by William Henderson on 1/19/15.
//  Copyright (c) 2015 Knock Softwae, Inc. All rights reserved.
//

import Foundation
import Mixpanel

class SetupFinishedViewController: SetupChildViewController {
    
    @IBOutlet weak var helperTextLabel : UILabel!
    
    override func viewDidLoad() {
        let attributsBold = [NSAttributedString.Key.font : UIFont.systemFont(ofSize: 24, weight: .bold)]
        let attributedString = NSMutableAttributedString(string: "You're ready to ride!", attributes:attributsBold)
        self.helperTextLabel.attributedText = attributedString
        Mixpanel.mainInstance().track(event: "Finished setup")
    }
    
    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        
        DispatchQueue.main.asyncAfter(deadline: DispatchTime.now() + Double(Int64(4 * Double(NSEC_PER_SEC))) / Double(NSEC_PER_SEC)) {
            AppDelegate.appDelegate().transitionToMainNavController()
            return
        }
    }
}
