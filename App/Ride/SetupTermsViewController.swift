//
//  SetupTermsViewController.swift
//  Ride
//
//  Created by Heather Buletti on 6/9/22.
//  Copyright © 2022 Knock Softwae, Inc. All rights reserved.
//

import Foundation

class SetupTermsViewController: SetupChildViewController {
    @IBOutlet weak var rogerButton: UIButton!
    @IBOutlet weak var termsLabel: UILabel!
    
    override func viewDidLoad() {
        let termsString = NSMutableAttributedString(string: "By tapping 'Got it,' you’re agreeing to our ")
        let termsLinkString = "terms and conditions"
        let attributedString = NSMutableAttributedString(string: termsLinkString, attributes:[NSAttributedString.Key.underlineStyle: 1, NSAttributedString.Key.underlineColor: ColorPallete.shared.rrDarkGray,])
        termsString.append(attributedString)
        termsString.append(NSAttributedString(string: ". Ride Report, our parent company, works with hundreds of local governments around the world, safely logging millions of trips."))
        termsString.addAttribute(NSAttributedString.Key.foregroundColor, value: ColorPallete.shared.rrDarkGray, range: NSRange(location: 0,length: termsString.length))

        self.termsLabel.isUserInteractionEnabled = true
        self.termsLabel.attributedText = termsString
        let tap = UITapGestureRecognizer(target: self, action: #selector(termsLinkTapped(sender: )))

        // Gesture recognizer Label
        self.termsLabel.isUserInteractionEnabled = true
        self.termsLabel.addGestureRecognizer(tap)
        
        self.rogerButton.backgroundColor = ColorPallete.shared.primary
        self.rogerButton.layer.cornerRadius = 10.0
    }
    
    @objc func termsLinkTapped(sender: Any) {
        UIApplication.shared.open(URL(string: "https://ride.app/terms-of-service")!)
    }
}
    
