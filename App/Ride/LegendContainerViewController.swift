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

class LegendContainerViewController: UIViewController, MapLegendDelegate, LegendContainerDelegate {
    @IBOutlet weak var grabberBarView: UIView!
    @IBOutlet weak var legendContainerView: UIView!
    var legendTableViewController: LegendTableViewController?
    var selectedMapFeature: MapLegendFeature?
    var legendDetailViewController: LegendDetailViewController?
    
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

        let maxY = self.view.frame.size.height - (self.tabBarController?.tabBar.frame.size.height ?? 0.0)
        self.view.frame = CGRect(x: 0, y: maxY, width: self.view.frame.size.width, height: self.view.frame.size.height)
    }
    
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        
        self.view.frame = CGRect(x: 0, y: self.view.frame.maxY, width: self.view.frame.size.width, height: self.view.frame.size.height)
    }
    
    //
    // MARK: - Map Legend Delegate
    //
    
    func displayLegendAtCollapseLevel(collapseLevel: LegendCollapseLevel, mapFeatures: Array<MapLegendFeature>?, animated: Bool) {
        let maxY = self.view.frame.size.height - (self.tabBarController?.tabBar.frame.size.height ?? 0.0)
        switch collapseLevel {
        case .fullyCollapsed:
            UIView.animate(withDuration: 0.5) {
                self.view.frame = CGRect(x: 0, y: maxY, width: self.view.frame.size.width, height: self.view.frame.size.height)
            }
        case .partiallyCollapsed:
            self.view.frame = CGRect(x: 0, y: maxY, width: self.view.frame.size.width, height: self.view.frame.size.height)
            self.legendTableViewController?.removeFromParentViewController()
            self.legendDetailViewController?.removeFromParentViewController()
            
            for subview in self.legendContainerView.subviews {
                subview.removeFromSuperview()
            }
            
            if let features = mapFeatures, features.count == 1 {
                if let legendDetailVC = self.legendDetailViewController {
                    legendDetailVC.selectedMapFeature = features.first
                    self.addChildViewController(legendDetailVC)
                    self.legendContainerView.addSubview(legendDetailVC.view)
                    legendDetailVC.didMove(toParentViewController: self)
                }
            }
            else if let features = mapFeatures, features.count > 1 {
                if let legendTableVC = self.legendTableViewController {
                    let navController = UINavigationController(rootViewController: legendTableVC)
                    navController.setNavigationBarHidden(true, animated: false)
                    legendTableVC.selectedMapFeatures = features
                    legendTableVC.tableView.reloadData()
                    self.addChildViewController(navController)
                    self.legendContainerView.addSubview(navController.view)
                    navController.didMove(toParentViewController: self)
                }
            }
            
            
//            let legendContentHeight = CGFloat(self.legendContentDelegate?.legendContentHeight() ?? 0) + self.grabberBarView.frame.size.height
//            
//            self.view.frame = CGRect(x: 0, y: maxY, width: self.view.frame.size.width, height: self.view.frame.size.height)
//            UIView.animate(withDuration: 0.5) {
//                self.view.frame = CGRect(x: 0, y: maxY - CGFloat(legendContentHeight), width: self.view.frame.size.width, height: self.view.frame.size.height)
//            }
            
        case .notCollapsed:
            print("not collapsed")
        }
    }
    
    //
    // MARK: Legend Container Delegate
    //
    
    func animateContainerForContent(contentHeight: CGFloat) {
        let legendContentHeight = contentHeight + self.grabberBarView.frame.size.height
        let maxY = self.view.frame.size.height - (self.tabBarController?.tabBar.frame.size.height ?? 0.0)
        UIView.animate(withDuration: 0.5) {
            self.view.frame = CGRect(x: 0, y: maxY - legendContentHeight, width: self.view.frame.size.width, height: self.view.frame.size.height)
        }
    }
}
