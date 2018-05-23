//
//  TrophyProgressView.swift
//  Ride Report
//
//  Created by William Henderson on 10/11/17.
//  Copyright © 2017 Knock Softwae, Inc. All rights reserved.
//

import Foundation
import CoreGraphics
import UIKit
import Kingfisher
import UIImageColors
import BadgeSwift

public protocol TrophyProgressButtonDelegate: class {
    func didFinishInitialRendering(color: UIColor?)
}

@IBDesignable public class TrophyProgressButton : UIButton {
    weak open var delegate: TrophyProgressButtonDelegate?
    
    public static var versionNumber = 1
    public static var defaultBadgeDimension: CGFloat = 78
    
    @IBInspectable var countLabelSize: CGFloat = 16
    @IBInspectable var emojiFontSize: CGFloat = 50
    @IBInspectable var badgeDimension: CGFloat = TrophyProgressButton.defaultBadgeDimension
    
    private var didCallDidFinishInitialRendering = false
    
    private var cornerRadius: CGFloat {
        get {
            let magicCornerRadiusRatio: CGFloat = 10/57 // https://hicksdesign.co.uk/journal/ios-icon-corner-radii
            return CGFloat(self.badgeDimension * magicCornerRadiusRatio)
        }
    }
    
    private var borderWidth: CGFloat {
        get {
            return self.badgeDimension/35.0
        }
    }
    
    private var rewardBorderWidth: CGFloat {
        get {
            return self.borderWidth * 1.5
        }
    }
        
    @IBInspectable var showsRewardsBorder: Bool = true {
        didSet {
            reloadCountProgressUI()
        }
    }
    
    @IBInspectable var showsCount: Bool = true {
        didSet {
            reloadCountProgressUI()
        }
    }
    
    var trophyProgress: TrophyProgress? = nil {
        didSet {
            reloadCountProgressUI()
            //reloadEmojiImages()
            reloadImageViews()
        }
    }
   
    @IBInspectable public var drawsDottedOutline = false {
        didSet {
            self.setNeedsLayout()
        }
    }

    private var emojiSaturatedCacheKey: String {
        get {
            guard let trophyProgress = self.trophyProgress else {
                return ""
            }
            
            if let iconURL = trophyProgress.iconURL {
                return String(format: "%@-%.0f-%.0f-%i", iconURL.lastPathComponent, self.countLabelSize, self.emojiFontSize, TrophyProgressButton.versionNumber)
            }
            
            return String(format: "%@-%.0f-%.0f-%i", trophyProgress.emoji, self.countLabelSize, self.emojiFontSize, TrophyProgressButton.versionNumber)
        }
    }
    
    private var emojiDesaturatedCacheKey: String {
        get {
            return self.emojiSaturatedCacheKey + "-desaturated"
        }
    }
    
    private var emojiSaturated: UIImage?
    private var emojiDesaturated: UIImage?
    
    private var emojiView: UIImageView!
    private var emojiProgressView: UIImageView!
    private var badgeView: BadgeSwift!
    private var emojiImageView: EmojiImageView!
    private var emojiProgressImageView: EmojiImageView!
    
    private var currentConstraints: [NSLayoutConstraint]! = []
    private var borderLayer: CAShapeLayer?
    
    required public init?(coder aDecoder: NSCoder) {
        super.init(coder: aDecoder)
        commonInit()
    }
    
    public override init(frame: CGRect) {
        super.init(frame: frame)
        
        commonInit()
    }
    
    public override func prepareForInterfaceBuilder() {
        reloadCountProgressUI()
    }
    
