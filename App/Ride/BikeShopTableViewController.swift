//
//  SetupSubsidyInfoViewController.swift
//  Ride
//
//  Created by Heather Buletti on 6/2/22.
//  Copyright © 2022 Knock Softwae, Inc. All rights reserved.
//

import Foundation
import SwiftyJSON

class BikeShopTableViewController: UITableViewController {
    var bikeShops: Array<[String: Any]> = []
    var selectedBikeShop: String?
    
    override func viewDidLoad() {
        super.viewDidLoad()
        self.title = "Select a bike store"
        
        let path = Bundle.main.url(forResource: "DenverBikeShops", withExtension: "json")!
        guard let jsonData = try? Data(contentsOf: path) else {
            return
        }
        let bikeShopJson = try? JSON(data: jsonData)
        self.bikeShops = bikeShopJson!["stores"].object as! Array<[String: Any]>
    }
    
    
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
    }
    
    override func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = UITableViewCell()
        let bikeShop =  self.bikeShops[indexPath.row]
        let addresses: Array<String> = bikeShop["addresses"] as! Array<String>
        cell.textLabel?.text = bikeShop["name"] as! String
        cell.detailTextLabel?.text = addresses[0]
        
        if selectedBikeShop == bikeShop["name"] as! String {
            cell.accessoryType = .checkmark
        }
        
        return cell
    }
    
    override func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        let bikeShop =  self.bikeShops[indexPath.row]
        self.selectedBikeShop = bikeShop["name"] as! String
        tableView.reloadData()
    }
    
    override func numberOfSections(in tableView: UITableView) -> Int {
        return 1
    }
    
    override func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return self.bikeShops.count
    }
    
}
