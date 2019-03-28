//
//  LegendContainerViewController.swift
//  Ride Report
//
//  Created by Heather Buletti on 7/10/18.
//  Copyright © 2018 Knock Softwae, Inc. All rights reserved.
//

import Foundation

protocol LegendContainerDelegate: class {
    func maxContentHeight() -> CGFloat
    func animateContainerForContent(contentHeight: CGFloat)
    func deselectAllFeaturesExceptFor(selected: MapLegendFeature)
}

protocol MapLegendDelegate {
    func displayLegendAtCollapseLevel(collapseLevel: LegendCollapseLevel, mapFeatures: Array<MapLegendFeature>?)
}


class LegendContainerViewController: UIViewController, MapLegendDelegate, LegendContainerDelegate {
    @IBOutlet weak var grabberBarView: UIView!
    @IBOutlet weak var legendContainerView: UIView!
    private var legendTableViewController: LegendTableViewController?
    private var legendDetailViewController: LegendDetailViewController?
    private var nycCitiBikeStationViewController: NYCCitiBikeStationViewController?
    private var deselectedLegendViewController: DeselectedLegendViewController?
    private var currentCollapseLevel: LegendCollapseLevel = .fullyCollapsed
    
    var mapDelegate: MapControllerDelegate?
    
    private let panGesture: UIPanGestureRecognizer = UIPanGestureRecognizer()
    
    var currentContentHeight: CGFloat = 0.0
        
    override var prefersStatusBarHidden: Bool {
        return true
    }
    
    override func viewDidLoad() {
        super.viewDidLoad()
        
        for view in self.grabberBarView.subviews {
            view.layer.cornerRadius = 3
            view.clipsToBounds = true
        }
        
        let storyboard = UIStoryboard(name: "Maps", bundle: nil)
        self.legendTableViewController = storyboard.instantiateViewController(withIdentifier: "legendTableViewController") as? LegendTableViewController
        self.legendTableViewController?.legendContainerDelegate = self
        
        self.legendDetailViewController = storyboard.instantiateViewController(withIdentifier: "legendDetailViewController") as? LegendDetailViewController
        self.legendDetailViewController?.loadView()
        self.legendDetailViewController?.legendContainerDelegate = self
        
        self.nycCitiBikeStationViewController = storyboard.instantiateViewController(withIdentifier: "nycCitiBikeStationViewController") as? NYCCitiBikeStationViewController
        self.nycCitiBikeStationViewController?.legendContainerDelegate = self
        self.nycCitiBikeStationViewController?.loadView()
        
        self.deselectedLegendViewController = storyboard.instantiateViewController(withIdentifier: "deselectedLegendViewController") as? DeselectedLegendViewController
        self.deselectedLegendViewController?.legendContainerDelegate = self

        // Add all these view controllers as children, but do not add views as subviews yet
        if let legendDetailVC = self.legendDetailViewController {
            self.addChild(legendDetailVC)
            legendDetailVC.didMove(toParent: self)
        }
         if let legendTableVC = self.legendTableViewController {
            let navController = UINavigationController(rootViewController: legendTableVC)
            navController.setNavigationBarHidden(true, animated: false)
            self.addChild(navController)
            navController.didMove(toParent: self)
        }
        if let deselectedVC = self.deselectedLegendViewController {
            self.addChild(deselectedVC)
            deselectedVC.didMove(toParent: self)
        }
        
        self.panGesture.addTarget(self, action: #selector(handlePanGesture))
        self.view.addGestureRecognizer(panGesture)
        
        self.view.layer.cornerRadius = 10.0
    }
    
    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        
        self.currentContentHeight = 0.0
        let maxY = self.view.frame.size.height - self.grabberBarView.frame.size.height
        self.view.frame = CGRect(x: 0, y: maxY, width: self.view.frame.size.width, height: self.view.frame.size.height)
    }
    
