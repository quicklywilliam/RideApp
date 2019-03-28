//
//  LegendTableViewController.swift
//  Ride Report
//
//  Created by Heather Buletti on 7/9/18.
//  Copyright © 2018 Knock Softwae, Inc. All rights reserved.
//

import Foundation

enum LegendCollapseLevel {
    case fullyCollapsed
    case partiallyCollapsed
    case notCollapsed
}

struct RowData {
    var associatedMapFeature: MapLegendFeature
    var routeClass: RouteClassification?
}

class LegendTableViewController: UITableViewController {
    var tableRowData: Array<RowData> = Array() // This could be either a feature itself or a route classification
    var routeClassifications: Array<RouteClassification>?
    weak var legendContainerDelegate: LegendContainerDelegate?
    var legendDetailViewController: LegendDetailViewController?
    var nycCitiBikeStationViewContoller: NYCCitiBikeStationViewController?
    
    override var prefersStatusBarHidden: Bool {
        return true
    }
    
    var selectedMapFeatures: Array<MapLegendFeature> = Array() {
        didSet {
            self.tableRowData.removeAll()
            let routeFeatures = selectedMapFeatures.filter( { (feature: MapLegendFeature) -> Bool in
                return feature.featureType == .route
            })
            let bikeShareFeatures = selectedMapFeatures.filter( { (feature: MapLegendFeature) -> Bool in
                return feature.featureType == .bikeshareStation
            })
            let railStationFeatures = selectedMapFeatures.filter( { (feature: MapLegendFeature) -> Bool in
                return feature.featureType == .railStation
            })
            let bikeShopFeatures = selectedMapFeatures.filter( { (feature: MapLegendFeature) -> Bool in
                return feature.featureType == .bikeShop
            })
            let accessPointFeatures = selectedMapFeatures.filter( { (feature: MapLegendFeature) -> Bool in
                return feature.featureType == .accessPoint
            })
            let calloutFeatures = selectedMapFeatures.filter { (feature: MapLegendFeature) -> Bool in
                return feature.featureType == .callout
            }
            
            for feature: MapLegendFeature in routeFeatures {
                for routeClass in feature.routeClasses {
                    let rowData = RowData(associatedMapFeature: feature, routeClass: routeClass)
                    self.tableRowData.append(rowData)
                }
            }
            for feature: MapLegendFeature in bikeShareFeatures {
                let rowData = RowData(associatedMapFeature: feature, routeClass: nil)
                self.tableRowData.append(rowData)
            }
            for feature: MapLegendFeature in railStationFeatures {
                let rowData = RowData(associatedMapFeature: feature, routeClass: nil)
                self.tableRowData.append(rowData)
            }
            for feature: MapLegendFeature in bikeShopFeatures {
                let rowData = RowData(associatedMapFeature: feature, routeClass: nil)
                self.tableRowData.append(rowData)
            }
            for feature: MapLegendFeature in accessPointFeatures {
                let rowData = RowData(associatedMapFeature: feature, routeClass: nil)
                self.tableRowData.append(rowData)
            }
            for feature: MapLegendFeature in calloutFeatures {
                let rowData = RowData(associatedMapFeature: feature, routeClass: nil)
                self.tableRowData.append(rowData)
            }
            
            self.legendContainerDelegate?.animateContainerForContent(contentHeight: self.legendContentHeight())
        }
    }
    
