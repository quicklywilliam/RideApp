//
//  SetupSubsidyInfoViewController.swift
//  Ride
//
//  Created by Heather Buletti on 6/2/22.
//  Copyright © 2022 Knock Softwae, Inc. All rights reserved.
//

import Foundation
import SwiftyJSON
import Mixpanel

class BikeShopTableViewController: UITableViewController {
    var bikeShops: Array<[String: Any]> = []
    
    override func viewDidLoad() {
        super.viewDidLoad()
        self.title = "Select a bike store"
        
        let path = Bundle.main.url(forResource: "DenverBikeShops", withExtension: "json")!
        guard let jsonData = try? Data(contentsOf: path) else {
            return
        }
        let bikeShopJson = try? JSON(data: jsonData)
        self.bikeShops = bikeShopJson!["stores"].object as! Array<[String: Any]>
        
        Mixpanel.mainInstance().track(event: "Opened bike shop picker")
    }
    
    
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
    }
    
    override func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let selectedBikeShop = Profile.profile().purchaseStore
        let cell = UITableViewCell(style: .subtitle, reuseIdentifier: "bikeShopCell")
        if indexPath.row == 0 {
            cell.textLabel?.text = "I don't know"
            if selectedBikeShop == "I don't know" {
                cell.accessoryType = .checkmark
            }
            
        }
        else {
            let bikeShop =  self.bikeShops[indexPath.row - 1]
            let addresses: Array<String> = bikeShop["addresses"] as! Array<String>
            cell.textLabel?.text = bikeShop["name"] as? String
            cell.detailTextLabel?.text = addresses[0]
            
            if selectedBikeShop == bikeShop["name"] as? String {
                cell.accessoryType = .checkmark
            }
        }
        
        return cell
    }
    
    override func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        var selectedBikeShop = ""
        if indexPath.row == 0 {
            // User selected I don't know
            selectedBikeShop = "I don't know"
        }
        else {
            let bikeShop =  self.bikeShops[indexPath.row - 1]
            selectedBikeShop = bikeShop["name"] as! String
        }
        
        Profile.profile().purchaseStore = selectedBikeShop
        tableView.reloadData()
        
        
        self.dismiss(animated: true)
    }
    
    override func numberOfSections(in tableView: UITableView) -> Int {
        return 1
    }
    
    override func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        // We'll return the number of bike shops plus one for an I don't know option
        return self.bikeShops.count + 1
    }
    
}
