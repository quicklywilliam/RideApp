//
//  StressMapViewController.swift
//  Ride Report
//
//  Created by Heather Buletti on 7/6/18.
//  Copyright © 2018 Knock Softwae, Inc. All rights reserved.
//

import Foundation

class StressMapViewController: MapViewController {
    
    let styleURL = URL(string: "https://tiles.ride.report/styles/v8/heatmap-style.json")
    
    override func viewDidLoad() {
        super.viewDidLoad()
        
        self.mapView.styleURL = styleURL
        
    }
}
