//
//  LegendContainerViewController.swift
//  Ride Report
//
//  Created by Heather Buletti on 7/10/18.
//  Copyright © 2018 Knock Softwae, Inc. All rights reserved.
//

import Foundation

protocol LegendContainerDelegate: class {
    func animateContainerForContent(contentHeight: CGFloat)
}

protocol MapLegendDelegate {
    func displayLegendAtCollapseLevel(collapseLevel: LegendCollapseLevel, mapFeatures: Array<MapLegendFeature>?)
}


class LegendContainerViewController: UIViewController, MapLegendDelegate, LegendContainerDelegate {
    @IBOutlet weak var grabberBarView: UIView!
    @IBOutlet weak var legendContainerView: UIView!
    var legendTableViewController: LegendTableViewController?
    var legendDetailViewController: LegendDetailViewController?
    var deselectedLegendViewController: DeselectedLegendViewController?
    
    var mapDelegate: MapControllerDelegate?
    
    private let panGesture: UIPanGestureRecognizer = UIPanGestureRecognizer()
    
    var currentContentHeight: CGFloat = 0.0
    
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
        
        self.deselectedLegendViewController = storyboard.instantiateViewController(withIdentifier: "deselectedLegendViewController") as? DeselectedLegendViewController
        self.deselectedLegendViewController?.legendContainerDelegate = self

        // Add all these view controllers as children, but do not add views as subviews yet
        if let legendDetailVC = self.legendDetailViewController {
            self.addChildViewController(legendDetailVC)
            legendDetailVC.didMove(toParentViewController: self)
        }
         if let legendTableVC = self.legendTableViewController {
            let navController = UINavigationController(rootViewController: legendTableVC)
            navController.setNavigationBarHidden(true, animated: false)
            self.addChildViewController(navController)
            navController.didMove(toParentViewController: self)
        }
        if let deselectedVC = self.deselectedLegendViewController {
            self.addChildViewController(deselectedVC)
            deselectedVC.didMove(toParentViewController: self)
        }
        
        self.panGesture.addTarget(self, action: #selector(handlePanGesture))
        self.view.addGestureRecognizer(panGesture)
    }
    
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        
        self.currentContentHeight = 0.0
        let maxY = self.view.frame.size.height - (self.tabBarController?.tabBar.frame.size.height ?? 0.0) - self.grabberBarView.frame.size.height
        self.view.frame = CGRect(x: 0, y: maxY, width: self.view.frame.size.width, height: self.view.frame.size.height)
    }
    
    @objc func handlePanGesture(_ recognizer: UIPanGestureRecognizer) {
        
        let translation = recognizer.translation(in: self.view)
        switch recognizer.state {
        case .changed:
            self.view.center = CGPoint(x: self.view.center.x, y: self.view.center.y + translation.y)
            
            recognizer.setTranslation(.zero, in: self.view)
        case .ended:
            let endVelocity = recognizer.velocity(in: self.view)
            if (endVelocity.y > 0 && self.currentContentHeight > 0) {
                self.displayLegendAtCollapseLevel(collapseLevel: .fullyCollapsed, mapFeatures: nil)
            }
            else if endVelocity.y < 0 && self.currentContentHeight == 0 {
                // The legend is currently fully collapsed, let's bring it up to the deselected state
                self.displayLegendAtCollapseLevel(collapseLevel: .partiallyCollapsed, mapFeatures: nil)
            }
            else if endVelocity.y > 0 && self.currentContentHeight == 0 {
                self.displayLegendAtCollapseLevel(collapseLevel: .fullyCollapsed, mapFeatures: nil)
            }
            else if endVelocity.y < 0 && self.currentContentHeight > 0 {
                let maxY = self.view.frame.size.height - (self.tabBarController?.tabBar.frame.size.height ?? 0.0) *  self.traitCollection.displayScale - self.currentContentHeight - self.grabberBarView.frame.size.height
                UIView.animate(withDuration: 0.5, delay: 0.0, usingSpringWithDamping: 0.65, initialSpringVelocity: 0.5, options: [], animations: {
                    self.view.frame = CGRect(x: 0.0, y: maxY, width: self.view.frame.size.width, height: self.view.frame.size.height)
                }, completion: nil)
            }
        default:
            break
        }
    }
    
    //
    // MARK: - Map Legend Delegate
    //
    
    func displayLegendAtCollapseLevel(collapseLevel: LegendCollapseLevel, mapFeatures: Array<MapLegendFeature>?) {
        var maxY = self.view.frame.size.height - (self.tabBarController?.tabBar.frame.size.height ?? 0.0) *  self.traitCollection.displayScale
        let animationDuration = 0.5
        for subview in self.legendContainerView.subviews {
            UIView.animate(withDuration: animationDuration, animations: {
                subview.alpha = 0.0
            }) { (isCompleted) in
                subview.removeFromSuperview()
            }
        }
        
        switch collapseLevel {
        case .fullyCollapsed:
            self.currentContentHeight = 0.0
            UIView.animate(withDuration: animationDuration) {
                maxY -= self.grabberBarView.frame.size.height
                self.view.frame = CGRect(x: 0, y: maxY, width: self.view.frame.size.width, height: self.view.frame.size.height)
            }
            self.mapDelegate?.clearAllMapAnnotations()
        case .partiallyCollapsed:
            
            if let selectedFeatures = mapFeatures, selectedFeatures.count > 0 {
                if let features = mapFeatures, features.count == 1 {
                    if let legendDetailVC = self.legendDetailViewController {
                        legendDetailVC.selectedMapFeature = features.first
                        legendDetailVC.view.alpha = 1.0
                        self.legendContainerView.addSubview(legendDetailVC.view)
                        legendDetailVC.view.setNeedsLayout()
                    }
                }
                else if let features = mapFeatures, features.count > 1 {
                    if let legendTableVC = self.legendTableViewController {
                        legendTableVC.navigationController?.popToRootViewController(animated: false)
                        legendTableVC.selectedMapFeatures = features
                        legendTableVC.navigationController!.view.alpha = 1.0
                        legendTableVC.tableView.reloadData()
                        self.legendContainerView.addSubview(legendTableVC.navigationController!.view)
                        legendTableVC.view.setNeedsLayout()
                    }
                }
            }
            else {
                // There are no selected features on the map, so just show the deselected legend view
                if let deselectedVC = self.deselectedLegendViewController {
                    deselectedVC.view.alpha = 1.0
                    self.legendContainerView.addSubview(deselectedVC.view)
                }
            }
        case .notCollapsed:
            print("not collapsed")
        }
    }
    
    //
    // MARK: Legend Container Delegate
    //
    
    
    func animateContainerForContent(contentHeight: CGFloat) {
        self.currentContentHeight = contentHeight
        var legendContentHeight = contentHeight + self.grabberBarView.frame.size.height
        if self.traitCollection.displayScale == 3.0 {
            // no idea why this is required
            legendContentHeight += UIApplication.shared.statusBarFrame.height
        }
        let maxY = self.view.frame.size.height - (self.tabBarController?.tabBar.frame.size.height ?? 0.0) *  self.traitCollection.displayScale - legendContentHeight
       // self.view.frame = CGRect(x: 0, y: maxY, width: self.view.frame.size.width, height: self.view.frame.size.height)
        UIView.animate(withDuration: 0.5) {
            self.view.frame = CGRect(x: 0, y: maxY, width: self.view.frame.size.width, height: self.view.frame.size.height)
        }
    }
}