    private func reloadCountProgressUI() {
        guard let trophyProgress = self.trophyProgress else {
            badgeView.isHidden = true
            return
        }
        
        let progressToShow = trophyProgress.count >= 1 ? 1 : trophyProgress.progress // don't show the progress indicator if you've earned the trophy at least once
        
        let piePath = UIBezierPath()
        let centerPoint = CGPoint(x: badgeDimension/2, y:badgeDimension/2)
        piePath.move(to: centerPoint)
        piePath.addArc(withCenter: centerPoint, radius:self.badgeDimension/2 + 50, startAngle:CGFloat(-Double.pi/2), endAngle: CGFloat(-Double.pi/2 + Double.pi * 2 * progressToShow), clockwise:true)
        piePath.close()
        let maskLayer = CAShapeLayer()
        maskLayer.fillColor = UIColor.black.cgColor
        maskLayer.bounds = CGRect(x: 0, y: 0, width: 0, height: 0)
        maskLayer.position = CGPoint(x: 0, y: 0)
        maskLayer.path = piePath.cgPath
        emojiProgressImageView.layer.mask = maskLayer
        
        badgeView.text = String(format: "%i", trophyProgress.count)
        badgeView.isHidden = (!showsCount || trophyProgress.count <= 1 || (trophyProgress.count == 1 && trophyProgress.progress > 0))
    }
    
    private func reloadEmojiUI() {
        guard let trophyProgress = self.trophyProgress else {
            emojiProgressImageView.image = nil
            emojiImageView.image = nil
            badgeView.text = ""
            
            return
        }
        
        guard trophyProgress.emoji != "" else {
            emojiProgressImageView.image = nil
            emojiImageView.image = nil
            badgeView.text = ""
            return
        }
        
        if !didCallDidFinishInitialRendering {
            didCallDidFinishInitialRendering = true
            if let delegate = self.delegate {
                delegate.didFinishInitialRendering(color: emojiImageView.image?.getPixelColor(point: CGPoint(x: self.badgeDimension / 2, y: 0)))
            }
        }
        
        if (self.showsRewardsBorder && self.trophyProgress?.reward != nil) {
            if self.borderLayer == nil {
                let borderLayer = CAShapeLayer()
                borderLayer.fillColor = UIColor.clear.cgColor
                borderLayer.strokeColor = ColorPallete.shared.goodGreen.cgColor
                borderLayer.lineWidth = self.rewardBorderWidth
                borderLayer.lineJoin = kCALineJoinRound
                borderLayer.lineDashPattern = [8,5]
                
                self.layer.addSublayer(borderLayer)
                self.borderLayer = borderLayer
            }
            self.repostionBorderLayer()
            self.bringSubview(toFront: self.badgeView)
        } else {
            if let layer = self.borderLayer {
                layer.removeFromSuperlayer()
                self.borderLayer = nil
            }
        }
    }
    
    private func repostionBorderLayer() {
        if let layer = self.borderLayer {
            let frameSize = self.frame.size
            let borderRect = CGRect(x: 0, y: 0, width: frameSize.width - self.rewardBorderWidth/2, height: frameSize.height - self.rewardBorderWidth/2)
            
            layer.bounds = borderRect
            layer.position = CGPoint(x: frameSize.width/2, y: frameSize.height/2)
            layer.path = UIBezierPath(roundedRect: borderRect, cornerRadius: self.cornerRadius).cgPath
        }
    }
    
    override public func layoutSubviews() {
        self.repostionBorderLayer()
    }
    
    private func commonInit() {
        self.clipsToBounds = false
        self.translatesAutoresizingMaskIntoConstraints = false
        
        emojiImageView = EmojiImageView(frame: CGRect.zero)
        self.addSubview(emojiImageView)
        
        emojiProgressImageView = EmojiImageView(frame: CGRect.zero)
        self.addSubview(emojiProgressImageView)
        
//        ImageCache.default.clearMemoryCache()
//        ImageCache.default.clearDiskCache()
        
        badgeView = BadgeSwift()
        self.addSubview(badgeView)
        badgeView.insets = CGSize(width: 4, height: 4)
        badgeView.font = UIFont.boldSystemFont(ofSize: countLabelSize)
        badgeView.textColor = UIColor.white
        badgeView.badgeColor = ColorPallete.shared.badRed
        badgeView.translatesAutoresizingMaskIntoConstraints = false
        badgeView.shadowOpacityBadge = 0
    }
    