    override func viewDidLoad() {
        super.viewDidLoad()
        
        let storyboard = UIStoryboard(name: "Maps", bundle: nil)
        self.legendDetailViewController = storyboard.instantiateViewController(withIdentifier: "legendDetailViewController") as? LegendDetailViewController
        self.legendDetailViewController?.loadView()
        self.legendDetailViewController?.legendContainerDelegate = self.legendContainerDelegate
        
        self.nycCitiBikeStationViewContoller = storyboard.instantiateViewController(withIdentifier: "nycCitiBikeStationViewController") as? NYCCitiBikeStationViewController
        self.nycCitiBikeStationViewContoller?.loadView()
        self.nycCitiBikeStationViewContoller?.legendContainerDelegate = self.legendContainerDelegate
        
        self.tableView.tableFooterView = UIView()
        self.tableView.bounces = false
    }
    
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
    }
    
    //
    // MARK: UITableView data source and delegate methods
    
    override func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        var cell = tableView.dequeueReusableCell(withIdentifier: "routeClassCell")
        if cell == nil {
            cell = UITableViewCell(style: .subtitle, reuseIdentifier: "routeClassCell")
        }
        let rowData = self.tableRowData[indexPath.row]
        let rowFeature = rowData.associatedMapFeature
        switch rowFeature.featureType {
        case .route:
            var laneColor: UIColor = .clear
            if let routeClassForRow = rowData.routeClass {
                switch routeClassForRow {
                case .protected:
                    laneColor = NYCColorPalette.shared.protectedBikeLane
                    cell?.textLabel?.text = "Protected Bike Lane"
                case .conventional:
                    laneColor = NYCColorPalette.shared.conventionalBikeLane
                    cell?.textLabel?.text = "Conventional Bicycle Lane"
                case .shared:
                    laneColor = NYCColorPalette.shared.sharedLane
                    cell?.textLabel?.text = "Shared Lane"
                case .signed:
                    laneColor = NYCColorPalette.shared.signedRoute
                    cell?.textLabel?.text = "Signed Route"
                case .dirtTrail:
                    laneColor = NYCColorPalette.shared.dirtTrail
                    cell?.textLabel?.text = "Dirt Trail"
                case .potentialPath:
                    laneColor = NYCColorPalette.shared.potentialPath
                    cell?.textLabel?.text = "Potential Bike Path"
                case .potentialRoute:
                    laneColor = NYCColorPalette.shared.potentialRoute
                    cell?.textLabel?.text = "Potential Bike Route"
                }
                let street = rowFeature.feature.attribute(forKey: "street") as? String ?? ""
                cell?.detailTextLabel?.text = street
            }
            if rowFeature.feature.attribute(forKey: "comments") as? String != nil {
                cell?.accessoryType = .disclosureIndicator
            }
            else {
                cell?.accessoryType = .none
            }
            cell?.selectionStyle = .none
            cell?.imageView?.image = LegendDetailViewController.laneImageWithColor(laneColor: laneColor)
        case .bikeshareStation:
            cell?.textLabel?.text = "Citi Bike Station"
            cell?.detailTextLabel?.text = rowFeature.feature.attribute(forKey: "name") as? String
            cell?.accessoryType = .disclosureIndicator
            cell?.imageView?.image = UIImage(named: "citibike")
            cell?.selectionStyle = .none
        case .railStation:
            cell?.textLabel?.text = rowFeature.feature.attribute(forKey: "name") as? String
            cell?.detailTextLabel?.text = "Lines: \(rowFeature.feature.attribute(forKey: "line") as? String ?? "")"
            cell?.accessoryType = .none
            cell?.imageView?.image = UIImage(named: "mta")
            cell?.selectionStyle = .none
        case .accessPoint:
            cell?.textLabel?.text = "Greenway Access Point"
            cell?.detailTextLabel?.text = ""
            cell?.accessoryType = .none
            cell?.imageView?.image = UIImage.circle(diameter: 20.0, color: NYCColorPalette.shared.accessPoint)
            cell?.selectionStyle = .none
        case .bikeShop:
            cell?.textLabel?.text = rowFeature.feature.attribute(forKey: "Business_N") as? String
            if let streetNumber = rowFeature.feature.attribute(forKey: "Building_N") as? String, let streetName = rowFeature.feature.attribute(forKey: "St_Name") as? String {
                cell?.detailTextLabel?.text = "\(streetNumber) \(streetName)"
            }
            cell?.accessoryType = .none
            cell?.imageView?.image = UIImage(named: "bike_service")
            cell?.selectionStyle = .none
        case .callout:
            cell?.textLabel?.text = rowFeature.feature.attribute(forKey: "callout_comments") as? String
            cell?.textLabel?.lineBreakMode = .byTruncatingTail
            cell?.textLabel?.numberOfLines = 1
            cell?.detailTextLabel?.text = ""
            cell?.accessoryType = .disclosureIndicator
            cell?.imageView?.image = UIImage(named: "info")
        }
        
        cell?.textLabel?.lineBreakMode = .byTruncatingTail
        
        return cell!
    }
    
    override func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        if let legendDetailViewController = self.legendDetailViewController, let nycCitiBikeStationViewContoller = self.nycCitiBikeStationViewContoller {
            let mapFeature = self.tableRowData[indexPath.row].associatedMapFeature
            if mapFeature.featureType == .callout || (mapFeature.featureType == .route && mapFeature.feature.attribute(forKey: "comments") != nil) {
                legendDetailViewController.selectedMapFeature = mapFeature
                if !(self.navigationController?.topViewController is LegendDetailViewController) {
                    self.navigationController?.pushViewController(legendDetailViewController, animated: true)
                }
            } else if mapFeature.featureType == .bikeshareStation {
                legendContainerDelegate?.deselectAllFeaturesExceptFor(selected: mapFeature)
                legendDetailViewController.selectedMapFeature = mapFeature
                if !(self.navigationController?.topViewController is NYCCitiBikeStationViewController) {
                    nycCitiBikeStationViewContoller.feature = mapFeature
                    self.navigationController?.pushViewController(nycCitiBikeStationViewContoller, animated: true)
                }
            }
        }
    }
    
    override func tableView(_ tableView: UITableView, heightForRowAt indexPath: IndexPath) -> CGFloat {
        return 49.0
    }
    
    override func numberOfSections(in tableView: UITableView) -> Int {
        return 1
    }
    
    override func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return tableRowData.count
    }
    
    
    //
    // MARK: Helper methods
    //
    
    func legendContentHeight() -> CGFloat {
        let rowHeights = CGFloat(49 * self.selectedMapFeatures.count)
        return min(rowHeights, self.legendContainerDelegate?.maxContentHeight() ?? 0.0)
    }
}
