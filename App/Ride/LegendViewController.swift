//
//  LegendViewController.swift
//  Ride Report
//
//  Created by Heather Buletti on 6/29/18.
//  Copyright © 2018 Knock Softwae, Inc. All rights reserved.
//

import Foundation

enum LegendCollapseLevel {
    case fullyCollapsed
    case partiallyCollapsed
    case notCollapsed
}

class CollapsedLegendView: UIView {
    @IBOutlet weak var routeTypeColorView: UIView!
    @IBOutlet weak var routeTypeLabelView: UILabel!
    
    var laneType: BikeLaneType = .protected {
        didSet {
            routeTypeLabelView.text = laneType.rawValue
            switch laneType {
                case .protected:
                    routeTypeColorView.backgroundColor = NYCColorPalette.shared.protectedBikeLane
                    break
                case .conventional:
                    routeTypeColorView.backgroundColor = NYCColorPalette.shared.conventionalBikeLane
                    break
                case .shared:
                    routeTypeColorView.backgroundColor = NYCColorPalette.shared.sharedLane
                    break
            }
        }
    }
    
    required init?(coder aDecoder: NSCoder) {
        super.init(coder: aDecoder)
    }
}

class LegendViewController: UIViewController, MapLegendDelegate {
    public static private(set) var shared : LegendViewController!
    
    @IBOutlet weak var grabberBarView: UIView!
    @IBOutlet weak var collapsedView: CollapsedLegendView!
    @IBOutlet weak var expandedView: UIView!
    
    var collapseLevel: LegendCollapseLevel = .fullyCollapsed
    
    override func viewDidLoad() {
        super.viewDidLoad()
        
        self.collapseLevel = .partiallyCollapsed
        
        grabberBarView.layer.cornerRadius = 3
        grabberBarView.clipsToBounds = true
        
        
    }
    
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        
        self.view.frame = CGRect(x: 0, y: self.parent?.view.frame.maxY ?? 0, width: self.view.frame.size.width, height: self.view.frame.size.height)
    }
    
    //
    // MARK: - Map Legend Delegate
    //
    
    func displayLegendAtCollapseLevel(collapseLevel: LegendCollapseLevel, mapFeature: MapFeature?, animated: Bool) {
        let maxY = (self.parent?.view.frame.maxY ?? 0) - (self.tabBarController?.tabBar.frame.size.height ?? 0.0)
        switch collapseLevel {
        case .fullyCollapsed:
            self.collapsedView.isHidden = true
            self.expandedView.isHidden = true
            UIView.animate(withDuration: 0.5) {
                self.view.frame = CGRect(x: 0, y: maxY, width: self.view.frame.size.width, height: self.view.frame.size.height)
            }
        case .partiallyCollapsed:
            self.collapsedView.isHidden = false
            self.expandedView.isHidden = true
            
            if let mapFeature = mapFeature, mapFeature.featureType == .route {
                
            }
            let partiallyCollapsedThreshold = self.collapsedView.frame.height + self.grabberBarView.frame.size.height
            
            self.view.frame = CGRect(x: 0, y: maxY, width: self.view.frame.size.width, height: self.view.frame.size.height)
            UIView.animate(withDuration: 0.5) {
                self.view.frame = CGRect(x: 0, y: maxY - partiallyCollapsedThreshold, width: self.view.frame.size.width, height: self.view.frame.size.height)
            }
        case .notCollapsed:
            self.collapsedView.isHidden = true
            self.expandedView.isHidden = false
        }
        self.collapseLevel = collapseLevel
    }
}
