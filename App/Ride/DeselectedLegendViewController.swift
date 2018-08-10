//
//  DeselectedLegendViewController.swift
//  Ride Report
//
//  Created by Heather Buletti on 7/19/18.
//  Copyright © 2018 Knock Softwae, Inc. All rights reserved.
//

import Foundation

class LegendTableViewCell : UITableViewCell {
    weak var mapControllerDelegate: MapControllerDelegate?
    
    @IBOutlet weak var layerSwitch: UISwitch!
    
    @IBAction func toggleLayer(_: AnyObject) {
        
    }
}

class DeselectedLegendViewController : UIViewController, UITableViewDelegate, UITableViewDataSource {
    @IBOutlet weak var tableView: UITableView!
    weak var legendContainerDelegate: LegendContainerDelegate?
    weak var mapControllerDelegate: MapControllerDelegate?
    
    let tableViewRowHeight: CGFloat = 49.0
    
    override func viewDidLoad() {
        super.viewDidLoad()
        
        self.tableView.bounces = false
    }
    
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        let contentHeight = CGFloat(self.tableView.numberOfRows(inSection: 0)) * self.tableViewRowHeight
        self.legendContainerDelegate?.animateContainerForContent(contentHeight: contentHeight)
    }
    
    // MARK: Table View Data Source and Delegate methods
    
    func numberOfSections(in tableView: UITableView) -> Int {
        return 1
    }
    
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        // one row for each of the route types and another for the DOT logo
        return NYCConstants.LegendRoutes.count + 1
    }
    
    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        if indexPath.row < NYCConstants.LegendRoutes.count {
            let legendCell: LegendTableViewCell = tableView.dequeueReusableCell(withIdentifier: "LegendCell") as! LegendTableViewCell
            if indexPath.row < NYCConstants.LegendRoutes.count {
                legendCell.textLabel?.text = NYCConstants.LegendRoutes[indexPath.row].rawValue
            }
            legendCell.layerSwitch.isHidden = true
            legendCell.layerSwitch.tintColor = NYCColorPalette.shared.dotGreen
            legendCell.layerSwitch.onTintColor = NYCColorPalette.shared.dotGreen
            var imageColor: UIColor?
            switch NYCConstants.LegendRoutes[indexPath.row] {
            case .protected:
                imageColor = NYCColorPalette.shared.protectedBikeLane
            case .conventional:
                imageColor = NYCColorPalette.shared.conventionalBikeLane
            case .shared:
                imageColor = NYCColorPalette.shared.sharedLane
            case .signedRoute:
                imageColor = NYCColorPalette.shared.signedRoute
            case .potentialPath:
                imageColor = NYCColorPalette.shared.potentialPath
            case .potentialRoute:
                imageColor = NYCColorPalette.shared.potentialRoute
            }
            legendCell.imageView?.image = LegendDetailViewController.laneImageWithColor(laneColor: imageColor!)
            return legendCell
        }
        else {
            let dotCell = tableView.dequeueReusableCell(withIdentifier: "DOTCell")
            dotCell?.textLabel?.text = ""
            dotCell?.tintColor = NYCColorPalette.shared.dotGreen
            return dotCell!
        }
       
    }
    
    func tableView(_ tableView: UITableView, titleForHeaderInSection section: Int) -> String? {
        return "Legend"
    }
    
    func tableView(_ tableView: UITableView, accessoryButtonTappedForRowWith indexPath: IndexPath) {
        // link to the DOT website
        if indexPath.row == NYCConstants.LegendRoutes.count {
            UIApplication.shared.openURL(URL(string: "http://www.nyc.gov/bikesmart")!)
        }
    }
    
    
    
}
