//
//  TrophyViewController.swift
//  Ride
//
//  Created by William Henderson on 4/25/17.
//  Copyright © 2017 Knock Softwae, Inc. All rights reserved.
//

import Foundation
import SwiftyJSON
import Presentr
import CocoaLumberjack

class TrophyViewController: UIViewController, TrophyProgressButtonDelegate {
    var trophyProgress: TrophyProgress? = nil
    
    private static let viewSizePercentageWidth: CGFloat = 0.8
    private static let viewSizeHeight: CGFloat = 475
    
    @IBOutlet weak var miniTrophyProgressButton: TrophyProgressButton!
    @IBOutlet weak var trophyProgressButton: TrophyProgressButton!
    @IBOutlet weak var descriptionLabel: UILabel!
    //@IBOutlet weak var rewardMessageLabel: UILabel!
    @IBOutlet weak var rewardExpiresLabel: UILabel!
    @IBOutlet weak var detailLabel: UILabel!
    @IBOutlet weak var moreInfoTextView: UITextView!
    
    @IBOutlet weak var rewardImageView: UIImageView!
    @IBOutlet weak var rewardOrganizationName: UILabel!
    @IBOutlet weak var redeeemRewardButton: UIButton!
    
    private var borderLayer: CALayer?
    
    private var shouldShowTrophyProgressView = true
    private var sparkleInColor: UIColor?
    
    static func presenter()-> Presentr {
        let width = ModalSize.fluid(percentage: Float(TrophyViewController.viewSizePercentageWidth))
        let height = ModalSize.custom(size: 475)
        let center = ModalCenterPosition.center
        let customType = PresentationType.custom(width: width, height: height, center: center)
        
        let customPresenter = Presentr(presentationType: customType)
        customPresenter.transitionType = .coverVertical
        customPresenter.dismissTransitionType = .coverVertical
        customPresenter.dismissOnSwipe = true
        customPresenter.dismissOnSwipeDirection = .bottom
        customPresenter.roundCorners = true
        customPresenter.backgroundColor = ColorPallete.shared.darkGrey
        customPresenter.backgroundOpacity = 0.8
        
        return customPresenter
    }

    
    override func viewDidLoad() {
        super.viewDidLoad()
        
        let tapRecognizer = UITapGestureRecognizer(target: self, action: #selector(TrophyViewController.didTapMoreInfo(_:)))
        self.moreInfoTextView.addGestureRecognizer(tapRecognizer)
        self.moreInfoTextView.isSelectable = true
        self.moreInfoTextView.isEditable = false
        
        self.trophyProgressButton.delegate = self
        self.miniTrophyProgressButton.delegate = self
        
        refreshUI()
        
        if trophyProgress != nil && trophyProgress!.count >= 1 {
            self.trophyProgressButton.layer.opacity = 0.0
        }
    }
    
    let sparkleDX: CGFloat = -40
    let sparkleDY: CGFloat = -60
    func didFinishInitialRendering(color: UIColor?) {
        let sparkleColor = color ?? ColorPallete.shared.brightBlue
        self.sparkleInColor = sparkleColor
        if shouldSparkleIn {
            self.view.sparkle(sparkleColor, inRect: self.trophyProgressButton.frame.insetBy(dx: sparkleDX, dy: sparkleDY))
        }
    }
    
    private var shouldSparkleIn = false
    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        
        guard let trophyProgress = trophyProgress else {
            return
        }
        
        if shouldShowTrophyProgressView {
            if trophyProgress.count >= 1 {
                self.trophyProgressButton.fadeIn()
                if let color = sparkleInColor {
                    self.view.sparkle(color, inRect: self.trophyProgressButton.frame.insetBy(dx: sparkleDX, dy: sparkleDY))
                } else {
                    shouldSparkleIn = true
                }
            } else {
                self.trophyProgressButton.isHidden = false
                self.rewardImageView.image = nil
            }
        }
    }
    
    private func lastEarnedSubstring(fromDate date: Date)->String{
        if date.isToday() || date.isYesterday() {
            return date.colloquialDate()
        } else {
            return String(format:"on %@", date.colloquialDate())
        }
    }
    
