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
        self.tableView.sizeToFit()
    }
    
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        self.tableView.reloadData()
    }
    
    // MARK: Table View Data Source and Delegate methods
    
    func numberOfSections(in tableView: UITableView) -> Int {
        return 2
    }
    
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        // one row for each of the route types and another for the DOT logo and another for biking laws
        if section == 0 {
            return NYCConstants.LegendRoutes.count
        }
        else {
            return 2
        }
    }
    
    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        if indexPath.section == 1 && indexPath.row == 0 {
            UIApplication.shared.openURL(URL(string: NYCConstants.BikeSafetyLink)!) // link to the biking laws
        }
        else if indexPath.section == 1 && indexPath.row == 1 {
            UIApplication.shared.openURL(URL(string: NYCConstants.DotBikingLink)!) // link to the DOT website
        }
    }
    
    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        if indexPath.section == 0 {
            let legendCell: LegendTableViewCell = tableView.dequeueReusableCell(withIdentifier: "LegendCell") as! LegendTableViewCell
            if indexPath.row < NYCConstants.LegendRoutes.count {
                legendCell.textLabel?.text = NYCConstants.LegendRoutes[indexPath.row].rawValue
            }
            legendCell.textLabel?.adjustsFontSizeToFitWidth = true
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
        else if indexPath.section == 1 && indexPath.row == 0 {
            let bikingLawsCell = UITableViewCell(style: .default, reuseIdentifier: "bikinglaws")
            bikingLawsCell.textLabel?.text = "NYC Bike Safety"
            bikingLawsCell.accessoryView = UIImageView(image: UIImage(named: "safari"))
            bikingLawsCell.isSelected = false
            return bikingLawsCell
        }
        else {
            let dotCell = tableView.dequeueReusableCell(withIdentifier: "DOTCell")
            dotCell?.textLabel?.text = ""
            dotCell?.tintColor = NYCColorPalette.shared.dotGreen
            dotCell?.accessoryView = UIImageView(image: UIImage(named: "safari"))
            dotCell?.isSelected = false
            return dotCell!
        }
    }
    
    func tableView(_ tableView: UITableView, titleForHeaderInSection section: Int) -> String? {
        var headerTitle = ""
        if section == 0 {
            headerTitle = "Legend"
        }
        return headerTitle
    }
    
    func tableView(_ tableView: UITableView, heightForHeaderInSection section: Int) -> CGFloat {
        return section == 0 ? 30.0 : 20.0
    }
    
    func tableView(_ tableView: UITableView, heightForFooterInSection section: Int) -> CGFloat {
        return 0.0
    }
    
    func legendContentHeight() -> CGFloat {
        return min(self.tableView.contentSize.height, self.legendContainerDelegate?.maxContentHeight() ?? 0.0)
    }
    
}
