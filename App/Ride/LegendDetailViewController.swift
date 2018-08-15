//
//  LegendDetailViewController.swift
//  Ride Report
//
//  Created by Heather Buletti on 6/29/18.
//  Copyright © 2018 Knock Softwae, Inc. All rights reserved.
//

import Foundation


class LegendDetailViewController: UIViewController {
    @IBOutlet weak var titleLabel: UILabel!
    @IBOutlet weak var detailLabel: UILabel!
    @IBOutlet weak var imageView: UIImageView!
    @IBOutlet weak var contentStackView: UIStackView!
    @IBOutlet weak var imageWidthConstraint: NSLayoutConstraint!
    @IBOutlet weak var imageHeightConstraint: NSLayoutConstraint!
    @IBOutlet weak var detailLabelHeightConstraint: NSLayoutConstraint!
    weak var legendContainerDelegate: LegendContainerDelegate?
    
    override var prefersStatusBarHidden: Bool {
        return true
    }
    
    var selectedMapFeature: MapLegendFeature! {
        didSet {
            switch selectedMapFeature.featureType {
            case .route:
                var laneColor = NYCColorPalette.shared.protectedBikeLane
                var laneDescription = "Bike Lane"
                if let routeClass = selectedMapFeature.routeClasses.first {
                    switch routeClass {
                    case .protected:
                        laneColor = NYCColorPalette.shared.protectedBikeLane
                        laneDescription = "Protected Bike Lane"
                    case .conventional:
                        laneColor = NYCColorPalette.shared.conventionalBikeLane
                        laneDescription = "Conventional Bicycle Lane"
                    case .shared:
                        laneColor = NYCColorPalette.shared.sharedLane
                        laneDescription = "Shared Lane"
                    case .signed:
                        laneColor = NYCColorPalette.shared.signedRoute
                        laneDescription = "Signed Route"
                    case .dirtTrail:
                        laneColor = NYCColorPalette.shared.dirtTrail
                        laneDescription = "Dirt Trail"
                    case .potentialPath:
                        laneColor = NYCColorPalette.shared.potentialPath
                        laneDescription = "Potential Bike Path"
                    case .potentialRoute:
                        laneColor = NYCColorPalette.shared.potentialRoute
                        laneDescription = "Potential Bike Route"
                    }
                
                    self.imageView.image = LegendDetailViewController.laneImageWithColor(laneColor: laneColor)
                    self.imageWidthConstraint.constant = self.imageView.image?.size.width ?? 0
                    self.imageHeightConstraint.constant = self.titleLabel.frame.size.height
                    self.imageView.contentMode = .center
                }
                
                let street = selectedMapFeature.feature.attribute(forKey: "street") ?? selectedMapFeature.feature.attribute(forKey: "Street") ?? ""
                if let comment = selectedMapFeature.feature.attribute(forKey: "comments") as? String {
                    self.titleLabel.text = "\(street) \(laneDescription)"
                    self.detailLabel.text = comment
                }
                else {
                    self.titleLabel.text = "\(laneDescription)"
                    self.detailLabel.text = "\(street)"
                }
            case .bikeshareStation:
                self.imageView.image = UIImage(named: "citibike")
                self.titleLabel.text = "Citi Bike Station"
                self.detailLabel.text = selectedMapFeature.feature.attribute(forKey: "name") as? String
            case .railStation:
                self.imageView.image = UIImage(named: "mta")
                
                self.titleLabel.text = selectedMapFeature.feature.attribute(forKey: "name") as? String
                self.detailLabel.text = "Lines: \(selectedMapFeature.feature.attribute(forKey: "line") as? String ?? "")"
            case .bikeShop:
                self.imageView.image = UIImage(named: "bike_service")
                self.titleLabel.text = selectedMapFeature.feature.attribute(forKey: "Business_N") as? String
                if let streetNumber = selectedMapFeature.feature.attribute(forKey: "Building_N") as? String, let streetName = selectedMapFeature.feature.attribute(forKey: "St_Name") as? String {
                    self.detailLabel.text = "\(streetNumber) \(streetName)"
                }
            case .accessPoint:
                self.imageView.image = UIImage.circle(diameter: 20.0, color: NYCColorPalette.shared.accessPoint)
                self.titleLabel.text = "Greenway Access Point"
                self.detailLabel.text = ""
            case .callout:
                self.titleLabel.text = selectedMapFeature.feature.attribute(forKey: "callout_comments") as? String
                self.detailLabel.text = ""
                self.detailLabelHeightConstraint.constant = 0.0
                self.imageView.image = UIImage(named: "info")
            }
            self.imageWidthConstraint.constant = self.imageView.image == nil ? 0.0 : (self.imageView.image?.size.width)!
        }
    }
    
    required init?(coder aDecoder: NSCoder) {
        super.init(coder: aDecoder)
    }
    
    override func viewDidLoad() {
        super.viewDidLoad()
        
        self.titleLabel.adjustsFontSizeToFitWidth = true
        self.detailLabel.adjustsFontSizeToFitWidth = true
        
        self.detailLabelHeightConstraint = NSLayoutConstraint(item: self.detailLabel, attribute: .height, relatedBy: .greaterThanOrEqual, toItem: nil, attribute: .height, multiplier: 1.0, constant: 18.0)
        self.detailLabel.numberOfLines = 0
        self.detailLabel.lineBreakMode = .byClipping
        self.detailLabel.adjustsFontSizeToFitWidth = true
    }
    
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
    }
    
    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
    }
    
    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        self.legendContainerDelegate?.animateContainerForContent(contentHeight: self.legendContentHeight())
    }
    
    func legendContentHeight() -> CGFloat {
        return max(self.contentStackView.frame.size.height, self.imageView.frame.size.height)  + 8.0
    }
    
    //
    // MARK: Helper methods
    //
    
    static func laneImageWithColor(laneColor: UIColor) -> UIImage? {
        let laneColorView = UIView(frame: CGRect(x: 0, y: 0, width: 50.0, height: 10.0))
        laneColorView.layer.cornerRadius = 5.0
        laneColorView.clipsToBounds = true
        laneColorView.backgroundColor = laneColor
        
        UIGraphicsBeginImageContextWithOptions(laneColorView.frame.size, false, 0.0)
        laneColorView.layer.render(in: UIGraphicsGetCurrentContext()!)
        let image = UIGraphicsGetImageFromCurrentImageContext()
        UIGraphicsEndImageContext()
        
        return image
    }
}