    @objc func didTapMoreInfo(_ tapGesture: UIGestureRecognizer) {
        if tapGesture.state != UIGestureRecognizerState.ended {
            return
        }
        
        if let url = trophyProgress?.moreInfoUrl {
            if #available(iOS 10.0, *) {
                UIApplication.shared.open(url, options: [:], completionHandler: nil)
            }
            else {
                UIApplication.shared.openURL(url)
            }
        }
    }
    
    private func refreshUI() {
        guard let trophyProgress = trophyProgress else {
            return
        }
        
        self.trophyProgressButton.trophyProgress = trophyProgress
        self.trophyProgressButton.showsCount = false
        
        self.descriptionLabel.text = trophyProgress.body ?? TrophyProgress.emptyBodyPlaceholderString
        
        self.miniTrophyProgressButton.trophyProgress = trophyProgress
        self.miniTrophyProgressButton.showsCount = false
        
        self.trophyProgressButton.isHidden = false
        self.rewardImageView.isHidden = true
        self.miniTrophyProgressButton.isHidden = true
        self.rewardOrganizationName.isHidden = true

        self.redeeemRewardButton.isHidden = true
        
        self.shouldShowTrophyProgressView = true
        
        if let imageURL = trophyProgress.imageURL {
            self.trophyProgressButton.isHidden = true
            self.shouldShowTrophyProgressView = false
            self.rewardImageView.isHidden = false
            self.miniTrophyProgressButton.isHidden = false
            self.rewardImageView.kf.setImage(with: imageURL)
        }
        
        if let reward = trophyProgress.reward {
            if let orgName = reward.organizationName {
                self.rewardOrganizationName.isHidden = false
                self.rewardOrganizationName.text = orgName
            }

            if let description = reward.description, reward.description.count > 0 {
                self.redeeemRewardButton.isHidden = false
            }
            else {
                self.redeeemRewardButton.isHidden = true
            }

            
            if self.borderLayer == nil {
                let borderWidth: CGFloat = 4

                let borderLayer = CAShapeLayer()
                borderLayer.fillColor = UIColor.clear.cgColor
                borderLayer.strokeColor = ColorPallete.shared.goodGreen.cgColor
                borderLayer.lineWidth = borderWidth
                borderLayer.lineJoin = kCALineJoinRound
                borderLayer.lineDashPattern = [10,6]
                
                self.view.clipsToBounds = false
                var frame = self.view.frame
                frame.origin.x = 0
                frame.origin.y = 0
                frame.size.width = frame.size.width * TrophyViewController.viewSizePercentageWidth
                frame.size.height = TrophyViewController.viewSizeHeight
                let borderRect = frame
                
                borderLayer.bounds = borderRect
                borderLayer.position = CGPoint(x: frame.size.width/2, y: frame.size.height/2)
                borderLayer.path = UIBezierPath(roundedRect: borderRect, cornerRadius: 5).cgPath
                
                self.view.layer.addSublayer(borderLayer)
                self.borderLayer = borderLayer
            }
            
        } else if let borderLayer = self.borderLayer {
            self.borderLayer = nil
            borderLayer.removeFromSuperlayer()
        }
        
        if let _ = trophyProgress.moreInfoUrl {
            moreInfoTextView.isHidden = false
        } else {
            moreInfoTextView.isHidden = true
        }
        
        var detailString = ""
        if trophyProgress.count < 1 {
            if let instructions = trophyProgress.instructions {
                self.descriptionLabel.text = instructions
            }
            
            if trophyProgress.progress > 0 {
                detailString = String(format: "You are %i%% of the way to earning this trophy.", Int(trophyProgress.progress * 100))
            } else {
                detailString = "You have not earned this trophy."
            }
        } else {
            if trophyProgress.progress > 0 && trophyProgress.progress < 1 {
                let formatter = NumberFormatter()
                formatter.numberStyle = .ordinal
                guard let countOrdinal = formatter.string(from: NSNumber(value: trophyProgress.count + 1)) else {
                    self.detailLabel.text = ""
                    return
                }
                
                detailString = String(format: "You are %i%% of the way to earning this trophy for your %@ time.", Int(trophyProgress.progress * 100), countOrdinal)
                if let lastEarnedDate = trophyProgress.lastEarned {
                    detailString += String(format:" You last earned this trophy %@.", lastEarnedSubstring(fromDate: lastEarnedDate))
                }
            } else if trophyProgress.count == 1 {
                if let lastEarnedDate = trophyProgress.lastEarned {
                    detailString = String(format:"You earned this trophy %@.", lastEarnedSubstring(fromDate: lastEarnedDate))
                } else {
                    detailString = "You have earned this trophy."
                }
            } else if trophyProgress.count == 2 {
                detailString = String(format: "You have earned this trophy twice")
                
                if let lastEarnedDate = trophyProgress.lastEarned {
                    detailString += String(format:", most recently %@.", lastEarnedSubstring(fromDate: lastEarnedDate))
                } else {
                    detailString += "."
                }
            } else {
                let formatter = NumberFormatter()
                formatter.numberStyle = .spellOut
                guard let countSpelled = formatter.string(from: NSNumber(value: trophyProgress.count)) else {
                    self.detailLabel.text = ""
                    return
                }
                
                detailString = String(format: "You have earned this trophy %@ times", countSpelled)
                if let lastEarnedDate = trophyProgress.lastEarned {
                    detailString += String(format:", most recently %@.", lastEarnedSubstring(fromDate: lastEarnedDate))
                } else {
                    detailString += "."
                }
            }
        }
        
        if let reward = trophyProgress.reward, let instance = reward.instances.first, case .coupon(let title, let message, _) = instance.type  {
            let dateFormatter = DateFormatter()
            dateFormatter.locale = Locale.current
            dateFormatter.dateFormat = "MMM d ''yy"
            
            self.redeeemRewardButton.isHidden = false
            self.descriptionLabel.isHidden = true
            self.rewardExpiresLabel.isHidden = false

            if instance.voided {
                self.detailLabel.text = ""
                self.redeeemRewardButton.setTitle("VOID", for: .normal)
                self.redeeemRewardButton.setTitleColor(ColorPallete.shared.badRed, for: .normal)
                //self.rewardMessageLabel.text = "VOID"
                //self.rewardMessageLabel.textColor = ColorPallete.shared.badRed
                if let expiresDate = instance.expires {
                    self.rewardExpiresLabel.text = "Expired on " + dateFormatter.string(from: expiresDate) + "."
                } else {
                    self.rewardExpiresLabel.text = "Expired."
                }
            } else {
                if title.count > 0 {
                    self.detailLabel.text = title
                }
                else {
                    self.detailLabel.isHidden = true
                }

//                if message.count > 0 {
//                    self.rewardMessageLabel.text = message
//                }
//                else {
//                    self.rewardMessageLabel.isHidden = true
//                }
                if let expiresDate = instance.expires {

                    if expiresDate.compare(Date().daysFrom(7)) == .orderedAscending {
                        // if it's coming up in a week
                        self.rewardExpiresLabel.textColor = ColorPallete.shared.badRed
                    }
                    
                    self.rewardExpiresLabel.text = "Expires on " + dateFormatter.string(from: expiresDate) + "."
                } else {
                    self.rewardExpiresLabel.isHidden = true
                }
            }
        } else {
            self.detailLabel.text = detailString
            //self.rewardMessageLabel.isHidden = true
            self.rewardExpiresLabel.isHidden = true
            self.descriptionLabel.isHidden = false
        }
    }
    
    @IBAction func cancel(_ sender: AnyObject) {
        self.dismiss(animated: true, completion: nil)
    }
    
    @IBAction func redeemReward(_ sender: AnyObject) {
        let redeemRewardViewController = RedeemRewardViewController()
        redeemRewardViewController.trophyProgress = self.trophyProgress
        redeemRewardViewController.tripReward = nil
        
        self.customPresentViewController(RedeemRewardViewController.presenter(), viewController: redeemRewardViewController, animated: true)
    }
}
