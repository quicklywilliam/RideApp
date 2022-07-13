//
//  TrophyBadgeButton.swift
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

@IBDesignable public class TrophyCreateButton : UIButton {
    public static var defaultBadgeDimension: CGFloat = 78
    
    @IBInspectable var badgeDimension: CGFloat = TrophyBadgeButton.defaultBadgeDimension
    
    private var plusImageView: UIImageView!
    
    private var cornerRadius: CGFloat {
        get {
            let magicCornerRadiusRatio: CGFloat = 10/57 // https://hicksdesign.co.uk/journal/ios-icon-corner-radii
            return CGFloat(self.badgeDimension * magicCornerRadiusRatio)
        }
    }
    
    private var borderWidth: CGFloat {
        get {
            return self.badgeDimension/35.0 * 1.5
        }
    }
    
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
        reloadUI()
    }
    
    
    private func reloadUI() {
        self.backgroundColor = UIColor.clear
        let borderWidth: CGFloat = 2
        
        if self.borderLayer == nil {
            let borderLayer = CAShapeLayer()
            borderLayer.fillColor = ColorPallete.shared.deepBlue.withAlphaComponent(0.3).cgColor
            borderLayer.strokeColor = ColorPallete.shared.deepBlue.cgColor
            borderLayer.lineWidth = borderWidth
            borderLayer.lineJoin = CAShapeLayerLineJoin.round
            borderLayer.lineDashPattern = [6,3]
            
            self.layer.addSublayer(borderLayer)
            self.layoutSubviews()
            self.borderLayer = borderLayer
        }
        if let layer = self.borderLayer {
            let frameSize = self.frame.size
            let borderRect = CGRect(x: 0, y: 0, width: frameSize.width + 4, height: frameSize.height + 4)
            
            layer.bounds = borderRect
            layer.position = CGPoint(x: frameSize.width/2, y: frameSize.height/2)
            layer.path = UIBezierPath(roundedRect: borderRect, cornerRadius: 5).cgPath
        }
    }
    
    private func repostionBorderLayer() {
        if let layer = self.borderLayer {
            let frameSize = self.frame.size
            let borderRect = CGRect(x: 0, y: 0, width: frameSize.width - self.borderWidth/2, height: frameSize.height - self.borderWidth/2)
            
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
        
        plusImageView = UIImageView(frame: CGRect.zero)
        plusImageView.translatesAutoresizingMaskIntoConstraints = false
        plusImageView.image = Image(systemName: "plus")
        if #available(iOS 15.0, *) {
            var config = UIImage.SymbolConfiguration(paletteColors: [ColorPallete.shared.deepBlue])
            config = config.applying(UIImage.SymbolConfiguration(font: .systemFont(ofSize: 42.0)))
            plusImageView.preferredSymbolConfiguration = config
        }
        self.addSubview(plusImageView)
        
        reloadUI()
        updateConstraints()
    }
    
    public override func updateConstraints() {
        NSLayoutConstraint.deactivate(currentConstraints)
        currentConstraints = []
        
        defer {
            super.updateConstraints()
            NSLayoutConstraint.activate(currentConstraints)
        }
        let widthConstraint = NSLayoutConstraint(item: self, attribute: NSLayoutConstraint.Attribute.width, relatedBy: NSLayoutConstraint.Relation.equal, toItem: nil, attribute: NSLayoutConstraint.Attribute.notAnAttribute, multiplier: 1.0, constant: self.badgeDimension)
        widthConstraint.priority = .required
        currentConstraints.append(widthConstraint)
        currentConstraints.append(NSLayoutConstraint(item: self, attribute: NSLayoutConstraint.Attribute.height, relatedBy: NSLayoutConstraint.Relation.equal, toItem: nil, attribute: NSLayoutConstraint.Attribute.notAnAttribute, multiplier: 1.0, constant: self.badgeDimension))
        self.setContentHuggingPriority(.defaultHigh, for: NSLayoutConstraint.Axis.horizontal)
        
        
        currentConstraints.append(NSLayoutConstraint(item: plusImageView, attribute: NSLayoutConstraint.Attribute.width, relatedBy: NSLayoutConstraint.Relation.equal, toItem: nil, attribute: NSLayoutConstraint.Attribute.notAnAttribute, multiplier: 1.0, constant: 40))
        currentConstraints.append(NSLayoutConstraint(item: plusImageView, attribute: NSLayoutConstraint.Attribute.height, relatedBy: NSLayoutConstraint.Relation.equal, toItem: nil, attribute: NSLayoutConstraint.Attribute.notAnAttribute, multiplier: 1.0, constant: 40))
        
        currentConstraints.append(NSLayoutConstraint(item: self, attribute: NSLayoutConstraint.Attribute.centerX, relatedBy: NSLayoutConstraint.Relation.equal, toItem: plusImageView, attribute: NSLayoutConstraint.Attribute.centerX, multiplier: 1.0, constant:0))
        currentConstraints.append(NSLayoutConstraint(item: self, attribute: NSLayoutConstraint.Attribute.centerY, relatedBy: NSLayoutConstraint.Relation.equal, toItem: plusImageView, attribute: NSLayoutConstraint.Attribute.centerY, multiplier: 1.0, constant:0))
    }
}

