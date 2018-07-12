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
    weak var legendContainerDelegate: LegendContainerDelegate?
    
    var selectedMapFeature: MapLegendFeature! {
        didSet {
            switch selectedMapFeature.featureType {
            case .route:
                let laneColor = NYCColorPalette.shared.protectedBikeLane
                let street = selectedMapFeature.feature.attribute(forKey: "street") ?? ""
                self.titleLabel.text = "\(street) Bike Lane"
//                switch routeClassForRow {
//                case .protected:
//                    laneColor = NYCColorPalette.shared.protectedBikeLane
//                    cell?.textLabel?.text = "\(street) Protected Bike Lane"
//                case .conventional:
//                    laneColor = NYCColorPalette.shared.conventionalBikeLane
//                    cell?.textLabel?.text = "\(street) Conventional Bicycle Lane"
//                case .shared:
//                    laneColor = NYCColorPalette.shared.sharedLane
//                    cell?.textLabel?.text = "\(street) Shared Lane"
//                }
                if let comment = selectedMapFeature.feature.attribute(forKey: "comments") as? String {
                    self.detailLabel.text = comment
                }
                else {
                    self.detailLabel.text = nil
                }
                self.imageView.image = LegendDetailViewController.laneImageWithColor(laneColor: laneColor)
            case .bikeshareStation:
                self.imageView.image = UIImage(named: "citibike")
                self.titleLabel.text = selectedMapFeature.feature.attribute(forKey: "stations__s") as? String
                self.detailLabel.text = ""
            case .railStation:
                self.imageView.image = UIImage(named: "mta")
                self.titleLabel.text = selectedMapFeature.feature.attribute(forKey: "name") as? String
                self.detailLabel.text = "Lines: \(selectedMapFeature.feature.attribute(forKey: "line") as? String ?? "")"
            }
            self.legendContainerDelegate?.animateContainerForContent(contentHeight: self.legendContentHeight())
        }
    }
    
    required init?(coder aDecoder: NSCoder) {
        super.init(coder: aDecoder)
    }
    
    override func viewDidLoad() {
        super.viewDidLoad()
        
        self.titleLabel.adjustsFontSizeToFitWidth = true
        self.detailLabel.adjustsFontSizeToFitWidth = true
    }
    
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
    }
    
    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
    }
    
    func legendContentHeight() -> CGFloat {
        let textHeight = self.titleLabel.frame.size.height
        if let detailText = self.detailLabel.text, detailText.count > 0 {
            textHeight = self.contentStackView.frame.size.height
        }
        return max(textHeight, self.imageView.frame.size.height)  + 8.0
    }
    
    //
    // MARK: Helper methods
    //
    
    static func laneImageWithColor(laneColor: UIColor) -> UIImage? {
        
        let laneColorView = UIView(frame: CGRect(x: 0, y: 0, width: 50.0, height: 20.0))
        laneColorView.layer.cornerRadius = 5.0
        laneColorView.clipsToBounds = true
        laneColorView.backgroundColor = laneColor
        
        UIGraphicsBeginImageContext(laneColorView.frame.size)
        laneColorView.layer.render(in: UIGraphicsGetCurrentContext()!)
        let image = UIGraphicsGetImageFromCurrentImageContext()
        UIGraphicsEndImageContext()
        
        return image
    }
}
