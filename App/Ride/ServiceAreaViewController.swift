//
//  ServiceAreaViewController.swift
//  Ride Report
//
//  Created by Heather Buletti on 7/5/18.
//  Copyright © 2018 Knock Softwae, Inc. All rights reserved.
//

import Foundation

class ServiceAreaViewController: UITableViewController {
    
    private var serviceAreas: [String] = ["New York Metro"]
    
    override func viewDidLoad() {
        super.viewDidLoad()
        
        self.navigationItem.title = "Service Areas"
    }
    
    //
    // MARK: - Table View Delegate and Data Source
    //
    
    override func numberOfSections(in tableView: UITableView) -> Int {
        return 1
    }
    
    override func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return serviceAreas.count + 1
    }
    
    override func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        var cell = tableView.dequeueReusableCell(withIdentifier: "ServiceAreaCell")
        if cell == nil {
            cell = UITableViewCell(style: .default, reuseIdentifier: "ServiceAreaCell")
        }
        
        let serviceAreaOverride = UserDefaults.standard.value(forKey: UserDefaultsConstants.ServiceAreaOverride) as? String
        
        if indexPath.row == 0 {
            cell?.textLabel?.text = "Location Based"
            if serviceAreaOverride == nil {
                cell?.accessoryType = .checkmark
            }
            else {
                cell?.accessoryType = .none
            }
        }
        else {
            let currentRowServiceArea = serviceAreas[indexPath.row-1]
            cell?.textLabel?.text = currentRowServiceArea
            
            if serviceAreaOverride == currentRowServiceArea {
                cell?.accessoryType = .checkmark
            }
            else {
                cell?.accessoryType = .none
            }
        }
        
        return cell!
    }
    
    override func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        if indexPath.row == 0 {
            UserDefaults.standard.setValue(nil, forKey: UserDefaultsConstants.ServiceAreaOverride)
            // get the user's account status and set the service area from the result
            RideReportAPIClient.shared.syncStatus()
        }
        else {
            let selectedServiceArea = serviceAreas[indexPath.row-1]
            UserDefaults.standard.setValue(selectedServiceArea, forKey: UserDefaultsConstants.ServiceAreaOverride)
            RideReportAPIClient.shared.area = .area(name: selectedServiceArea, meters: UInt(10000), metersPerHour: UInt(1000), launched: true)
        }
        tableView.reloadData()
        NotificationCenter.default.post(name: NSNotification.Name(rawValue: NotificationConstants.ReloadMap), object: nil)
    }
}
