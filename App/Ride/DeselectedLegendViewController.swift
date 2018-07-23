//
//  DeselectedLegendViewController.swift
//  Ride Report
//
//  Created by Heather Buletti on 7/19/18.
//  Copyright © 2018 Knock Softwae, Inc. All rights reserved.
//

import Foundation

class DeselectedLegendViewController : UIViewController {
    weak var legendContainerDelegate: LegendContainerDelegate?
    
    override func viewDidLoad() {
        super.viewDidLoad()
    }
    
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        self.legendContainerDelegate?.animateContainerForContent(contentHeight: self.view.frame.size.height - 200)
    }
    
}
