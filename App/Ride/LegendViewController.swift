//
//  LegendViewController.swift
//  Ride Report
//
//  Created by Heather Buletti on 6/29/18.
//  Copyright © 2018 Knock Softwae, Inc. All rights reserved.
//

import Foundation

enum CollapseLevel {
    case fullyCollapsed
    case partiallyCollapsed
    case notCollapsed
}

class LegendViewController: UIViewController {
    @IBOutlet weak var grabberBarView: UIView!
    @IBOutlet weak var collapsedView: UIView!
    @IBOutlet weak var expandedView: UIView!
    
    var collapseLevel: CollapseLevel = .notCollapsed {
        didSet {
            switch collapseLevel {
            case .fullyCollapsed:
                self.collapsedView.isHidden = true
                self.expandedView.isHidden = true
            case .partiallyCollapsed:
                self.collapsedView.isHidden = false
                self.expandedView.isHidden = true
            case .notCollapsed:
                self.collapsedView.isHidden = true
                self.expandedView.isHidden = false
            }
        }
    }
    
    override func viewDidLoad() {
        super.viewDidLoad()
        
        self.collapseLevel = .partiallyCollapsed
        
        grabberBarView.layer.cornerRadius = 3
        grabberBarView.clipsToBounds = true
        
        let partiallyCollapsedThreshold = self.collapsedView.frame.height + self.grabberBarView.frame.size.height
        self.view.frame = CGRect(x: 0, y: self.view.frame.maxY - partiallyCollapsedThreshold, width: self.view.frame.size.width, height: self.view.frame.size.height)
    }
    
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
    }
}