    public override func updateConstraints() {
        NSLayoutConstraint.deactivate(currentConstraints)
        currentConstraints = []
        
        defer {
            super.updateConstraints()
            NSLayoutConstraint.activate(currentConstraints)
        }
   
        currentConstraints.append(NSLayoutConstraint(item: self, attribute: NSLayoutAttribute.width, relatedBy: NSLayoutRelation.equal, toItem: nil, attribute: NSLayoutAttribute.notAnAttribute, multiplier: 1.0, constant: self.badgeDimension))
        currentConstraints.append(NSLayoutConstraint(item: self, attribute: NSLayoutAttribute.height, relatedBy: NSLayoutRelation.equal, toItem: nil, attribute: NSLayoutAttribute.notAnAttribute, multiplier: 1.0, constant: self.badgeDimension))

        for view in [emojiProgressImageView, emojiImageView] {
            currentConstraints.append(NSLayoutConstraint(item: self, attribute: NSLayoutAttribute.leading, relatedBy: NSLayoutRelation.equal, toItem: view, attribute: NSLayoutAttribute.leading, multiplier: 1.0, constant:0))
            currentConstraints.append(NSLayoutConstraint(item: self, attribute: NSLayoutAttribute.trailing, relatedBy: NSLayoutRelation.equal, toItem: view, attribute: NSLayoutAttribute.trailing, multiplier: 1.0, constant:0))
            currentConstraints.append(NSLayoutConstraint(item: self, attribute: NSLayoutAttribute.top, relatedBy: NSLayoutRelation.equal, toItem: view, attribute: NSLayoutAttribute.top, multiplier: 1.0, constant:0))
            currentConstraints.append(NSLayoutConstraint(item: self, attribute: NSLayoutAttribute.bottom, relatedBy: NSLayoutRelation.equal, toItem: view, attribute: NSLayoutAttribute.bottom, multiplier:   1.0, constant:0))
        }
        
        currentConstraints.append(NSLayoutConstraint(item: emojiImageView, attribute: NSLayoutAttribute.top, relatedBy: NSLayoutRelation.equal, toItem: badgeView, attribute: NSLayoutAttribute.centerY, multiplier: 1.0, constant:-3))
        currentConstraints.append(NSLayoutConstraint(item: emojiImageView, attribute: NSLayoutAttribute.trailing, relatedBy: NSLayoutRelation.equal, toItem: badgeView, attribute: NSLayoutAttribute.centerX, multiplier: 1.0, constant: 3))
        
        // re-center the progress wheel
        reloadCountProgressUI()
    }
    
    private func reloadImageViews() {
        let imageData = ComputedImageData()
        imageData.imageSize = CGSize(width: self.badgeDimension, height: self.badgeDimension)
        imageData.emoji = self.trophyProgress?.emoji
        imageData.iconURL = self.trophyProgress?.iconURL
        imageData.saturated = false
        imageData.identifier = self.emojiSaturatedCacheKey
        
        let desaturatedImageData = ComputedImageData()
        desaturatedImageData.imageSize = CGSize(width: self.badgeDimension, height: self.badgeDimension)
        desaturatedImageData.emoji = self.trophyProgress?.emoji
        desaturatedImageData.iconURL = self.trophyProgress?.iconURL
        desaturatedImageData.saturated = true
        desaturatedImageData.identifier = self.emojiDesaturatedCacheKey
        
        DispatchQueue.global(qos: .background).async { [weak self] in
            guard let strongSelf = self else {
                return
            }
            
            strongSelf.emojiImageView.setImage(with: imageData, completionHandler: {
                    (image, error, cacheType, imageUrl) in
                if let image = image {
                    if cacheType != .disk {
                        ImageCache.default.store(image, forKey: imageData.identifier, completionHandler: {
                            () in
                            DispatchQueue.main.async {
                                strongSelf.reloadEmojiUI()
                            }
                            //strongSelf.emojiImageView.fadeIn()
                        })
                    }
                }
            })
            
            strongSelf.emojiProgressImageView.setImage(with: desaturatedImageData, completionHandler: {
                (image, error, cacheType, imageUrl) in
                if let image = image {
                    if cacheType != .disk {
                        ImageCache.default.store(image, forKey: desaturatedImageData.identifier, completionHandler: {
                            () in
                            DispatchQueue.main.async {
                                strongSelf.reloadEmojiUI()
                            }
                            //self.emojiProgressImageView.fadeIn()
                        })
                    }
                }
            })
        }

    }
}

