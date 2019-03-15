//
//  NYCCitiBikeStationViewController.swift
//  Ride Report
//
//  Created by Brad Leege on 3/2/19.
//  Copyright © 2019 Knock Softwae, Inc. All rights reserved.
//

import Foundation
import UIKit

class NYCCitiBikeStationViewController: UIViewController {
    
    // MARK: - UI Compoents
    @IBOutlet weak var stationName: UILabel!
    @IBOutlet weak var bikes: UILabel!
    @IBOutlet weak var eBikes: UILabel!
    @IBOutlet weak var docks: UILabel!
    @IBOutlet weak var stationDataStackView: UIStackView!
    @IBOutlet weak var stationErrorStackView: UIStackView!
    
    private var isShowingError = false
    
    // MARK: - Delegates
    weak var legendContainerDelegate: LegendContainerDelegate?
    
    // MARK: - Bike Station Feature To Display
    var feature: MapLegendFeature? {
        didSet {
            loadCurrentStopData()
        }
    }
    
    // MARK: - NYC Bike Data Manager
    private let manager = NYCBikeManager()
    
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        if isShowingError {
            stationDataStackView.isHidden = true
            stationErrorStackView.isHidden = false
        } else {
            stationDataStackView.isHidden = false
            stationErrorStackView.isHidden = true
        }
    }
    
    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        
        self.legendContainerDelegate?.animateContainerForContent(contentHeight: contentHeight())
    }
    
    func contentHeight() -> CGFloat {
        var maxY: CGFloat = 0.0
        if isShowingError {
            maxY = stationErrorStackView.frame.maxY
        } else {
            maxY = stationDataStackView.frame.maxY
        }
        return maxY + 16
    }
    
    func loadCurrentStopData() {
        if let stationId = feature?.feature.attribute(forKey: "station_id") as? String, let name = feature?.feature.attribute(forKey: "name") as? String {
            stationName.text = name
            manager.getNYCBikeStationStatus(for: stationId) { [weak self] stationStatus, error in
                if let _ = error {
                    self?.showErrorView(showError: true)
                    return
               }

                if let status = stationStatus {
                    self?.bikes.text = String(status.num_bikes_available)
                    self?.eBikes.text = String(status.num_ebikes_available)
                    self?.docks.text = String(status.num_docks_available)
                    self?.showErrorView(showError: false)
                }
            }
        }
    }
    
    // Show the Error or Data Stop view as requested, but only if that view is not already visible.
    // This is to minimize relayout of View Hierarchy
    private func showErrorView(showError: Bool) {
        if showError {
            if stationErrorStackView.isHidden {
                self.stationErrorStackView.isHidden = false
                self.stationDataStackView.isHidden = true
                isShowingError = true
            }
        } else {
            if stationDataStackView.isHidden {
                self.stationErrorStackView.isHidden = true
                self.stationDataStackView.isHidden = false
                isShowingError = false
            }
        }
    }
}
