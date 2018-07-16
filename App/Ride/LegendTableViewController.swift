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
            
            self.legendContainerDelegate?.animateContainerForContent(contentHeight: CGFloat(self.legendContentHeight()))
        }
    }
    
    override func viewDidLoad() {
        super.viewDidLoad()
        
        let storyboard = UIStoryboard(name: "Maps", bundle: nil)
        self.legendDetailViewController = storyboard.instantiateViewController(withIdentifier: "legendDetailViewController") as? LegendDetailViewController
        self.legendDetailViewController?.loadView()
        self.legendDetailViewController?.legendContainerDelegate = self.legendContainerDelegate
    }
    
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
    }
    
    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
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
                let street = rowFeature.feature.attribute(forKey: "street") ?? ""
                switch routeClassForRow {
                case .protected:
                    laneColor = NYCColorPalette.shared.protectedBikeLane
                    cell?.textLabel?.text = "\(street) Protected Bike Lane"
                case .conventional:
                    laneColor = NYCColorPalette.shared.conventionalBikeLane
                    cell?.textLabel?.text = "\(street) Conventional Bicycle Lane"
                case .shared:
                    laneColor = NYCColorPalette.shared.sharedLane
                    cell?.textLabel?.text = "\(street) Shared Lane"
                }
                cell?.detailTextLabel?.text = nil
            }
            cell?.accessoryType = .disclosureIndicator
            cell?.selectionStyle = .none
            cell?.imageView?.image = LegendDetailViewController.laneImageWithColor(laneColor: laneColor)
        case .bikeshareStation:
            cell?.textLabel?.text = rowFeature.feature.attribute(forKey: "stations__s") as? String
            cell?.detailTextLabel?.text = nil
            cell?.accessoryType = .none
            cell?.imageView?.image = UIImage(named: "citibike")
        case .railStation:
            cell?.textLabel?.text = rowFeature.feature.attribute(forKey: "name") as? String
            cell?.detailTextLabel?.text = "Lines: \(rowFeature.feature.attribute(forKey: "line") as? String ?? "")"
            cell?.accessoryType = .none
            cell?.imageView?.image = UIImage(named: "mta")
        case .bikeShop:
            cell?.textLabel?.text = rowFeature.feature.attribute(forKey: "Business_N") as? String
            if let streetNumber = rowFeature.feature.attribute(forKey: "Building_N") as? String, let streetName = rowFeature.feature.attribute(forKey: "St_Name") as? String {
                cell?.detailTextLabel?.text = "\(streetNumber) \(streetName)"
            }
            cell?.accessoryType = .none
            cell?.imageView?.image = UIImage(named: "bike_service")
        }
        
        cell?.textLabel?.adjustsFontSizeToFitWidth = true
        
        return cell!
    }
    
    override func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        if let legendDetailViewController = self.legendDetailViewController {
            let mapFeature = self.tableRowData[indexPath.row].associatedMapFeature
            legendDetailViewController.selectedMapFeature = mapFeature
            self.navigationController?.pushViewController(legendDetailViewController, animated: true)
        }
    }
    
//    override func tableView(_ tableView: UITableView, accessoryButtonTappedForRowWith indexPath: IndexPath) {
//
//    }
    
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
    
    func legendContentHeight() -> Int {
        return 49 * self.tableView.numberOfRows(inSection: 0)
    }
    
    //
    // MARK: - Map Legend Delegate
    //
    
//    func displayLegendAtCollapseLevel(collapseLevel: LegendCollapseLevel, mapFeature: MapFeature?, animated: Bool) {
//        self.selectedMapFeature = mapFeature
//        self.tableView.reloadData()
//        let maxY = self.tableView.frame.size.height - (self.tabBarController?.tabBar.frame.size.height ?? 0.0)
//        switch collapseLevel {
//        case .fullyCollapsed:
//            UIView.animate(withDuration: 0.5) {
//                self.navigationController?.view.frame = CGRect(x: 0, y: maxY, width: self.tableView.frame.size.width, height: self.tableView.frame.size.height)
//            }
//        case .partiallyCollapsed:
//            let partiallyCollapsedThreshold = 49.0 * CGFloat(self.tableView.numberOfRows(inSection: 0)) + self.tableView.sectionHeaderHeight
//        
//            self.navigationController?.view.frame = CGRect(x: 0, y: maxY, width: self.tableView.frame.size.width, height: self.tableView.frame.size.height)
//            UIView.animate(withDuration: 0.5) {
//                self.navigationController?.view.frame = CGRect(x: 0, y: maxY - partiallyCollapsedThreshold, width: self.tableView.frame.size.width, height: self.tableView.frame.size.height)
//            }
//        
//        case .notCollapsed:
//            print("not collapsed")
//        }
//    }
}