    @objc func handlePanGesture(_ recognizer: UIPanGestureRecognizer) {
        let translation = recognizer.translation(in: self.view)
        let velocity = recognizer.velocity(in: self.view)
        switch recognizer.state {
        case .began:
            if velocity.y < 0 && self.currentCollapseLevel == .fullyCollapsed {
                 self.displayLegendAtCollapseLevel(collapseLevel: .notCollapsed, mapFeatures: nil)
            }
        case .changed:
            self.view.center = CGPoint(x: self.view.center.x, y: self.view.center.y + translation.y)
            
            recognizer.setTranslation(.zero, in: self.view)
        case .ended:
            if (velocity.y > 0 && self.currentContentHeight > 0) {
                self.displayLegendAtCollapseLevel(collapseLevel: .fullyCollapsed, mapFeatures: nil)
            }
            else if velocity.y < 0 && self.currentCollapseLevel == .notCollapsed {
                self.animateContainerForContent(contentHeight: self.deselectedLegendViewController?.legendContentHeight() ?? 0.0)
            }
            else if velocity.y > 0 && self.currentContentHeight == 0 {
                self.displayLegendAtCollapseLevel(collapseLevel: .fullyCollapsed, mapFeatures: nil)
            }
            else if velocity.y < 0 && (self.currentCollapseLevel == .notCollapsed || self.currentCollapseLevel == .partiallyCollapsed)  {
                let maxY = self.view.frame.size.height - self.currentContentHeight - self.grabberBarView.frame.size.height
                UIView.animate(withDuration: 0.5, delay: 0.0, usingSpringWithDamping: 0.65, initialSpringVelocity: 0.5, options: [], animations: {
                    self.view.frame = CGRect(x: 0.0, y: maxY, width: self.view.frame.size.width, height: self.view.frame.size.height)
                }, completion: nil)
            }
            mapDelegate?.deselectAllFeatures()
        default:
            break
        }
    }
    
    //
    // MARK: - Map Legend Delegate
    //
    
    func displayLegendAtCollapseLevel(collapseLevel: LegendCollapseLevel, mapFeatures: Array<MapLegendFeature>?) {
        self.currentCollapseLevel = collapseLevel
        var maxY = self.view.frame.size.height
        let animationDuration = 0.5
        if collapseLevel != .fullyCollapsed {
            for subview in self.legendContainerView.subviews {
                subview.removeFromSuperview()
            }
        }
        
        switch collapseLevel {
        case .fullyCollapsed:
            self.currentContentHeight = 0.0
            UIView.animate(withDuration: animationDuration, animations: {
                maxY -= self.grabberBarView.frame.size.height
                maxY -= self.currentContentHeight
                self.view.frame = CGRect(x: 0, y: maxY, width: self.view.frame.size.width, height: self.view.frame.size.height)
            }) { (completed) in
                for subview in self.legendContainerView.subviews {
                    subview.removeFromSuperview()
                }
                
            }
            self.mapDelegate?.clearAllMapAnnotations()
        case .partiallyCollapsed:
            
            if let selectedFeatures = mapFeatures, selectedFeatures.count > 0 {
                if let features = mapFeatures, features.count == 1 {
                    // Display NYC Bike UI Here
                    let mapFeature = features[0]
                    if mapFeature.featureType == .bikeshareStation {
                        nycCitiBikeStationViewController?.feature = mapFeature
                        self.legendContainerView.addSubview((nycCitiBikeStationViewController?.view)!)
                        nycCitiBikeStationViewController?.view.setNeedsLayout()
                        return
                    }
                    
                    if let legendDetailVC = self.legendDetailViewController {
                        legendDetailVC.selectedMapFeature = features.first
                        self.legendContainerView.addSubview(legendDetailVC.view)
                        legendDetailVC.view.setNeedsLayout()
                    }
                }
                else if let features = mapFeatures, features.count > 1 {
                    if let legendTableVC = self.legendTableViewController {
                        legendTableVC.navigationController?.popToRootViewController(animated: false)
                        legendTableVC.selectedMapFeatures = features
                        legendTableVC.tableView.reloadData()
                        self.legendContainerView.addSubview(legendTableVC.navigationController!.view)
                        legendTableVC.view.setNeedsLayout()
                    }
                }
            }
        case .notCollapsed:
            if mapFeatures == nil {
                // There are no selected features on the map, so just show the deselected legend view
                if let deselectedVC = self.deselectedLegendViewController {
                    self.legendContainerView.addSubview(deselectedVC.view)
                }
            }
            self.mapDelegate?.clearAllMapAnnotations()
        }
    }
    
    //
    // MARK: - Legend Container Delegate
    //
    
    func maxContentHeight() -> CGFloat {
        return self.view.frame.size.height - self.grabberBarView.frame.size.height - self.tabBarController!.tabBar.frame.size.height
    }
    
    func animateContainerForContent(contentHeight: CGFloat) {
        self.currentContentHeight = contentHeight
        let legendContentHeight = self.currentContentHeight + self.grabberBarView.frame.size.height
        let maxY = self.view.frame.size.height - legendContentHeight
        UIView.animate(withDuration: 0.5) {
            self.view.frame = CGRect(x: 0, y: maxY, width: self.view.frame.size.width, height: self.view.frame.size.height)
        }
    }
    
    func deselectAllFeaturesExceptFor(selected: MapLegendFeature) {
        mapDelegate?.deselectAllFeaturesExceptFor(selected: selected)
    }

}
