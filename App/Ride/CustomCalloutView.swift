//
//  CustomCalloutView.swift
//  Ride Report
//
//  Created by Heather Buletti on 7/3/18.
//  Copyright © 2018 Knock Softwae, Inc. All rights reserved.
//

import Foundation
import Mapbox

class CustomCalloutView: UIView, MGLCalloutView {
    var representedObject: MGLAnnotation
    
    // Allow the callout to remain open during panning.
    let dismissesAutomatically: Bool = false
    let isAnchoredToAnnotation: Bool = true
    
    // https://github.com/mapbox/mapbox-gl-native/issues/9228
    override var center: CGPoint {
        set {
            var newCenter = newValue
            newCenter.y = newCenter.y - bounds.midY
            super.center = newCenter
        }
        get {
            return super.center
        }
    }
    
    lazy var leftAccessoryView = UIView() /* unused */
    lazy var rightAccessoryView = UIView() /* unused */
    
    weak var delegate: MGLCalloutViewDelegate?
    
    let tipHeight: CGFloat = 10.0
    let tipWidth: CGFloat = 20.0
    
    let titleLabel: UILabel
    let subTitleLabel: UILabel
    
    required init(representedObject: MGLAnnotation) {
        self.representedObject = representedObject
        titleLabel = UILabel()
        subTitleLabel = UILabel()
        
        super.init(frame: .zero)
        
        backgroundColor = .darkGray
        layer.cornerRadius = 10.0
        layer.masksToBounds = true
        
        let labelContainerView = UIView()
        labelContainerView.layer.cornerRadius = 10.0
        labelContainerView.layer.masksToBounds = true
        
        titleLabel.backgroundColor = .darkGray
        titleLabel.textColor = .white
        
        subTitleLabel.backgroundColor = .darkGray
        subTitleLabel.textColor = .white
        
        addSubview(labelContainerView)
        labelContainerView.addSubview(titleLabel)
        if self.representedObject.subtitle != nil {
            addSubview(subTitleLabel)
        }
    }
    
    required init?(coder decoder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    // MARK: - MGLCalloutView API
    func presentCallout(from rect: CGRect, in view: UIView, constrainedTo constrainedRect: CGRect, animated: Bool) {
        if !representedObject.responds(to: #selector(getter: MGLAnnotation.title)) || !representedObject.responds(to: #selector(getter: MGLAnnotation.subtitle)) {
            return
        }
        
        view.addSubview(self)
        
        // Prepare title label
        titleLabel.text = representedObject.title!
        titleLabel.font = UIFont.systemFont(ofSize: 14.0)
        titleLabel.sizeToFit()
        
        subTitleLabel.text = representedObject.subtitle!
        subTitleLabel.font = UIFont.systemFont(ofSize: 12.0)
        subTitleLabel.sizeToFit()
        
        let margin: CGFloat = 8.0
        titleLabel.frame = CGRect(x: margin, y: margin, width: titleLabel.frame.size.width, height: titleLabel.frame.size.height)
        subTitleLabel.frame = CGRect(x: margin, y: titleLabel.frame.maxY, width: subTitleLabel.frame.size.width, height: subTitleLabel.frame.size.height)
        
        // Prepare our frame, adding extra space at the bottom for the tip
        let frameWidth = max(titleLabel.bounds.size.width, subTitleLabel.bounds.size.width)
        let frameHeight = titleLabel.bounds.size.height + subTitleLabel.bounds.size.height + tipHeight
        let frameOriginX = rect.origin.x + (rect.size.width/2.0) - (frameWidth/2.0)
        let frameOriginY = rect.origin.y - frameHeight
        frame = CGRect(x: frameOriginX, y: frameOriginY, width: frameWidth + 2*margin, height: frameHeight + margin)
        
        if animated {
            alpha = 0
            
            UIView.animate(withDuration: 0.2) { [weak self] in
                self?.alpha = 1
            }
        }
    }
    
    func dismissCallout(animated: Bool) {
        if (superview != nil) {
            if animated {
                UIView.animate(withDuration: 0.2, animations: { [weak self] in
                    self?.alpha = 0
                    }, completion: { [weak self] _ in
                        self?.removeFromSuperview()
                })
            } else {
                removeFromSuperview()
            }
        }
    }
    
    // MARK: - Callout interaction handlers
    
    func isCalloutTappable() -> Bool {
        if let delegate = delegate {
            if delegate.responds(to: #selector(MGLCalloutViewDelegate.calloutViewShouldHighlight)) {
                return delegate.calloutViewShouldHighlight!(self)
            }
        }
        return false
    }
    
    @objc func calloutTapped() {
        if isCalloutTappable() && delegate!.responds(to: #selector(MGLCalloutViewDelegate.calloutViewTapped)) {
            delegate!.calloutViewTapped!(self)
        }
    }
    
    // MARK: - Custom view styling
    
    override func draw(_ rect: CGRect) {
        // Draw the pointed tip at the bottom
        let fillColor : UIColor = .red
        
        let tipLeft = rect.origin.x + (rect.size.width / 2.0) - (tipWidth / 2.0)
        let tipBottom = CGPoint(x: rect.origin.x + (rect.size.width / 2.0), y: rect.origin.y + rect.size.height + 100)
        let heightWithoutTip = rect.size.height
        
        let currentContext = UIGraphicsGetCurrentContext()!
        
        let tipPath = CGMutablePath()
        tipPath.move(to: CGPoint(x: tipLeft, y: heightWithoutTip))
        tipPath.addLine(to: CGPoint(x: tipBottom.x, y: tipBottom.y))
        tipPath.addLine(to: CGPoint(x: tipLeft + tipWidth, y: heightWithoutTip))
        tipPath.closeSubpath()
        
        fillColor.setFill()
        currentContext.addPath(tipPath)
        currentContext.fillPath()
    }
}
