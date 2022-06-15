//
//  PermissionErrorStatesView.swift
//  Ride Report
//
//  Created by Heather Buletti on 6/13/22.
//  Copyright © 2022 Knock Softwae, Inc. All rights reserved.
//

import Foundation
import UIKit

class PermissionErrorStatesView: UIView {
    @IBOutlet weak var emojiLabel: UILabel!
    @IBOutlet weak var messageLabel: UILabel!
    @IBOutlet weak var changeButton: UIButton!
    @IBOutlet weak var changeButtonHeightConstraint: NSLayoutConstraint!
    var backgroundView: UIView!
    
    required override init(frame: CGRect) {
        super.init(frame: frame)
        self.backgroundView = Bundle.main.loadNibNamed("PermissionErrorStateView", owner: self, options: nil)!.first as! UIView
        self.backgroundView.frame = self.frame
        self.backgroundView.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        self.addSubview(self.backgroundView)
    }
    
    required init?(coder: NSCoder) {
        super.init(coder: coder)
    }
}
